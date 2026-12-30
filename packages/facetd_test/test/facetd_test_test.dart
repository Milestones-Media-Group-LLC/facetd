import 'dart:typed_data';

import 'package:facetd_concurrency/facetd_concurrency.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_test/facetd_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final class _TestIntent implements MicroIntent {
  final String id;
  const _TestIntent(this.id);
}

final class _TestResult implements MicroResult {
  final String value;
  const _TestResult(this.value);
}

final class _TestEvent implements MicroEvent {
  final String tag;
  const _TestEvent(this.tag);
}

class _ThrowingWidget extends StatelessWidget {
  const _ThrowingWidget();

  @override
  Widget build(BuildContext context) {
    throw StateError('widget fault');
  }
}

void main() {
  test('InlineIsolateManager computes deterministic SHA-256 inline', () async {
    final manager = InlineIsolateManager();
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    final digest = await manager.computeSha256Checksum(bytes);
    expect(digest, IsolateManager.sha256HexSync(bytes));
    expect(manager.calls, 1);
  });

  test(
    'MockMicroContractBus records intents and events with assertions',
    () async {
      final bus = MockMicroContractBus();
      addTearDown(bus.dispose);

      bus.registerIntentHandler<_TestIntent, _TestResult>(
        (intent) async => MicroCompleted(_TestResult('ok:${intent.id}')),
      );

      final resolution = await bus.dispatch<_TestIntent, _TestResult>(
        const _TestIntent('42'),
      );
      expect(resolution, isA<MicroCompleted<_TestResult>>());
      bus.expectDispatched<_TestIntent>(count: 1, where: (i) => i.id == '42');

      bus.fireEvent(const _TestEvent('done'));
      bus.expectEmitted<_TestEvent>(count: 1, where: (e) => e.tag == 'done');

      bus.clearHistory();
      expect(bus.dispatchedIntents, isEmpty);
      expect(bus.emittedEvents, isEmpty);
    },
  );

  test('FakeFacetdClock advances deterministically', () async {
    final clock = FakeFacetdClock(DateTime.utc(2026));
    expect(clock.now(), DateTime.utc(2026));
    await clock.delay(const Duration(milliseconds: 50));
    expect(clock.now(), DateTime.utc(2026, 1, 1, 0, 0, 0, 50));
  });

  testWidgets('pumpFacetdRoute and expectFaultIsolated trap subtree faults', (
    tester,
  ) async {
    final scope = await pumpFacetdRoute(
      tester,
      child: const _ThrowingWidget(),
      mfeId: 'demo',
      routeName: '/demo',
    );

    expectFaultIsolated(tester, expectedMessage: 'widget fault');
    expect(scope.get<InMemoryFaultReporter>().reports, hasLength(1));
  });

  warmUpAndTest(
    'warmUpAndTest runs warm-up once before widget tests',
    () async {},
    () {
      testWidgets('pumpMicroApp mounts a federated registry cleanly', (
        tester,
      ) async {
        final bus = MockMicroContractBus();
        final app = MicroApp(
          bus: bus,
          host: const FacetdGraphDescriptor(
            mfeId: 'host',
            moduleUri: 'package:host/app.dart',
            nodes: [PageNodeSpec(id: 'home', segments: [])],
          ),
          modules: const [],
          addressBindings: const {},
          hostBuilders: {'home': (_, _) => const Text('Home Screen')},
          loaders: const {},
          moduleBuilders: const {},
        );
        addTearDown(() async {
          await app.registry.dispose();
          bus.dispose();
        });

        await pumpMicroApp(tester, registry: app.registry);
        expect(find.text('Home Screen'), findsOneWidget);
      });
    },
  );
}
