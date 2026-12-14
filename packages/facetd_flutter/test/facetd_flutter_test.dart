import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

class TestIntent implements MicroIntent {}

class TestResult implements MicroResult {}

class TestEvent implements MicroEvent {}

class OtherIntent implements MicroIntent {}

class _Disposable {
  final String name;
  bool disposed = false;
  _Disposable(this.name);
}

class _Counter {
  static int instances = 0;
  _Counter() {
    instances++;
  }
}

class _RecordingInterceptor extends MicroBusInterceptor {
  final dispatched = <MicroIntent>[];
  final resolved = <(MicroIntent, MicroResolution<MicroResult>, Duration)>[];
  final events = <MicroEvent>[];

  @override
  void onIntentDispatch(MicroIntent intent) => dispatched.add(intent);

  @override
  void onIntentResolved(
    MicroIntent intent,
    MicroResolution<MicroResult> resolution,
    Duration elapsed,
  ) => resolved.add((intent, resolution, elapsed));

  @override
  void onEventFired(MicroEvent event) => events.add(event);
}

/// Minimal federation stand-in used to exercise [MicroFederationRegistry].
class _FakeFederation extends MicroAppModule {
  final MicroScope scope;
  final String prefix = '/fake';
  int registerCalls = 0;

  _FakeFederation(this.scope);

  @override
  void registerOnBus(MicroContractBus bus) {
    registerCalls++;
    bus.registerIntentHandler<TestIntent, TestResult>(
      (intent) async => MicroCompleted(TestResult()),
    );
  }

  @override
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) {
    final name = settings.name;
    if (name == null || !Uri.parse(name).path.startsWith(prefix)) {
      return null;
    }
    return MicroPage<Object?>(
      key: key,
      name: name,
      arguments: settings.arguments,
      restorationId: restorationId,
      child: MicroBoundary<TestIntent, TestResult>(
        scope: scope.createChildScope(),
        child: Text('Mounted $name'),
      ),
    );
  }
}

void main() {
  group('MicroContractBus', () {
    late MicroContractBus bus;

    setUp(() {
      bus = MicroContractBus();
    });

    tearDown(() {
      bus.dispose();
    });

    test('registers and dispatches intent', () async {
      bus.registerIntentHandler<TestIntent, TestResult>((intent) async {
        return MicroCompleted(TestResult());
      });

      final resolution = await bus.dispatch<TestIntent, TestResult>(
        TestIntent(),
      );
      expect(resolution, isA<MicroCompleted<TestResult>>());
    });

    test('throws StateError if handler already registered', () {
      bus.registerIntentHandler<TestIntent, TestResult>(
        (intent) async => MicroCompleted(TestResult()),
      );
      expect(
        () => bus.registerIntentHandler<TestIntent, TestResult>(
          (intent) async => MicroCompleted(TestResult()),
        ),
        throwsStateError,
      );
    });

    test('throws StateError if dispatching without handler', () async {
      expect(
        () => bus.dispatch<TestIntent, TestResult>(TestIntent()),
        throwsStateError,
      );
    });

    test('broadcasts events', () async {
      final events = <TestEvent>[];
      bus.on<TestEvent>().listen(events.add);

      bus.fireEvent(TestEvent());
      bus.fireEvent(TestEvent());

      await Future<void>.delayed(Duration.zero);
      expect(events.length, 2);
    });

    test('BusSubscription.cancel unregisters the handler', () async {
      final subscription = bus.registerIntentHandler<TestIntent, TestResult>(
        (intent) async => MicroCompleted(TestResult()),
      );
      expect(bus.hasHandler<TestIntent>(), isTrue);

      subscription.cancel();
      expect(subscription.isCancelled, isTrue);
      expect(bus.hasHandler<TestIntent>(), isFalse);
      expect(
        () => bus.dispatch<TestIntent, TestResult>(TestIntent()),
        throwsStateError,
      );

      // Cancelling twice is a no-op and re-registration is allowed again.
      subscription.cancel();
      bus.registerIntentHandler<TestIntent, TestResult>(
        (intent) async => MicroCompleted(TestResult()),
      );
      expect(bus.hasHandler<TestIntent>(), isTrue);
    });

    test('cancelling a stale subscription does not remove a newer handler', () {
      final first = bus.registerIntentHandler<TestIntent, TestResult>(
        (intent) async => MicroCompleted(TestResult()),
      );
      first.cancel();
      bus.registerIntentHandler<TestIntent, TestResult>(
        (intent) async => const MicroCancelled(),
      );
      first.cancel();
      expect(bus.hasHandler<TestIntent>(), isTrue);
    });

    test(
      'dispatch with timeout resolves to MicroFaulted(TimeoutException)',
      () async {
        final never = Completer<MicroResolution<TestResult>>();
        bus.registerIntentHandler<TestIntent, TestResult>(
          (intent) => never.future,
        );

        final stopwatch = Stopwatch()..start();
        final resolution = await bus.dispatch<TestIntent, TestResult>(
          TestIntent(),
          timeout: const Duration(milliseconds: 50),
        );
        stopwatch.stop();

        expect(resolution, isA<MicroFaulted<TestResult>>());
        final faulted = resolution as MicroFaulted<TestResult>;
        expect(faulted.error, isA<TimeoutException>());
        expect(stopwatch.elapsedMilliseconds, lessThan(1000));
      },
    );

    test(
      'uncaught synchronous handler exception becomes MicroFaulted',
      () async {
        bus.registerIntentHandler<TestIntent, TestResult>(
          (intent) => throw StateError('boom'),
        );

        final resolution = await bus.dispatch<TestIntent, TestResult>(
          TestIntent(),
        );
        expect(resolution, isA<MicroFaulted<TestResult>>());
        final faulted = resolution as MicroFaulted<TestResult>;
        expect(faulted.error, isA<StateError>());
        expect(faulted.stackTrace, isNotNull);
      },
    );

    test('asynchronous handler exception becomes MicroFaulted and notifies interceptors', () async {
      final interceptor = _RecordingInterceptor();
      bus.addInterceptor(interceptor);
      bus.registerIntentHandler<TestIntent, TestResult>((intent) async {
        await Future<void>.delayed(Duration.zero);
        throw Exception('async failure');
      });

      final resolution = await bus.dispatch<TestIntent, TestResult>(
        TestIntent(),
      );
      expect(resolution, isA<MicroFaulted<TestResult>>());
      expect(interceptor.resolved, hasLength(1));
      expect(interceptor.resolved.single.$2, isA<MicroFaulted<MicroResult>>());
    });

    test(
      'interceptors observe dispatch, resolution timing and events',
      () async {
        final interceptor = _RecordingInterceptor();
        final subscription = bus.addInterceptor(interceptor);
        bus.registerIntentHandler<TestIntent, TestResult>((intent) async {
          await Future<void>.delayed(const Duration(milliseconds: 5));
          return MicroCompleted(TestResult());
        });

        final intent = TestIntent();
        await bus.dispatch<TestIntent, TestResult>(intent);
        bus.fireEvent(TestEvent());

        expect(interceptor.dispatched, [same(intent)]);
        expect(interceptor.resolved, hasLength(1));
        expect(interceptor.resolved.single.$1, same(intent));
        expect(
          interceptor.resolved.single.$2,
          isA<MicroCompleted<MicroResult>>(),
        );
        expect(interceptor.resolved.single.$3, greaterThan(Duration.zero));
        expect(interceptor.events, hasLength(1));

        subscription.cancel();
        bus.fireEvent(TestEvent());
        await bus.dispatch<TestIntent, TestResult>(TestIntent());
        expect(interceptor.events, hasLength(1));
        expect(interceptor.dispatched, hasLength(1));
      },
    );

    test(
      'lazyHandlerResolver gets one chance to register a missing handler',
      () async {
        final resolvedTypes = <Type>[];
        bus.lazyHandlerResolver = (type) async {
          resolvedTypes.add(type);
          if (type == TestIntent) {
            bus.registerIntentHandler<TestIntent, TestResult>(
              (intent) async => MicroCompleted(TestResult()),
            );
          }
        };

        final resolution = await bus.dispatch<TestIntent, TestResult>(
          TestIntent(),
        );
        expect(resolution, isA<MicroCompleted<TestResult>>());
        expect(resolvedTypes, [TestIntent]);

        // Resolver that cannot help → the usual StateError is preserved.
        await expectLater(
          bus.dispatch<OtherIntent, TestResult>(OtherIntent()),
          throwsStateError,
        );
        expect(resolvedTypes, [TestIntent, OtherIntent]);

        // Resolver is not consulted when a handler already exists.
        await bus.dispatch<TestIntent, TestResult>(TestIntent());
        expect(resolvedTypes, hasLength(2));
      },
    );

    test('constructor interceptors are honoured and removable', () async {
      final interceptor = _RecordingInterceptor();
      final localBus = MicroContractBus(interceptors: [interceptor]);
      localBus.fireEvent(TestEvent());
      expect(interceptor.events, hasLength(1));
      expect(localBus.removeInterceptor(interceptor), isTrue);
      expect(localBus.removeInterceptor(interceptor), isFalse);
      localBus.dispose();
    });
  });

  group('DefaultMicroScope', () {
    late MicroContractBus bus;
    late DefaultMicroScope scope;

    setUp(() {
      bus = MicroContractBus();
      scope = DefaultMicroScope(bus: bus);
      _Counter.instances = 0;
    });

    tearDown(() {
      bus.dispose();
    });

    test('executes disposers in LIFO order', () async {
      final order = <int>[];

      scope.onDispose(() => order.add(1));
      scope.onDispose(() => order.add(2));
      scope.onDispose(() => order.add(3));

      await scope.dispose();
      expect(order, [3, 2, 1]);
    });

    test('resolves eager singletons, lazy singletons and factories', () {
      final eager = _Disposable('eager');
      scope.registerSingleton<_Disposable>(eager);
      scope.registerLazySingleton<_Counter>(_Counter.new);
      scope.registerFactory<StringBuffer>(StringBuffer.new);

      expect(scope.get<_Disposable>(), same(eager));
      expect(_Counter.instances, 0);
      final lazyA = scope.get<_Counter>();
      final lazyB = scope.get<_Counter>();
      expect(lazyA, same(lazyB));
      expect(_Counter.instances, 1);

      final factoryA = scope.get<StringBuffer>();
      final factoryB = scope.get<StringBuffer>();
      expect(factoryA, isNot(same(factoryB)));
    });

    test(
      'get throws StateError and maybeGet returns null for unknown types',
      () {
        expect(() => scope.get<_Disposable>(), throwsStateError);
        expect(scope.maybeGet<_Disposable>(), isNull);
      },
    );

    test(
      'child scope falls back to parent and isolates its own bindings',
      () async {
        final shared = _Disposable('shared');
        scope.registerSingleton<_Disposable>(shared);

        final child = scope.createChildScope();
        expect(child.bus, same(bus));
        expect(child.get<_Disposable>(), same(shared));

        child.registerSingleton<_Counter>(_Counter());
        expect(child.maybeGet<_Counter>(), isNotNull);
        expect(scope.maybeGet<_Counter>(), isNull);

        await child.dispose();
        expect(scope.get<_Disposable>(), same(shared));
      },
    );

    test('disposing a child disposes child singletons LIFO without touching the parent', () async {
      final order = <String>[];
      final parentOwned = _Disposable('parent');
      scope.registerSingleton<_Disposable>(
        parentOwned,
        dispose: (d) {
          d.disposed = true;
          order.add(d.name);
        },
      );

      final child = scope.createChildScope();
      final childA = _Disposable('childA');
      child.registerSingleton<_Disposable>(
        childA,
        dispose: (d) {
          d.disposed = true;
          order.add(d.name);
        },
      );
      child.registerLazySingleton<_Counter>(
        _Counter.new,
        dispose: (_) => order.add('lazyCounter'),
      );
      child.get<_Counter>();

      await child.dispose();
      expect(order, ['lazyCounter', 'childA']);
      expect(parentOwned.disposed, isFalse);

      await scope.dispose();
      expect(order, ['lazyCounter', 'childA', 'parent']);
    });

    test('lazy singleton dispose is skipped when never instantiated', () async {
      var disposed = false;
      scope.registerLazySingleton<_Counter>(
        _Counter.new,
        dispose: (_) => disposed = true,
      );
      await scope.dispose();
      expect(disposed, isFalse);
      expect(_Counter.instances, 0);
    });

    test('rejects use after dispose', () async {
      await scope.dispose();
      expect(
        () => scope.registerSingleton<_Disposable>(_Disposable('x')),
        throwsStateError,
      );
      expect(() => scope.createChildScope(), throwsStateError);
      expect(() => scope.onDispose(() {}), throwsStateError);
    });
  });

  group('MicroBoundary', () {
    testWidgets('renders child normally if no error', (tester) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);

      await tester.pumpWidget(
        MaterialApp(
          home: MicroBoundary<TestIntent, TestResult>(
            scope: scope,
            child: const Text('Hello, MFE!'),
          ),
        ),
      );

      expect(find.text('Hello, MFE!'), findsOneWidget);
    });

    testWidgets(
      'traps exception and shows fallback UI without crashing MaterialApp',
      (tester) async {
        final bus = MicroContractBus();
        final scope = DefaultMicroScope(bus: bus);

        await tester.pumpWidget(
          MaterialApp(
            home: MicroBoundary<TestIntent, TestResult>(
              scope: scope,
              child: Builder(
                builder: (context) {
                  throw Exception('Intentional Crash');
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('This section stopped working'), findsOneWidget);
        expect(find.text('Exception: Intentional Crash'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'does not leave global ErrorWidget.builder or FlutterError.onError mutated',
      (tester) async {
        final bus = MicroContractBus();
        final scope = DefaultMicroScope(bus: bus);
        final originalBuilder = ErrorWidget.builder;
        final originalOnError = FlutterError.onError;

        await tester.pumpWidget(
          MaterialApp(
            home: MicroBoundary<TestIntent, TestResult>(
              scope: scope,
              child: Builder(builder: (_) => throw StateError('subtree fault')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('This section stopped working'), findsOneWidget);
        expect(ErrorWidget.builder, same(originalBuilder));
        expect(FlutterError.onError, same(originalOnError));
      },
    );

    testWidgets(
      'Retry remounts the child once the fault condition is cleared',
      (tester) async {
        final bus = MicroContractBus();
        final scope = DefaultMicroScope(bus: bus);
        var shouldFault = true;

        await tester.pumpWidget(
          MaterialApp(
            home: MicroBoundary<TestIntent, TestResult>(
              scope: scope,
              child: Builder(
                builder: (context) {
                  if (shouldFault) throw StateError('transient fault');
                  return const Text('Recovered child');
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('This section stopped working'), findsOneWidget);
        expect(find.text('Recovered child'), findsNothing);

        shouldFault = false;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(find.text('This section stopped working'), findsNothing);
        expect(find.text('Recovered child'), findsOneWidget);
      },
    );

    testWidgets('Retry while the fault persists keeps showing the fallback', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      var buildAttempts = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: MicroBoundary<TestIntent, TestResult>(
            scope: scope,
            child: Builder(
              builder: (context) {
                buildAttempts++;
                throw StateError('persistent fault');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(buildAttempts, 1);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(buildAttempts, 2);
      expect(find.text('This section stopped working'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'reports exactly one MicroFaultReport per fault with an incrementing retryCount',
      (tester) async {
        final bus = MicroContractBus();
        final reporter = InMemoryFaultReporter();
        final root = DefaultMicroScope(bus: bus)
          ..registerSingleton<MicroFaultReporter>(reporter);
        var faulting = true;

        await tester.pumpWidget(
          MaterialApp(
            // initialRoute also generates `/` and `/shop`; only the target mounts a boundary.
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => settings.name != '/shop/7?x=1'
                  ? const SizedBox()
                  : MicroBoundary<TestIntent, TestResult>(
                      // Resolved through the child scope's parent fallback.
                      scope: root.createChildScope(),
                      mfeId: 'shop',
                      routeName: '/shop/:id',
                      child: Builder(
                        builder: (context) {
                          if (faulting) throw StateError('shop fault');
                          return const Text('Recovered');
                        },
                      ),
                    ),
            ),
            initialRoute: '/shop/7?x=1',
          ),
        );
        await tester.pumpAndSettle();

        expect(reporter.reports, hasLength(1));
        final first = reporter.reports.single;
        expect(first.mfeId, 'shop');
        expect(first.route, '/shop/:id');
        expect(first.location, '/shop/7?x=1');
        expect(first.error, isA<StateError>());
        expect(first.retryCount, 0);

        // Rebuilding the fallback does not report again.
        await tester.pump();
        expect(reporter.reports, hasLength(1));

        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(reporter.reports.map((r) => r.retryCount), [0, 1]);

        faulting = false;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text('Recovered'), findsOneWidget);
        expect(reporter.reports, hasLength(2), reason: 'no fault, no report');
        expect(tester.takeException(), isNull);

        await root.dispose();
        bus.dispose();
      },
    );

    testWidgets('faults without a registered reporter are only rendered', (
      tester,
    ) async {
      final bus = MicroContractBus();
      await tester.pumpWidget(
        MaterialApp(
          home: MicroBoundary<TestIntent, TestResult>(
            scope: DefaultMicroScope(bus: bus),
            child: Builder(builder: (_) => throw StateError('quiet')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('This section stopped working'), findsOneWidget);
      expect(tester.takeException(), isNull);
      bus.dispose();
    });

    test('InMemoryFaultReporter keeps the latest reports and notifies', () {
      final reporter = InMemoryFaultReporter(capacity: 2);
      var notifications = 0;
      reporter.addListener(() => notifications++);
      for (var i = 0; i < 3; i++) {
        reporter.report(
          MicroFaultReport(
            error: 'e$i',
            stackTrace: StackTrace.empty,
            retryCount: i,
            timestamp: DateTime(2026),
          ),
        );
      }

      expect(reporter.reports.map((r) => r.error), ['e1', 'e2']);
      expect(notifications, 3);
    });

    testWidgets('uses custom fallbackBuilder when provided', (tester) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);

      await tester.pumpWidget(
        MaterialApp(
          home: MicroBoundary<TestIntent, TestResult>(
            scope: scope,
            fallbackBuilder: (_) => const Text('Custom fallback'),
            child: Builder(builder: (_) => throw Exception('x')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Custom fallback'), findsOneWidget);
      expect(find.text('This section stopped working'), findsNothing);
    });

    testWidgets(
      'exposes its scope via MicroScopeProvider and disposes it on unmount',
      (tester) async {
        final bus = MicroContractBus();
        final scope = DefaultMicroScope(bus: bus);
        var disposed = false;
        scope.onDispose(() => disposed = true);
        MicroScope? seenScope;
        var mounted = 0;
        var unmounted = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: MicroBoundary<TestIntent, TestResult>(
              scope: scope,
              onMount: () => mounted++,
              onUnmount: () => unmounted++,
              child: Builder(
                builder: (context) {
                  seenScope = MicroScopeProvider.of(context);
                  return const Text('child');
                },
              ),
            ),
          ),
        );

        expect(seenScope, same(scope));
        expect(mounted, 1);
        expect(disposed, isFalse);

        await tester.pumpWidget(const MaterialApp(home: Text('other')));
        await tester.pump();

        expect(unmounted, 1);
        expect(disposed, isTrue);
      },
    );

    testWidgets('MicroScopeProvider.of throws outside a boundary', (
      tester,
    ) async {
      Object? caught;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              try {
                MicroScopeProvider.of(context);
              } catch (e) {
                caught = e;
              }
              expect(MicroScopeProvider.maybeOf(context), isNull);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(caught, isA<StateError>());
    });

    testWidgets(
      'localeOverride applies Localizations.override to the subtree',
      (tester) async {
        final bus = MicroContractBus();
        final scope = DefaultMicroScope(bus: bus);
        Locale? seen;

        await tester.pumpWidget(
          MaterialApp(
            home: MicroBoundary<TestIntent, TestResult>(
              scope: scope,
              localeOverride: const Locale('de', 'DE'),
              child: Builder(
                builder: (context) {
                  seen = Localizations.localeOf(context);
                  return const Text('localized');
                },
              ),
            ),
          ),
        );

        expect(seen, const Locale('de', 'DE'));
      },
    );
  });

  group('MicroFederationRegistry', () {
    late MicroContractBus bus;
    late MicroFederationRegistry registry;
    late int loadCalls;
    _FakeFederation? built;

    FacetdBundleRegistration bundle({List<MicroRouteGuard> guards = const []}) {
      return FacetdBundleRegistration(
        id: 'fake',
        // Resolve on a microtask (like a real `loadLibrary()` in tests) so the
        // loader also completes under the fake clock of `testWidgets`.
        loadLibrary: () async {
          loadCalls++;
          await Future<void>.value();
        },
        builder: (scope) => built = _FakeFederation(scope),
        guards: guards,
        intents: const {TestIntent},
      );
    }

    setUp(() {
      bus = MicroContractBus();
      registry = MicroFederationRegistry(bus: bus);
      loadCalls = 0;
      built = null;
    });

    tearDown(() async {
      await registry.dispose();
      bus.dispose();
    });

    test(
      'FacetdBundleRegistration.handlesIntent checks declared intent types',
      () {
        final b = bundle();
        expect(b.handlesIntent(TestIntent), isTrue);
        expect(b.handlesIntent(OtherIntent), isFalse);
      },
    );

    test('rejects duplicate bundles and unknown ids', () async {
      final b = bundle();
      registry.registerBundle(b);
      expect(registry.bundles, [same(b)]);
      expect(registry.bundleById('fake'), same(b));
      expect(registry.bundleForIntent(TestIntent), same(b));
      expect(() => registry.registerBundle(bundle()), throwsStateError);
      await expectLater(
        registry.ensureLoaded('missing'),
        throwsA(
          isA<UnknownFacetdException>().having(
            (e) => e.toString(),
            'toString',
            contains('FacetdBundleRegistration'),
          ),
        ),
      );
    });

    test(
      'ensureLoaded loads the library and runs registerOnBus exactly once',
      () async {
        registry.registerBundle(bundle());
        expect(registry.isLoaded('fake'), isFalse);

        final results = await Future.wait([
          registry.ensureLoaded('fake'),
          registry.ensureLoaded('fake'),
        ]);
        await registry.ensureLoaded('fake');

        expect(results[0], same(results[1]));
        expect(loadCalls, 1);
        expect(registry.registerOnBusCount('fake'), 1);
        expect(built!.registerCalls, 1);
        expect(registry.isLoaded('fake'), isTrue);
        expect(bus.hasHandler<TestIntent>(), isTrue);
        expect(registry.moduleFor('fake'), same(built));
      },
    );

    test('dispatch lazily loads the MFE owning the intent', () async {
      registry.registerBundle(bundle());
      expect(bus.hasHandler<TestIntent>(), isFalse);

      final resolution = await registry.dispatch<TestIntent, TestResult>(
        TestIntent(),
      );
      expect(resolution, isA<MicroCompleted<TestResult>>());
      expect(loadCalls, 1);
    });

    test('installs itself as the bus lazyHandlerResolver so raw bus dispatches load the owner', () async {
      registry.registerBundle(bundle());
      expect(bus.lazyHandlerResolver, isNotNull);

      final resolution = await bus.dispatch<TestIntent, TestResult>(
        TestIntent(),
      );
      expect(resolution, isA<MicroCompleted<TestResult>>());
      expect(loadCalls, 1);
      expect(registry.isLoaded('fake'), isTrue);

      // Intents nobody owns still surface the StateError.
      await expectLater(
        bus.dispatch<OtherIntent, TestResult>(OtherIntent()),
        throwsStateError,
      );

      await registry.dispose();
      expect(bus.lazyHandlerResolver, isNull);
    });

    test(
      'installLazyHandlerResolver: false leaves the bus untouched',
      () async {
        final plainBus = MicroContractBus();
        final plain = MicroFederationRegistry(
          bus: plainBus,
          installLazyHandlerResolver: false,
        );
        expect(plainBus.lazyHandlerResolver, isNull);
        await plain.dispose();
        plainBus.dispose();
      },
    );

    group('contract requirements', () {
      late MicroFederationRegistry versioned;

      FacetdBundleRegistration requiring({
        Map<String, String> requires = const {},
        Map<String, String> Function()? loadedRequires,
      }) => FacetdBundleRegistration(
        id: 'fake',
        loadLibrary: () async {
          loadCalls++;
          await Future<void>.value();
        },
        builder: (scope) => built = _FakeFederation(scope),
        requires: requires,
        loadedRequires: loadedRequires,
      );

      setUp(() {
        versioned = MicroFederationRegistry(
          bus: MicroContractBus(),
          providedContracts: const {'checkout': '1.2.0'},
          installLazyHandlerResolver: false,
        );
      });

      tearDown(() async {
        final versionedBus = versioned.bus;
        await versioned.dispose();
        versionedBus.dispose();
      });

      test('satisfied requirements load normally', () async {
        versioned.registerBundle(
          requiring(
            requires: const {'checkout': '^1.0.0'},
            loadedRequires: () => const {'checkout': '>=1.2.0 <2.0.0'},
          ),
        );

        await versioned.ensureLoaded('fake');
        expect(versioned.isLoaded('fake'), isTrue);
      });

      test(
        'unsatisfied bundle requirements are refused before loading',
        () async {
          versioned.registerBundle(
            requiring(requires: const {'checkout': '^2.0.0'}),
          );

          await expectLater(
            versioned.ensureLoaded('fake'),
            throwsA(
              isA<FacetdIncompatibleContractException>()
                  .having((e) => e.contract, 'contract', 'checkout')
                  .having((e) => e.requiredVersion, 'requiredVersion', '^2.0.0')
                  .having((e) => e.providedVersion, 'providedVersion', '1.2.0'),
            ),
          );
          expect(loadCalls, 0);
          expect(built, isNull);
          expect(versioned.isLoaded('fake'), isFalse);
        },
      );

      test('missing contracts are refused', () async {
        versioned.registerBundle(
          requiring(requires: const {'catalog': '^1.0.0'}),
        );

        await expectLater(
          versioned.ensureLoaded('fake'),
          throwsA(
            isA<FacetdIncompatibleContractException>().having(
              (e) => e.toString(),
              'message',
              contains('but none is provided'),
            ),
          ),
        );
      });

      test(
        'generated requirements are checked after loadLibrary, before builder',
        () async {
          versioned.registerBundle(
            requiring(loadedRequires: () => const {'checkout': '^1.3.0'}),
          );

          await expectLater(
            versioned.ensureLoaded('fake'),
            throwsA(isA<FacetdIncompatibleContractException>()),
          );
          expect(loadCalls, 1);
          expect(built, isNull);
          expect(versioned.isLoaded('fake'), isFalse);
        },
      );

      testWidgets('buildPage renders the incompatibility page', (tester) async {
        final b = requiring(requires: const {'checkout': '^2.0.0'});
        versioned.registerBundle(b);

        final page = versioned.buildPage(
          const RouteSettings(name: '/fake/1'),
          owner: b,
        )!;
        await tester.pumpWidget(
          MaterialApp(
            home: Navigator(pages: [page], onDidRemovePage: (_) {}),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('This page needs an update'), findsWidgets);
        expect(
          find.textContaining('requires "checkout" ^2.0.0'),
          findsOneWidget,
        );
        expect(loadCalls, 0);
      });

      testWidgets(
        'a generated requirement failing on deferred load renders the incompatibility page',
        (tester) async {
          final b = requiring(
            loadedRequires: () => const {'checkout': '^1.3.0'},
          );
          versioned.registerBundle(b);

          final page = versioned.buildPage(
            const RouteSettings(name: '/fake/1'),
            owner: b,
          )!;
          await tester.pumpWidget(
            MaterialApp(
              home: Navigator(pages: [page], onDidRemovePage: (_) {}),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('This page needs an update'), findsWidgets);
          expect(built, isNull);
        },
      );
    });

    test('buildPage returns null when settings.name or owner is null', () {
      final b = bundle();
      registry.registerBundle(b);
      expect(registry.buildPage(const RouteSettings(name: '/fake')), isNull);
      expect(registry.buildPage(const RouteSettings(), owner: b), isNull);
    });

    testWidgets('buildPage lazily loads and mounts the deferred route', (
      tester,
    ) async {
      final b = bundle();
      registry.registerBundle(b);

      final page = registry.buildPage(
        const RouteSettings(name: '/fake/item-1'),
        owner: b,
      )!;
      await tester.pumpWidget(
        MaterialApp(
          home: Navigator(pages: [page], onDidRemovePage: (_) {}),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pump();
      await tester.pump();

      expect(find.text('Mounted /fake/item-1'), findsOneWidget);
      expect(registry.isLoaded('fake'), isTrue);
      expect(registry.registerOnBusCount('fake'), 1);
    });

    testWidgets(
      'already-loaded MFEs resolve synchronously via module.buildPage',
      (tester) async {
        final b = bundle();
        registry.registerBundle(b);
        await registry.ensureLoaded('fake');

        final page = registry.buildPage(
          const RouteSettings(name: '/fake/x'),
          owner: b,
        );
        expect(page, isA<MicroPage<Object?>>());

        await tester.pumpWidget(
          MaterialApp(
            home: Navigator(pages: [page!], onDidRemovePage: (_) {}),
          ),
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Mounted /fake/x'), findsOneWidget);
      },
    );

    testWidgets('a synchronous guard returning false blocks navigation', (
      tester,
    ) async {
      final b = bundle(guards: [CallbackRouteGuard((settings) => false)]);
      registry.registerBundle(b);

      final page = registry.buildPage(
        const RouteSettings(name: '/fake/secret'),
        owner: b,
      )!;
      await tester.pumpWidget(
        MaterialApp(
          home: Navigator(pages: [page], onDidRemovePage: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Route blocked'), findsWidgets);
      expect(find.textContaining('Mounted'), findsNothing);
      expect(loadCalls, 0, reason: 'blocked routes must not load the bundle');
    });

    testWidgets('an asynchronous guard is awaited before loading', (
      tester,
    ) async {
      var allow = false;
      final b = bundle(
        guards: [
          CallbackRouteGuard((settings) async {
            await Future<void>.delayed(const Duration(milliseconds: 5));
            return allow;
          }, rejectedBuilder: (_, settings) => Text('Denied ${settings.name}')),
        ],
      );
      registry.registerBundle(b);

      final deniedPage = registry.buildPage(
        const RouteSettings(name: '/fake/a'),
        owner: b,
      )!;
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('denied'),
          home: Navigator(pages: [deniedPage], onDidRemovePage: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Denied /fake/a'), findsOneWidget);
      expect(loadCalls, 0);

      allow = true;
      final allowedPage = registry.buildPage(
        const RouteSettings(name: '/fake/b'),
        owner: b,
      )!;
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('allowed'),
          home: Navigator(pages: [allowedPage], onDidRemovePage: (_) {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mounted /fake/b'), findsOneWidget);
      expect(loadCalls, 1);
    });

    testWidgets('popping a route disposes only the route child scope', (
      tester,
    ) async {
      final localBus = MicroContractBus();
      final app = MicroApp(
        bus: localBus,
        host: const FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_fake',
              parent: 'home',
              addressId: 'fake.entry',
            ),
          ],
        ),
        modules: const [
          FacetdGraphDescriptor(
            mfeId: 'fake',
            moduleUri: 'package:fake/fake.dart',
            nodes: [
              PageNodeSpec(
                id: 'entry',
                segments: [LiteralSegment('fake'), ParamSegment('id')],
              ),
            ],
          ),
        ],
        addressBindings: const {'fake.entry': 'fake'},
        hostBuilders: {
          'home': (context, params) => TextButton(
            onPressed: () => MicroNavigation.of(context).push<void>('/fake/1'),
            child: const Text('go'),
          ),
        },
        loaders: {'fake': () async => loadCalls++},
        moduleBuilders: {'fake': (scope) => built = _FakeFederation(scope)},
      );
      await app.registry.ensureLoaded('fake');
      final moduleScope = built!.scope;
      var moduleScopeDisposed = false;
      moduleScope.onDispose(() => moduleScopeDisposed = true);
      final config = MicroRouterConfig(registry: app.registry);
      addTearDown(() async {
        config.dispose();
        await app.registry.dispose();
        localBus.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: config));
      await tester.pumpAndSettle();

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text('Mounted /fake/1'), findsOneWidget);

      expect(config.delegate.pop(), isTrue);
      await tester.pumpAndSettle();

      expect(find.text('go'), findsOneWidget);
      expect(moduleScopeDisposed, isFalse);
      expect(localBus.hasHandler<TestIntent>(), isTrue);

      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text('Mounted /fake/1'), findsOneWidget);
    });

    test('dispose tears down module scopes and rejects further use', () async {
      registry.registerBundle(bundle());
      await registry.ensureLoaded('fake');
      var disposed = false;
      built!.scope.onDispose(() => disposed = true);

      await registry.dispose();
      expect(disposed, isTrue);
      expect(() => registry.registerBundle(bundle()), throwsStateError);
      expect(() => registry.ensureLoaded('fake'), throwsStateError);
    });
  });

  group('facetd_core re-export', () {
    test('exposes core annotations and graph specs via facetd_flutter', () {
      const mfe = MicroFrontend('notes');
      const host = MicroHost(
        host: [PageNodeSpec(id: 'home', segments: [])],
      );
      const descriptor = FacetdGraphDescriptor(
        mfeId: 'notes',
        moduleUri: 'package:notes_mfe/notes_module.dart',
        nodes: [
          PageNodeSpec(id: 'list', segments: [LiteralSegment('notes')]),
        ],
      );

      expect(mfe.id, 'notes');
      expect(host.host, hasLength(1));
      expect(descriptor.nodes.single.id, 'list');
    });
  });
}
