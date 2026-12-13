import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

final class _OkIntent implements MicroIntent {}

final class _CancelIntent implements MicroIntent {}

final class _FaultIntent implements MicroIntent {}

final class _SlowIntent implements MicroIntent {}

final class _OkResult implements MicroResult {}

final class _PingEvent implements MicroEvent {}

class _RecordingSink implements MicroTelemetrySink {
  final spans = <MicroTraceSpan>[];
  final events = <MicroEvent>[];

  @override
  void recordSpan(MicroTraceSpan span) => spans.add(span);

  @override
  void recordEvent(MicroEvent event) => events.add(event);
}

MicroTraceSpan _span(int micros, {MicroSpanOutcome? outcome}) => MicroTraceSpan(
  intentType: 'X',
  startedAt: DateTime(2026),
  duration: Duration(microseconds: micros),
  outcome: outcome ?? MicroSpanOutcome.completed,
);

void main() {
  group('MicroTraceInterceptor', () {
    late MicroContractBus bus;
    late _RecordingSink sink;

    setUp(() {
      bus = MicroContractBus();
      sink = _RecordingSink();
      bus
        ..registerIntentHandler<_OkIntent, _OkResult>(
          (_) async => MicroCompleted(_OkResult()),
        )
        ..registerIntentHandler<_CancelIntent, _OkResult>(
          (_) async => const MicroCancelled('user backed out'),
        )
        ..registerIntentHandler<_FaultIntent, _OkResult>(
          (_) async => throw StateError('boom'),
        )
        ..registerIntentHandler<_SlowIntent, _OkResult>((_) async {
          await Future<void>.delayed(const Duration(seconds: 1));
          return MicroCompleted(_OkResult());
        });
      bus.addInterceptor(
        MicroTraceInterceptor(
          sinks: [sink],
          ownerOf: (type) => type == _OkIntent ? 'shop' : null,
        ),
      );
    });

    tearDown(() => bus.dispose());

    test('records one span per dispatch with its resolution kind', () async {
      await bus.dispatch<_OkIntent, _OkResult>(_OkIntent());
      await bus.dispatch<_CancelIntent, _OkResult>(_CancelIntent());
      await bus.dispatch<_FaultIntent, _OkResult>(_FaultIntent());
      await bus.dispatch<_SlowIntent, _OkResult>(
        _SlowIntent(),
        timeout: const Duration(milliseconds: 10),
      );

      expect(sink.spans.map((s) => (s.intentType, s.outcome)), [
        ('_OkIntent', MicroSpanOutcome.completed),
        ('_CancelIntent', MicroSpanOutcome.cancelled),
        ('_FaultIntent', MicroSpanOutcome.faulted),
        ('_SlowIntent', MicroSpanOutcome.timedOut),
      ]);
      final [ok, cancelled, faulted, timedOut] = sink.spans;
      expect(ok.ownerMfe, 'shop');
      expect(ok.resultType, '_OkResult');
      expect(cancelled.ownerMfe, isNull);
      expect(cancelled.detail, 'user backed out');
      expect(faulted.detail, isA<StateError>());
      expect(timedOut.detail, isA<TimeoutException>());
      expect(
        timedOut.duration,
        greaterThanOrEqualTo(const Duration(milliseconds: 10)),
      );
      expect(ok.toJson(), containsPair('outcome', 'completed'));
      expect(timedOut.toJson()['durationUs'], isA<int>());
    });

    test('counts fired events', () {
      bus.fireEvent(_PingEvent());
      bus.fireEvent(_PingEvent());

      expect(sink.events, hasLength(2));
    });

    test('is opt-in: a bus without the interceptor records nothing', () async {
      final plain = MicroContractBus()
        ..registerIntentHandler<_OkIntent, _OkResult>(
          (_) async => MicroCompleted(_OkResult()),
        );
      addTearDown(plain.dispose);

      await plain.dispatch<_OkIntent, _OkResult>(_OkIntent());
      expect(sink.spans, isEmpty);
    });
  });

  group('InMemoryTelemetrySink', () {
    test('keeps the latest spans in a bounded ring buffer', () {
      final sink = InMemoryTelemetrySink(capacity: 3);
      for (var i = 1; i <= 5; i++) {
        sink.recordSpan(_span(i));
      }

      expect(sink.spans.map((s) => s.duration.inMicroseconds), [3, 4, 5]);
    });

    test('computes nearest-rank latency percentiles', () {
      final sink = InMemoryTelemetrySink();
      expect(sink.p50, isNull);

      for (var i = 1; i <= 20; i++) {
        sink.recordSpan(_span(i * 100));
      }

      expect(sink.p50, const Duration(microseconds: 1000));
      expect(sink.p95, const Duration(microseconds: 1900));
      expect(sink.latencyPercentile(100), const Duration(microseconds: 2000));
      expect(sink.latencyPercentile(0), const Duration(microseconds: 100));
    });

    test('tallies outcomes and events and notifies listeners', () {
      final sink = InMemoryTelemetrySink();
      var notifications = 0;
      sink.addListener(() => notifications++);

      sink
        ..recordSpan(_span(1))
        ..recordSpan(_span(2, outcome: MicroSpanOutcome.faulted))
        ..recordEvent(_PingEvent())
        ..recordEvent(_PingEvent());

      expect(sink.outcomeCounts[MicroSpanOutcome.completed], 1);
      expect(sink.outcomeCounts[MicroSpanOutcome.faulted], 1);
      expect(sink.outcomeCounts[MicroSpanOutcome.timedOut], 0);
      expect(sink.eventCounts, {'_PingEvent': 2});
      expect(notifications, 4);

      sink.clear();
      expect(sink.spans, isEmpty);
      expect(sink.eventCounts, isEmpty);
    });
  });

  test('DeveloperTimelineSink records without throwing', () {
    const sink = DeveloperTimelineSink();
    sink.recordSpan(_span(42));
    sink.recordEvent(_PingEvent());
  });

  test(
    'MicroFederationRegistry.ownerOfIntent resolves bundle intents',
    () async {
      final bus = MicroContractBus();
      final registry = MicroFederationRegistry(bus: bus)
        ..registerBundle(
          FacetdBundleRegistration(
            id: 'shop',
            loadLibrary: () async {},
            builder: (scope) => throw UnimplementedError(),
            intents: const {_OkIntent},
          ),
        );
      addTearDown(() async {
        await registry.dispose();
        bus.dispose();
      });

      expect(registry.ownerOfIntent(_OkIntent), 'shop');
      expect(registry.ownerOfIntent(_FaultIntent), isNull);
    },
  );
}
