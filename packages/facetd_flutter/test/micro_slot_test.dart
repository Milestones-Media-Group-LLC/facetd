import 'dart:async';

import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _LiveStatefulCanvas extends StatefulWidget {
  final String label;
  final VoidCallback onInit;
  final VoidCallback onDispose;

  const _LiveStatefulCanvas({
    required this.label,
    required this.onInit,
    required this.onDispose,
  });

  @override
  State<_LiveStatefulCanvas> createState() => _LiveStatefulCanvasState();
}

class _LiveStatefulCanvasState extends State<_LiveStatefulCanvas> {
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => setState(() => _ticks++),
      child: Text('${widget.label}:ticks=$_ticks'),
    );
  }
}

class _ThrowingPane extends StatelessWidget {
  final bool shouldThrow;
  final Widget? child;

  const _ThrowingPane({required this.shouldThrow, this.child});

  @override
  Widget build(BuildContext context) {
    if (shouldThrow) {
      throw StateError('hud-build-crash');
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [const Text('hud-overlay-active'), ?child],
    );
  }
}

class _RegistryStubModule extends MicroAppModule {
  @override
  void registerOnBus(MicroContractBus bus) {}

  @override
  Map<String, MicroRouteBuilder> get builders => <String, MicroRouteBuilder>{
    'console': (context, params) => Text('registry-node:${params['tab']}'),
  };
}

void main() {
  group('MicroSlot', () {
    testWidgets(
      'mounts simultaneous sibling panes without Scaffold ancestors',
      (tester) async {
        final leftLoad = Completer<void>();
        final rightLoad = Completer<void>();

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                Expanded(
                  child: MicroSlot(
                    mfeId: 'left_pane',
                    load: () => leftLoad.future,
                    placeholder: const Text('left-loading'),
                    builder: (context, _) => const Text('left-ready'),
                  ),
                ),
                Expanded(
                  child: MicroSlot(
                    mfeId: 'right_pane',
                    load: () => rightLoad.future,
                    placeholder: const Text('right-loading'),
                    builder: (context, _) => const Text('right-ready'),
                  ),
                ),
              ],
            ),
          ),
        );

        expect(find.text('left-loading'), findsOneWidget);
        expect(find.text('right-loading'), findsOneWidget);

        leftLoad.complete();
        await tester.pumpAndSettle();
        expect(find.text('left-ready'), findsOneWidget);
        expect(find.text('right-loading'), findsOneWidget);

        rightLoad.complete();
        await tester.pumpAndSettle();
        expect(find.text('left-ready'), findsOneWidget);
        expect(find.text('right-ready'), findsOneWidget);
      },
    );

    testWidgets(
      'preserves live caller-owned stateful child across loading, build fault, and retry',
      (tester) async {
        final load = Completer<void>();
        var initCount = 0;
        var disposeCount = 0;
        var crashHud = false;
        VoidCallback? triggerRetry;

        Widget buildHarness() {
          final liveFeed = _LiveStatefulCanvas(
            label: 'camera',
            onInit: () => initCount++,
            onDispose: () => disposeCount++,
          );

          return Directionality(
            textDirection: TextDirection.ltr,
            child: MicroSlot(
              mfeId: 'operator_hud',
              load: () => load.future,
              child: liveFeed,
              placeholderBuilder: (_, child) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [const Text('hud-loading'), ?child],
              ),
              errorBuilder: (_, error, _, retry, child) {
                triggerRetry = retry;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [Text('hud-error:$error'), ?child],
                );
              },
              builder: (_, child) =>
                  _ThrowingPane(shouldThrow: crashHud, child: child),
            ),
          );
        }

        await tester.pumpWidget(buildHarness());
        expect(initCount, 1);
        expect(disposeCount, 0);
        expect(find.text('hud-loading'), findsOneWidget);
        expect(find.text('camera:ticks=0'), findsOneWidget);

        // Mutate state on the live child while still loading.
        await tester.tap(find.text('camera:ticks=0'));
        await tester.pump();
        expect(find.text('camera:ticks=1'), findsOneWidget);

        // Complete deferred load: child state must survive transition.
        load.complete();
        await tester.pumpAndSettle();
        expect(find.text('hud-overlay-active'), findsOneWidget);
        expect(find.text('camera:ticks=1'), findsOneWidget);
        expect(initCount, 1);
        expect(disposeCount, 0);

        // Trigger a synchronous build fault inside the loaded MFE.
        crashHud = true;
        await tester.pumpWidget(buildHarness());
        await tester.pump();
        expect(find.textContaining('hud-error:'), findsOneWidget);
        expect(find.text('camera:ticks=1'), findsOneWidget);
        expect(initCount, 1);
        expect(disposeCount, 0);
        expect(tester.takeException(), isNull);

        // Recover via retry: child state still preserved.
        crashHud = false;
        triggerRetry!();
        await tester.pump();
        expect(find.text('hud-overlay-active'), findsOneWidget);
        expect(find.text('camera:ticks=1'), findsOneWidget);
        expect(initCount, 1);
        expect(disposeCount, 0);
      },
    );

    testWidgets(
      'isolates build faults via MicroBoundary, reports to MicroFaultReporter, and keeps sibling pane running',
      (tester) async {
        final reporter = InMemoryFaultReporter();

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                Expanded(
                  child: MicroSlot(
                    mfeId: 'crashing_pane',
                    isAlreadyLoaded: true,
                    faultReporter: reporter,
                    load: () async {},
                    errorBuilder: (_, error, _, _, _) =>
                        Text('isolated:$error'),
                    builder: (_, _) => const _ThrowingPane(shouldThrow: true),
                  ),
                ),
                Expanded(
                  child: MicroSlot(
                    mfeId: 'healthy_pane',
                    isAlreadyLoaded: true,
                    load: () async {},
                    builder: (_, _) => const Text('sibling-healthy'),
                  ),
                ),
              ],
            ),
          ),
        );

        await tester.pump();

        expect(
          find.textContaining('isolated:Bad state: hud-build-crash'),
          findsOneWidget,
        );
        expect(find.text('sibling-healthy'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(reporter.reports, hasLength(1));
        expect(reporter.reports.single.mfeId, 'crashing_pane');
        expect(
          reporter.reports.single.error.toString(),
          contains('hud-build-crash'),
        );
      },
    );

    testWidgets(
      'retries failed deferred loads with FacetdLoader backoff and manual retry',
      (tester) async {
        final clock = FakeFacetdClock(DateTime.utc(2026));
        var attempts = 0;
        VoidCallback? manualRetry;

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: MicroSlot(
              mfeId: 'flaky_mfe',
              clock: clock,
              backoff: const [
                Duration(milliseconds: 50),
                Duration(milliseconds: 100),
              ],
              maxAttempts: 2,
              load: () async {
                attempts++;
                if (attempts <= 2) {
                  throw StateError('network-$attempts');
                }
              },
              placeholder: const Text('loading'),
              errorBuilder: (_, error, _, retry, _) {
                manualRetry = retry;
                return Text('failed:$error');
              },
              builder: (_, _) => const Text('loaded-after-retry'),
            ),
          ),
        );

        await tester.pump();
        expect(attempts, 1);
        expect(
          find.textContaining('failed:Bad state: network-1'),
          findsOneWidget,
        );

        // Advance past first backoff: automatic attempt 2 runs and fails.
        await tester.pump(const Duration(milliseconds: 60));
        expect(attempts, 2);
        expect(
          find.textContaining('failed:Bad state: network-2'),
          findsOneWidget,
        );

        // Attempts exhausted; manual retry succeeds on attempt 3.
        expect(manualRetry, isNotNull);
        manualRetry!();
        await tester.pump();
        expect(attempts, 3);
        expect(find.text('loaded-after-retry'), findsOneWidget);
      },
    );

    testWidgets(
      'supports MicroSlot.registry resolution for nodeId and moduleBuilder',
      (tester) async {
        final bus = MicroContractBus();
        final registry = MicroFederationRegistry(bus: bus);
        addTearDown(() async {
          await registry.dispose();
          bus.dispose();
        });

        registry.registerBundle(
          FacetdBundleRegistration(
            id: 'control_center',
            loadLibrary: () async {},
            builder: (_) => _RegistryStubModule(),
          ),
        );

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                Expanded(
                  child: MicroSlot.registry(
                    registry: registry,
                    mfeId: 'control_center',
                    nodeId: 'console',
                    params: const {'tab': 'playlist'},
                  ),
                ),
                Expanded(
                  child: MicroSlot.registry(
                    registry: registry,
                    mfeId: 'control_center',
                    child: const Text('live-video'),
                    moduleBuilder: (context, module, child) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [const Text('custom-module-builder'), ?child],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        await tester.pump();

        expect(find.text('registry-node:playlist'), findsOneWidget);
        expect(find.text('custom-module-builder'), findsOneWidget);
        expect(find.text('live-video'), findsOneWidget);
      },
    );

    testWidgets('disposes child MicroScope on unmount (INV-05)', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final parentScope = DefaultMicroScope(bus: bus);
      addTearDown(() async {
        await parentScope.dispose();
        bus.dispose();
      });

      MicroScope? capturedChildScope;

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MicroSlot(
            mfeId: 'scoped_mfe',
            parentScope: parentScope,
            isAlreadyLoaded: true,
            load: () async {},
            builder: (context, _) {
              capturedChildScope = MicroScopeProvider.of(context);
              return const Text('mounted');
            },
          ),
        ),
      );

      expect(capturedChildScope, isNotNull);
      expect(identical(capturedChildScope, parentScope), isFalse);
      expect(capturedChildScope!.isDisposed, isFalse);

      // Unmount the MicroSlot: child scope must be disposed, parent stays alive.
      await tester.pumpWidget(const SizedBox.shrink());
      expect(capturedChildScope!.isDisposed, isTrue);
      expect(parentScope.isDisposed, isFalse);
    });
  });
}
