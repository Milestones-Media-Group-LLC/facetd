import 'dart:async';
import 'dart:developer' as developer;

import 'package:meta/meta.dart';
import 'package:facetd_annotations/facetd_annotations.dart';

import 'micro_contract_bus.dart';

/// How a traced dispatch resolved.
enum MicroSpanOutcome { completed, cancelled, faulted, timedOut }

/// One [MicroContractBus.dispatch], as observed by [MicroTraceInterceptor].
@immutable
class MicroTraceSpan {
  /// Runtime type name of the intent, e.g. `StartCheckoutIntent`.
  final String intentType;

  /// Id of the MFE that owns the intent handler, when known.
  final String? ownerMfe;

  final DateTime startedAt;
  final Duration duration;
  final MicroSpanOutcome outcome;

  /// The fault (or cancellation reason) for non-completed outcomes.
  final Object? detail;

  /// Result type name for completed dispatches.
  final String? resultType;

  const MicroTraceSpan({
    required this.intentType,
    required this.startedAt,
    required this.duration,
    required this.outcome,
    this.ownerMfe,
    this.detail,
    this.resultType,
  });

  Map<String, Object?> toJson() => {
    'intent': intentType,
    'owner': ownerMfe,
    'startedAt': startedAt.toIso8601String(),
    'durationUs': duration.inMicroseconds,
    'outcome': outcome.name,
    if (resultType != null) 'result': resultType,
    if (detail != null) 'detail': '$detail',
  };

  @override
  String toString() =>
      'MicroTraceSpan($intentType → ${outcome.name} in '
      '${duration.inMicroseconds}µs${ownerMfe == null ? '' : ' @$ownerMfe'})';
}

/// Destination for [MicroTraceInterceptor] output. Implementations must be
/// cheap and synchronous: they run on the dispatch path.
abstract interface class MicroTelemetrySink {
  void recordSpan(MicroTraceSpan span);

  void recordEvent(MicroEvent event);
}

/// Opt-in bus tracing: one [MicroTraceSpan] per dispatch (intent type, owner
/// MFE, duration, resolution kind) and a count per fired event type, fanned
/// out to [sinks]. Nothing is traced unless the interceptor is added to a bus.
///
/// ```dart
/// final sink = InMemoryTelemetrySink();
/// bus.addInterceptor(
///   MicroTraceInterceptor(sinks: [sink], ownerOf: registry.ownerOfIntent),
/// );
/// ```
class MicroTraceInterceptor extends MicroBusInterceptor {
  final List<MicroTelemetrySink> sinks;

  /// Resolves the owning MFE id for an intent type (e.g.
  /// `MicroFederationRegistry.ownerOfIntent`).
  final String? Function(Type intentType)? ownerOf;

  /// Wall clock used for span start times (overridable in tests).
  final DateTime Function() now;

  MicroTraceInterceptor({
    required this.sinks,
    this.ownerOf,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;

  @override
  void onIntentResolved(
    MicroIntent intent,
    MicroResolution<MicroResult> resolution,
    Duration elapsed,
  ) {
    final (outcome, detail, resultType) = switch (resolution) {
      MicroCompleted<MicroResult>(:final result) => (
        MicroSpanOutcome.completed,
        null,
        result.runtimeType.toString(),
      ),
      MicroCancelled<MicroResult>(:final reason) => (
        MicroSpanOutcome.cancelled,
        reason,
        null,
      ),
      MicroFaulted<MicroResult>(:final error) => (
        error is TimeoutException
            ? MicroSpanOutcome.timedOut
            : MicroSpanOutcome.faulted,
        error,
        null,
      ),
    };
    final span = MicroTraceSpan(
      intentType: intent.runtimeType.toString(),
      ownerMfe: ownerOf?.call(intent.runtimeType),
      startedAt: now().subtract(elapsed),
      duration: elapsed,
      outcome: outcome,
      detail: detail,
      resultType: resultType,
    );
    for (final sink in sinks) {
      sink.recordSpan(span);
    }
  }

  @override
  void onEventFired(MicroEvent event) {
    for (final sink in sinks) {
      sink.recordEvent(event);
    }
  }
}

/// Forwards spans and events to DevTools: a `Timeline` instant event plus a
/// `postEvent` (`mfe.trace.span` / `mfe.trace.event`) per record. Both are
/// no-ops in release builds.
class DeveloperTimelineSink implements MicroTelemetrySink {
  const DeveloperTimelineSink();

  @override
  void recordSpan(MicroTraceSpan span) {
    final json = span.toJson();
    developer.Timeline.instantSync(
      'mfe.dispatch ${span.intentType}',
      arguments: json,
    );
    developer.postEvent('mfe.trace.span', json);
  }

  @override
  void recordEvent(MicroEvent event) {
    final type = event.runtimeType.toString();
    developer.Timeline.instantSync('mfe.event $type');
    developer.postEvent('mfe.trace.event', {'event': type});
  }
}
