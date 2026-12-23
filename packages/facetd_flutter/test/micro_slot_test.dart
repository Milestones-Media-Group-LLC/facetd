import 'dart:async';

import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_runtime/facetd_runtime.dart' show FakeFacetdClock;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
  final bool Function()? shouldThrowOnConsole;
  final void Function(MicroScope scope)? onConsoleBuild;

  _RegistryStubModule({this.shouldThrowOnConsole, this.onConsoleBuild});

  @override
  void registerOnBus(MicroContractBus bus) {}

  @override
  Map<String, MicroRouteBuilder> get builders => <String, MicroRouteBuilder>{
    'console': (context, params) {
      final scope = MicroScopeProvider.of(context);
      onConsoleBuild?.call(scope);
      if (shouldThrowOnConsole?.call() ?? false) {
        throw StateError('console-build-crash');
      }
      return Text('registry-node:${params['tab']}');
    },
  };
}

class _CountingDisposeScope implements MicroScope {
  final DefaultMicroScope _inner;
  int disposeCalls = 0;

  _CountingDisposeScope({required MicroContractBus bus, MicroScope? parent})
    : _inner = DefaultMicroScope(bus: bus, parent: parent);

  @override
  MicroContractBus get bus => _inner.bus;

  @override
  bool get isDisposed => _inner.isDisposed;

  @override
  void registerSingleton<T extends Object>(
    T instance, {
    FutureOr<void> Function(T instance)? dispose,
  }) => _inner.registerSingleton<T>(instance, dispose: dispose);

  @override
  void registerLazySingleton<T extends Object>(
    T Function() factory, {
    FutureOr<void> Function(T instance)? dispose,
  }) => _inner.registerLazySingleton<T>(factory, dispose: dispose);

  @override
  void registerFactory<T extends Object>(T Function() factory) =>
      _inner.registerFactory<T>(factory);

  @override
  T? maybeGetLocal<T extends Object>() => _inner.maybeGetLocal<T>();

  @override
  T get<T extends Object>() => _inner.get<T>();

  @override
  T? maybeGet<T extends Object>() => _inner.maybeGet<T>();

  @override
  MicroScope createChildScope() =>
      _CountingDisposeScope(bus: bus, parent: this);

  @override
  void onDispose(FutureOr<void> Function() callback) =>
      _inner.onDispose(callback);

  @override
  Future<void> dispose() {
    disposeCalls++;
    return _inner.dispose();
  }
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

    testWidgets(
      'recreates live child scope and preserves faultReporter when switching mfeId through FacetdLoading',
      (tester) async {
        final reporter = InMemoryFaultReporter();
        final loadB = Completer<void>();
        MicroScope? scopeA;
        MicroScope? scopeB;
        var scopeADisposedCallbackRan = false;
        var crashB = false;

        Widget buildSlot(String mfeId, Future<void> Function() load) {
          return Directionality(
            textDirection: TextDirection.ltr,
            child: MicroSlot(
              mfeId: mfeId,
              faultReporter: reporter,
              load: load,
              placeholder: Text('loading:$mfeId'),
              errorBuilder: (_, error, _, _, _) => Text('err:$mfeId:$error'),
              builder: (context, _) {
                final scope = MicroScopeProvider.of(context);
                if (mfeId == 'mfe_a') {
                  if (scopeA == null) {
                    scopeA = scope;
                    scope.registerSingleton<String>('value-from-a');
                    scope.onDispose(() => scopeADisposedCallbackRan = true);
                  }
                  return const Text('mounted:mfe_a');
                }
                if (scopeB == null) {
                  scopeB = scope;
                  scope.registerSingleton<String>('value-from-b');
                  scope.onDispose(() {});
                }
                if (crashB) {
                  throw StateError('mfe-b-build-crash');
                }
                return Text('mounted:mfe_b:${scope.get<String>()}');
              },
            ),
          );
        }

        await tester.pumpWidget(buildSlot('mfe_a', () async {}));
        await tester.pump();
        expect(find.text('mounted:mfe_a'), findsOneWidget);
        expect(scopeA, isNotNull);
        expect(scopeA!.isDisposed, isFalse);

        // Switch to mfe_b which enters FacetdLoading and unmounts MicroBoundary.
        await tester.pumpWidget(buildSlot('mfe_b', () => loadB.future));
        await tester.pump();
        expect(find.text('loading:mfe_b'), findsOneWidget);
        expect(scopeA!.isDisposed, isTrue);
        expect(scopeADisposedCallbackRan, isTrue);

        // Finish loading mfe_b: must receive a fresh live scope.
        loadB.complete();
        await tester.pumpAndSettle();
        expect(find.text('mounted:mfe_b:value-from-b'), findsOneWidget);
        expect(scopeB, isNotNull);
        expect(identical(scopeB, scopeA), isFalse);
        expect(scopeB!.isDisposed, isFalse);

        // Faults inside mfe_b must still report to faultReporter.
        crashB = true;
        await tester.pumpWidget(buildSlot('mfe_b', () => loadB.future));
        await tester.pump();
        expect(find.textContaining('err:mfe_b:'), findsOneWidget);
        expect(reporter.reports, hasLength(1));
        expect(reporter.reports.single.mfeId, 'mfe_b');
      },
    );

    testWidgets(
      'unmounts old MicroBoundary, clears stale error state, and isolates singletons on synchronous mfeId switch',
      (tester) async {
        final reporter = InMemoryFaultReporter();
        MicroScope? scopeA;
        MicroScope? scopeB;
        String? leakedFromA;
        var crashA = false;

        Widget buildSlot(String mfeId) {
          return Directionality(
            textDirection: TextDirection.ltr,
            child: MicroSlot(
              mfeId: mfeId,
              isAlreadyLoaded: true,
              faultReporter: reporter,
              load: () async {},
              errorBuilder: (_, error, _, _, _) => Text('err:$mfeId:$error'),
              builder: (context, _) {
                final scope = MicroScopeProvider.of(context);
                if (mfeId == 'mfe_a') {
                  if (scopeA == null) {
                    scopeA = scope;
                    scope.registerSingleton<String>('secret-from-a');
                  }
                  if (crashA) {
                    throw StateError('mfe-a-crash');
                  }
                  return const Text('mounted:mfe_a');
                }
                scopeB = scope;
                leakedFromA = scope.maybeGet<String>();
                return const Text('mounted:mfe_b');
              },
            ),
          );
        }

        await tester.pumpWidget(buildSlot('mfe_a'));
        expect(find.text('mounted:mfe_a'), findsOneWidget);
        expect(scopeA, isNotNull);

        // Put mfe_a's MicroBoundary into _hasError state.
        crashA = true;
        await tester.pumpWidget(buildSlot('mfe_a'));
        await tester.pump();
        expect(find.textContaining('err:mfe_a:'), findsOneWidget);
        expect(reporter.reports, hasLength(1));

        // Synchronously switch to already-loaded mfe_b.
        await tester.pumpWidget(buildSlot('mfe_b'));
        await tester.pump();
        expect(find.text('mounted:mfe_b'), findsOneWidget);
        expect(find.textContaining('err:'), findsNothing);
        expect(scopeA!.isDisposed, isTrue);
        expect(scopeB, isNotNull);
        expect(identical(scopeB, scopeA), isFalse);
        expect(scopeB!.isDisposed, isFalse);
        expect(leakedFromA, isNull);
      },
    );

    testWidgets(
      'recreates live child scope when recovering from missing nodeId to valid nodeId',
      (tester) async {
        final bus = MicroContractBus();
        final registry = MicroFederationRegistry(bus: bus);
        final reporter = InMemoryFaultReporter();
        final observedScopes = <MicroScope>[];
        var shouldThrow = false;

        addTearDown(() async {
          await registry.dispose();
          bus.dispose();
        });

        registry.registerBundle(
          FacetdBundleRegistration(
            id: 'control_center',
            loadLibrary: () async {},
            builder: (_) => _RegistryStubModule(
              shouldThrowOnConsole: () => shouldThrow,
              onConsoleBuild: (scope) {
                if (observedScopes.isEmpty ||
                    !identical(observedScopes.last, scope)) {
                  observedScopes.add(scope);
                }
              },
            ),
          ),
        );

        Widget buildSlot(String nodeId) {
          return Directionality(
            textDirection: TextDirection.ltr,
            child: MicroSlot.registry(
              registry: registry,
              mfeId: 'control_center',
              nodeId: nodeId,
              params: const {'tab': 'live'},
              faultReporter: reporter,
              errorBuilder: (_, error, _, _, _) => Text('err:$error'),
            ),
          );
        }

        // Mount valid nodeId first.
        await tester.pumpWidget(buildSlot('console'));
        await tester.pump();
        expect(find.text('registry-node:live'), findsOneWidget);
        expect(observedScopes, hasLength(1));
        final firstScope = observedScopes.first;
        expect(firstScope.isDisposed, isFalse);

        // Switch to missing nodeId: MicroBoundary unmounts and disposes firstScope.
        await tester.pumpWidget(buildSlot('missing_node'));
        await tester.pump();
        expect(
          find.textContaining('has no builder registered'),
          findsOneWidget,
        );
        expect(firstScope.isDisposed, isTrue);

        // Recover back to valid nodeId: must allocate a fresh live scope.
        await tester.pumpWidget(buildSlot('console'));
        await tester.pump();
        expect(find.text('registry-node:live'), findsOneWidget);
        expect(observedScopes, hasLength(2));
        final secondScope = observedScopes.last;
        expect(identical(secondScope, firstScope), isFalse);
        expect(secondScope.isDisposed, isFalse);
        expect(() => secondScope.registerSingleton<int>(42), returnsNormally);

        // Faults after recovery still reach faultReporter.
        shouldThrow = true;
        await tester.pumpWidget(buildSlot('console'));
        await tester.pump();
        expect(find.textContaining('console-build-crash'), findsOneWidget);
        expect(reporter.reports, hasLength(1));
        expect(reporter.reports.single.mfeId, 'control_center');
      },
    );

    testWidgets(
      'recreates child scope when parentScope, inherited MicroScopeProvider, or faultReporter updates',
      (tester) async {
        final bus = MicroContractBus();
        final parentA = DefaultMicroScope(bus: bus)
          ..registerSingleton<String>('from-parent-a');
        final parentB = DefaultMicroScope(bus: bus)
          ..registerSingleton<String>('from-parent-b');
        final inheritedA = DefaultMicroScope(bus: bus)
          ..registerSingleton<String>('from-inherited-a');
        final inheritedB = DefaultMicroScope(bus: bus)
          ..registerSingleton<String>('from-inherited-b');
        final reporterA = InMemoryFaultReporter();
        final reporterB = InMemoryFaultReporter();

        addTearDown(() async {
          await parentA.dispose();
          await parentB.dispose();
          await inheritedA.dispose();
          await inheritedB.dispose();
          bus.dispose();
        });

        MicroScope? activeScope;
        var shouldThrow = false;

        Widget buildTree({
          required MicroScope inheritedScope,
          MicroScope? explicitParent,
          required MicroFaultReporter reporter,
        }) {
          return Directionality(
            textDirection: TextDirection.ltr,
            child: MicroScopeProvider(
              scope: inheritedScope,
              child: MicroSlot(
                mfeId: 'dynamic_scope_mfe',
                isAlreadyLoaded: true,
                parentScope: explicitParent,
                faultReporter: reporter,
                load: () async {},
                errorBuilder: (_, error, _, _, _) => Text('err:$error'),
                builder: (context, _) {
                  final scope = MicroScopeProvider.of(context);
                  activeScope = scope;
                  if (shouldThrow) {
                    throw StateError('reporter-check-crash');
                  }
                  return Text('origin:${scope.get<String>()}');
                },
              ),
            ),
          );
        }

        await tester.pumpWidget(
          buildTree(
            inheritedScope: inheritedA,
            explicitParent: parentA,
            reporter: reporterA,
          ),
        );
        expect(find.text('origin:from-parent-a'), findsOneWidget);
        final scope1 = activeScope!;
        expect(scope1.isDisposed, isFalse);

        // Update explicit parentScope and faultReporter.
        await tester.pumpWidget(
          buildTree(
            inheritedScope: inheritedA,
            explicitParent: parentB,
            reporter: reporterB,
          ),
        );
        expect(find.text('origin:from-parent-b'), findsOneWidget);
        final scope2 = activeScope!;
        expect(scope1.isDisposed, isTrue);
        expect(identical(scope2, scope1), isFalse);
        expect(scope2.isDisposed, isFalse);

        // Trigger fault: must report to reporterB, not reporterA.
        shouldThrow = true;
        await tester.pumpWidget(
          buildTree(
            inheritedScope: inheritedA,
            explicitParent: parentB,
            reporter: reporterB,
          ),
        );
        await tester.pump();
        expect(reporterA.reports, isEmpty);
        expect(reporterB.reports, hasLength(1));

        // Transition from explicit parentScope to inherited MicroScopeProvider.
        shouldThrow = false;
        await tester.pumpWidget(
          buildTree(
            inheritedScope: inheritedA,
            explicitParent: null,
            reporter: reporterB,
          ),
        );
        expect(find.text('origin:from-inherited-a'), findsOneWidget);
        final scope3 = activeScope!;
        expect(scope2.isDisposed, isTrue);
        expect(scope3.isDisposed, isFalse);

        // Update ancestor MicroScopeProvider: didChangeDependencies must recreate scope.
        await tester.pumpWidget(
          buildTree(
            inheritedScope: inheritedB,
            explicitParent: null,
            reporter: reporterB,
          ),
        );
        expect(find.text('origin:from-inherited-b'), findsOneWidget);
        final scope4 = activeScope!;
        expect(scope3.isDisposed, isTrue);
        expect(identical(scope4, scope3), isFalse);
        expect(scope4.isDisposed, isFalse);
      },
    );

    testWidgets(
      'preserves live caller-owned stateful child across async and synchronous mfeId switches',
      (tester) async {
        final loadB = Completer<void>();
        var initCount = 0;
        var disposeCount = 0;

        Widget buildSlot({
          required String mfeId,
          required bool isAlreadyLoaded,
          required Future<void> Function() load,
        }) {
          final liveFeed = _LiveStatefulCanvas(
            label: 'camera',
            onInit: () => initCount++,
            onDispose: () => disposeCount++,
          );
          return Directionality(
            textDirection: TextDirection.ltr,
            child: MicroSlot(
              mfeId: mfeId,
              isAlreadyLoaded: isAlreadyLoaded,
              load: load,
              child: liveFeed,
              placeholderBuilder: (_, child) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [Text('loading:$mfeId'), ?child],
              ),
              builder: (_, child) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [Text('mounted:$mfeId'), ?child],
              ),
            ),
          );
        }

        await tester.pumpWidget(
          buildSlot(mfeId: 'mfe_a', isAlreadyLoaded: true, load: () async {}),
        );
        expect(find.text('mounted:mfe_a'), findsOneWidget);
        expect(find.text('camera:ticks=0'), findsOneWidget);
        expect(initCount, 1);
        expect(disposeCount, 0);

        await tester.tap(find.text('camera:ticks=0'));
        await tester.pump();
        expect(find.text('camera:ticks=1'), findsOneWidget);

        // Async switch through FacetdLoading to mfe_b.
        await tester.pumpWidget(
          buildSlot(
            mfeId: 'mfe_b',
            isAlreadyLoaded: false,
            load: () => loadB.future,
          ),
        );
        await tester.pump();
        expect(find.text('loading:mfe_b'), findsOneWidget);
        expect(find.text('camera:ticks=1'), findsOneWidget);
        expect(initCount, 1);
        expect(disposeCount, 0);

        loadB.complete();
        await tester.pumpAndSettle();
        expect(find.text('mounted:mfe_b'), findsOneWidget);
        expect(find.text('camera:ticks=1'), findsOneWidget);
        expect(initCount, 1);
        expect(disposeCount, 0);

        // Synchronous switch from loaded mfe_b to already-loaded mfe_c.
        await tester.pumpWidget(
          buildSlot(mfeId: 'mfe_c', isAlreadyLoaded: true, load: () async {}),
        );
        await tester.pump();
        expect(find.text('mounted:mfe_c'), findsOneWidget);
        expect(find.text('camera:ticks=1'), findsOneWidget);
        expect(initCount, 1);
        expect(disposeCount, 0);
      },
    );

    testWidgets(
      'disposes custom child MicroScope exactly once across synchronous updates and unmount',
      (tester) async {
        final bus = MicroContractBus();
        final parent = _CountingDisposeScope(bus: bus);
        addTearDown(() async {
          await parent.dispose();
          bus.dispose();
        });

        final captured = <_CountingDisposeScope>[];

        Widget buildSlot(String mfeId) {
          return Directionality(
            textDirection: TextDirection.ltr,
            child: MicroSlot(
              mfeId: mfeId,
              parentScope: parent,
              isAlreadyLoaded: true,
              load: () async {},
              builder: (context, _) {
                final scope =
                    MicroScopeProvider.of(context) as _CountingDisposeScope;
                if (captured.isEmpty || !identical(captured.last, scope)) {
                  captured.add(scope);
                }
                return Text('mounted:$mfeId');
              },
            ),
          );
        }

        await tester.pumpWidget(buildSlot('mfe_a'));
        expect(captured, hasLength(1));
        expect(captured[0].disposeCalls, 0);

        // Synchronous mfeId switch disposes first scope once (MicroBoundary.dispose skips it).
        await tester.pumpWidget(buildSlot('mfe_b'));
        expect(captured, hasLength(2));
        expect(captured[0].isDisposed, isTrue);
        expect(captured[0].disposeCalls, 1);
        expect(captured[1].isDisposed, isFalse);
        expect(captured[1].disposeCalls, 0);

        // Unmounting MicroSlot disposes second scope once.
        await tester.pumpWidget(const SizedBox.shrink());
        expect(captured[1].isDisposed, isTrue);
        expect(captured[1].disposeCalls, 1);
        expect(parent.disposeCalls, 0);
      },
    );

    testWidgets(
      'default fallback retry button is keyboard-focusable and activates on Enter and Space inside MaterialApp',
      (tester) async {
        var attempts = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: MicroSlot(
              mfeId: 'retry_mfe',
              maxAttempts: 1,
              load: () async {
                attempts++;
                if (attempts < 3) {
                  throw StateError('load-failed-$attempts');
                }
              },
              builder: (context, _) => const Text('retry-recovered'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(attempts, 1);
        final retryButtonFinder = find.byType(FilledButton);
        expect(retryButtonFinder, findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        final buttonSize = tester.getSize(retryButtonFinder);
        expect(buttonSize.width, greaterThanOrEqualTo(48));
        expect(buttonSize.height, greaterThanOrEqualTo(48));

        // Tab to focus the retry button and activate with Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focusElement = tester.element(find.text('Retry'));
        expect(Focus.of(focusElement).hasFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(attempts, 2);

        // Activate again with Space to recover.
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(attempts, 3);
        expect(find.text('retry-recovered'), findsOneWidget);
      },
    );

    testWidgets(
      'default fallback retry button is keyboard-focusable and activates on Enter and Space without MaterialApp',
      (tester) async {
        var attempts = 0;

        await tester.pumpWidget(
          MicroSlot(
            mfeId: 'standalone_retry_mfe',
            maxAttempts: 1,
            load: () async {
              attempts++;
              if (attempts < 3) {
                throw StateError('standalone-load-failed-$attempts');
              }
            },
            builder: (context, _) => const Directionality(
              textDirection: TextDirection.ltr,
              child: Text('standalone-recovered'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(attempts, 1);
        final retryButtonFinder = find.byType(FilledButton);
        expect(retryButtonFinder, findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        final buttonSize = tester.getSize(retryButtonFinder);
        expect(buttonSize.width, greaterThanOrEqualTo(48));
        expect(buttonSize.height, greaterThanOrEqualTo(48));

        // Tab to focus the retry button and activate with Enter.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focusElement = tester.element(find.text('Retry'));
        expect(Focus.of(focusElement).hasFocus, isTrue);

        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(attempts, 2);

        // Activate again with Space to recover.
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(attempts, 3);
        expect(find.text('standalone-recovered'), findsOneWidget);
      },
    );
  });
}
