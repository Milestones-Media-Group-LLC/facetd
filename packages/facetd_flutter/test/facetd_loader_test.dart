import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_flutter/facetd_flutter.dart' hide FakeFacetdClock;
import 'package:facetd_runtime/facetd_runtime.dart' show FakeFacetdClock;

final class _Ping implements MicroIntent {
  const _Ping();
}

final class _Pong implements MicroResult {
  const _Pong();
}

class _StubModule extends MicroAppModule {
  @override
  void registerOnBus(MicroContractBus bus) {}
}

class _Mod extends MicroAppModule {
  _Mod(this.scope, {this.onRegister});

  final MicroScope scope;
  final void Function(MicroContractBus bus)? onRegister;

  @override
  void registerOnBus(MicroContractBus bus) {
    onRegister?.call(bus);
  }

  @override
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) {
    return MaterialPage<Object?>(
      key: key,
      name: settings.name,
      restorationId: restorationId,
      child: Text('ready ${settings.name}'),
    );
  }
}

FacetdBundleRegistration _bundle(
  String id,
  Future<void> Function() loadLibrary, {
  List<MicroRouteGuard> guards = const [],
  Map<String, String> requires = const {},
  Set<Type> intents = const {},
  void Function(MicroContractBus bus)? onRegister,
}) {
  return FacetdBundleRegistration(
    id: id,
    loadLibrary: loadLibrary,
    builder: (scope) => _Mod(scope, onRegister: onRegister),
    guards: guards,
    intents: intents,
    requires: requires,
  );
}

String _label(FacetdLoadState state) => switch (state) {
  FacetdIdle() => 'idle',
  FacetdLoading(:final attempt) => 'loading:$attempt',
  FacetdLoaded() => 'loaded',
  FacetdLoadFailed() => 'failed',
};

void main() {
  const backoff = <Duration>[Duration(seconds: 1), Duration(seconds: 2)];

  group('FacetdLoader', () {
    late MicroContractBus bus;
    late MicroFederationRegistry registry;
    late FakeFacetdClock clock;

    setUp(() {
      bus = MicroContractBus();
      registry = MicroFederationRegistry(bus: bus);
      clock = FakeFacetdClock(DateTime.utc(2026));
    });

    tearDown(() async {
      await registry.dispose();
      bus.dispose();
    });

    FacetdLoader loader({int maxAttempts = 4}) {
      final created = FacetdLoader(
        ensureLoaded: registry.ensureLoaded,
        clock: clock,
        backoff: backoff,
        maxAttempts: maxAttempts,
      );
      registry.loader = created;
      return created;
    }

    test('switches every load state', () {
      final module = _Mod(DefaultMicroScope(bus: bus));
      expect(_label(const FacetdIdle()), 'idle');
      expect(_label(const FacetdLoading(2)), 'loading:2');
      expect(_label(FacetdLoaded(module)), 'loaded');
      expect(
        _label(FacetdLoadFailed(StateError('x'), DateTime.utc(2026))),
        'failed',
      );
    });

    test('chunk failure retries on FakeAsync.elapse', () {
      fakeAsync((async) {
        var calls = 0;
        registry.registerBundle(
          _bundle('shop', () async {
            calls++;
            if (calls < 3) throw StateError('chunk $calls');
          }),
        );
        final active = loader();
        final seen = <String>[];
        final reports = <FacetdLoadSignal>[];
        active.stateOf('shop').addListener(() {
          seen.add(_label(active.stateOf('shop').value));
        });
        active.reports.listen((report) => reports.add(report.signal));

        active.load('shop');
        expect(active.stateOf('shop').value, isA<FacetdLoading>());
        async.flushMicrotasks();
        expect(calls, 1);
        final failed = active.stateOf('shop').value as FacetdLoadFailed;
        expect(failed.error, isA<StateError>());
        expect(failed.nextRetryAt, DateTime.utc(2026, 1, 1, 0, 0, 1));
        expect(active.autoRetryPending('shop'), isTrue);
        expect(registry.isLoaded('shop'), isFalse);

        async.elapse(const Duration(milliseconds: 999));
        expect(calls, 1);

        async.elapse(const Duration(milliseconds: 1));
        expect(calls, 2);
        expect(active.stateOf('shop').value, isA<FacetdLoadFailed>());
        expect(
          (active.stateOf('shop').value as FacetdLoadFailed).nextRetryAt,
          DateTime.utc(2026, 1, 1, 0, 0, 3),
        );

        async.elapse(const Duration(seconds: 2));
        expect(calls, 3);
        expect(active.stateOf('shop').value, isA<FacetdLoaded>());
        expect(registry.isLoaded('shop'), isTrue);
        expect(registry.registerOnBusCount('shop'), 1);
        expect(seen, <String>[
          'loading:1',
          'failed',
          'loading:2',
          'failed',
          'loading:3',
          'loaded',
        ]);
        expect(reports, <FacetdLoadSignal>[
          FacetdLoadSignal.started,
          FacetdLoadSignal.failed,
          FacetdLoadSignal.started,
          FacetdLoadSignal.failed,
          FacetdLoadSignal.started,
          FacetdLoadSignal.succeeded,
        ]);
      });
    });

    test('exhaustion stops the timer and a later load() can succeed', () {
      fakeAsync((async) {
        var calls = 0;
        registry.registerBundle(
          _bundle('shop', () async {
            calls++;
            if (calls < 3) throw StateError('chunk');
          }),
        );
        final active = loader(maxAttempts: 2);
        Object? error;
        active.load('shop').catchError((Object e) {
          error = e;
        });
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 1));
        expect(calls, 2);
        expect(active.autoRetryPending('shop'), isFalse);
        expect(error, isA<StateError>());
        expect(active.stateOf('shop').value, isA<FacetdLoadFailed>());

        async.elapse(const Duration(seconds: 5));
        expect(calls, 2);

        active.load('shop');
        async.flushMicrotasks();
        expect(calls, 3);
        expect(active.stateOf('shop').value, isA<FacetdLoaded>());
      });
    });

    test('contract mismatches are not retried and never call loadLibrary', () {
      fakeAsync((async) {
        var calls = 0;
        registry.registerBundle(
          _bundle('shop', () async {
            calls++;
          }, requires: const <String, String>{'checkout': '^1.0.0'}),
        );
        final active = loader();
        final reports = <FacetdLoadReport>[];
        active.reports.listen(reports.add);
        Object? error;
        active.load('shop').catchError((Object e) {
          error = e;
        });
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 5));
        expect(calls, 0);
        expect(error, isA<FacetdIncompatibleContractException>());
        expect(registry.isLoaded('shop'), isFalse);
        expect(
          reports.map((report) => report.signal).toList(),
          <FacetdLoadSignal>[
            FacetdLoadSignal.started,
            FacetdLoadSignal.exhausted,
          ],
        );
        expect(active.autoRetryPending('shop'), isFalse);
      });
    });

    test('concurrent load() calls share one attempt', () {
      fakeAsync((async) {
        var calls = 0;
        final gate = Completer<void>();
        registry.registerBundle(
          _bundle('shop', () {
            calls++;
            return gate.future;
          }),
        );
        final active = loader();
        final first = active.load('shop');
        final second = active.load('shop');
        async.flushMicrotasks();
        expect(calls, 1);
        expect(identical(first, second), isTrue);
        gate.complete();
        async.flushMicrotasks();
        expect(active.stateOf('shop').value, isA<FacetdLoaded>());
        active.load('shop');
        async.flushMicrotasks();
        expect(calls, 1);
      });
    });

    test('on-demand preempts a queued prefetch', () {
      fakeAsync((async) {
        final a = Completer<void>();
        final b = Completer<void>();
        var aCalls = 0;
        var bCalls = 0;
        registry.registerBundle(
          _bundle('a', () {
            aCalls++;
            return a.future;
          }),
        );
        registry.registerBundle(
          _bundle('b', () {
            bCalls++;
            return b.future;
          }),
        );
        final active = loader();
        active.load('a', policy: FacetdLoadPolicy.prefetchWhenIdle).ignore();
        async.elapse(Duration.zero);
        expect(aCalls, 1);

        active.load('b', policy: FacetdLoadPolicy.prefetchWhenIdle).ignore();
        async.elapse(Duration.zero);
        expect(bCalls, 0);

        active.load('b').ignore();
        async.flushMicrotasks();
        expect(bCalls, 1);
        expect(a.isCompleted, isFalse);

        a.complete();
        b.complete();
        async.flushMicrotasks();
        expect(registry.isLoaded('a'), isTrue);
        expect(registry.isLoaded('b'), isTrue);
      });
    });

    test('prefetch waits until an on-demand load finishes', () {
      fakeAsync((async) {
        final gate = Completer<void>();
        var aCalls = 0;
        var bCalls = 0;
        registry.registerBundle(
          _bundle('a', () {
            aCalls++;
            return gate.future;
          }),
        );
        registry.registerBundle(
          _bundle('b', () async {
            bCalls++;
          }),
        );
        final active = loader();
        active.load('a').ignore();
        async.flushMicrotasks();
        expect(aCalls, 1);

        active.load('b', policy: FacetdLoadPolicy.prefetchWhenIdle).ignore();
        async.elapse(Duration.zero);
        expect(bCalls, 0);

        gate.complete();
        async.flushMicrotasks();
        async.elapse(Duration.zero);
        expect(bCalls, 1);
      });
    });

    test('eager starts immediately while a prefetch is in flight', () {
      fakeAsync((async) {
        final gate = Completer<void>();
        var aCalls = 0;
        var cCalls = 0;
        registry.registerBundle(
          _bundle('a', () {
            aCalls++;
            return gate.future;
          }),
        );
        registry.registerBundle(
          _bundle('c', () async {
            cCalls++;
          }),
        );
        final active = loader();
        active.load('a', policy: FacetdLoadPolicy.prefetchWhenIdle).ignore();
        async.elapse(Duration.zero);
        expect(aCalls, 1);

        active.load('c', policy: FacetdLoadPolicy.eager).ignore();
        async.flushMicrotasks();
        expect(cCalls, 1);
        expect(gate.isCompleted, isFalse);
        gate.complete();
        async.flushMicrotasks();
      });
    });

    test('dispatch retries through the loader', () {
      fakeAsync((async) {
        var calls = 0;
        registry.registerBundle(
          _bundle(
            'shop',
            () async {
              calls++;
              if (calls < 2) throw StateError('chunk');
            },
            intents: const {_Ping},
            onRegister: (bus) {
              bus.registerIntentHandler<_Ping, _Pong>(
                (intent) async => const MicroCompleted<_Pong>(_Pong()),
              );
            },
          ),
        );
        final active = loader();
        registry.loader = active;
        MicroResolution<_Pong>? resolution;
        registry.dispatch<_Ping, _Pong>(const _Ping()).then((value) {
          resolution = value;
        });
        async.flushMicrotasks();
        expect(calls, 1);
        expect(resolution, isNull);
        async.elapse(const Duration(seconds: 1));
        expect(calls, 2);
        expect(resolution, isA<MicroCompleted<_Pong>>());
      });
    });
  });

  group('FacetdLoader UI', () {
    late MicroContractBus bus;
    late MicroFederationRegistry registry;

    setUp(() {
      bus = MicroContractBus();
    });

    tearDown(() async {
      await registry.dispose();
      bus.dispose();
    });

    testWidgets('shows the retry UI until FakeAsync elapse recovers', (
      tester,
    ) async {
      var calls = 0;
      final app = _app(bus, FacetdLoadPolicy.onDemand, () async {
        calls++;
        if (calls < 2) throw StateError('chunk down');
      });
      registry = app.registry;
      registry.loader?.dispose();
      registry.loader = FacetdLoader(
        ensureLoaded: registry.ensureLoaded,
        backoff: const <Duration>[Duration(milliseconds: 300)],
        maxAttempts: 3,
      );
      final config = MicroRouterConfig(
        registry: registry,
        initialRoute: '/shop',
      );
      addTearDown(config.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: config));
      await tester.pump();

      expect(find.text("Couldn't load shop"), findsOneWidget);
      expect(find.text('Retrying…'), findsOneWidget);
      expect(find.textContaining('chunk down'), findsOneWidget);
      expect(calls, 1);
      expect(registry.isLoaded('shop'), isFalse);

      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();

      expect(find.text('ready /shop'), findsOneWidget);
      expect(calls, 2);
      expect(registry.isLoaded('shop'), isTrue);
    });

    testWidgets('an exhausted failure offers Retry', (tester) async {
      var calls = 0;
      final app = _app(bus, FacetdLoadPolicy.onDemand, () async {
        calls++;
        if (calls < 2) throw StateError('chunk down');
      });
      registry = app.registry;
      registry.loader?.dispose();
      registry.loader = FacetdLoader(
        ensureLoaded: registry.ensureLoaded,
        maxAttempts: 1,
      );
      final config = MicroRouterConfig(
        registry: registry,
        initialRoute: '/shop',
      );
      addTearDown(config.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: config));
      await tester.pump();

      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Retrying…'), findsNothing);
      expect(registry.isLoaded('shop'), isFalse);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();

      expect(find.text('ready /shop'), findsOneWidget);
      expect(calls, 2);
    });

    testWidgets('a synchronous guard rejection does not load', (tester) async {
      var calls = 0;
      final app = _app(bus, FacetdLoadPolicy.onDemand, () async {
        calls++;
      }, guards: <MicroRouteGuard>[CallbackRouteGuard((_) => false)]);
      registry = app.registry;
      final config = MicroRouterConfig(
        registry: registry,
        initialRoute: '/shop',
      );
      addTearDown(config.dispose);

      await tester.pumpWidget(MaterialApp.router(routerConfig: config));
      await tester.pump();

      expect(find.text('Route blocked'), findsWidgets);
      expect(calls, 0);
      expect(registry.isLoaded('shop'), isFalse);
      expect(registry.loader!.stateOf('shop').value, isA<FacetdIdle>());
    });
  });

  group('MicroApp policies', () {
    test('onDemand does not preload', () async {
      final bus = MicroContractBus();
      var calls = 0;
      final app = _app(bus, FacetdLoadPolicy.onDemand, () async {
        calls++;
      });
      await Future<void>.delayed(Duration.zero);
      expect(calls, 0);
      expect(app.mfeLoader.stateOf('shop').value, isA<FacetdIdle>());
      await app.registry.dispose();
      bus.dispose();
    });

    test('eager loads without navigation', () async {
      final bus = MicroContractBus();
      var calls = 0;
      final app = _app(bus, FacetdLoadPolicy.eager, () async {
        calls++;
      });
      expect(calls, 1);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      expect(app.registry.isLoaded('shop'), isTrue);
      expect(app.mfeLoader.stateOf('shop').value, isA<FacetdLoaded>());
      await app.registry.dispose();
      bus.dispose();
    });

    test('prefetchWhenIdle starts on the next turn', () async {
      final bus = MicroContractBus();
      var calls = 0;
      final app = _app(bus, FacetdLoadPolicy.prefetchWhenIdle, () async {
        calls++;
      });
      expect(calls, 0);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      expect(app.registry.isLoaded('shop'), isTrue);
      await app.registry.dispose();
      bus.dispose();
    });
  });

  group('prefetchNear', () {
    test('schedules the next k MFEs without blocking', () async {
      final loaded = <String>[];
      final clock = FakeFacetdClock(DateTime(2026));
      final loader = FacetdLoader(
        ensureLoaded: (id) async {
          loaded.add(id);
          return _StubModule();
        },
        clock: clock,
      );

      await loader.prefetchNear(['a', 'b', 'c'], k: 2);
      await clock.delay(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(loaded, containsAll(['a', 'b']));
      expect(loaded, isNot(contains('c')));
      loader.dispose();
    });
  });
}

MicroApp _app(
  MicroContractBus bus,
  FacetdLoadPolicy policy,
  Future<void> Function() loadLibrary, {
  List<MicroRouteGuard> guards = const [],
}) {
  return MicroApp(
    bus: bus,
    host: const FacetdGraphDescriptor(
      mfeId: 'host',
      moduleUri: 'package:host/app.dart',
      nodes: [
        PageNodeSpec(id: 'home', segments: []),
        MountNodeSpec(
          id: 'mount_shop',
          parent: 'home',
          addressId: 'shop.entry',
        ),
      ],
    ),
    modules: [
      FacetdGraphDescriptor(
        mfeId: 'shop',
        moduleUri: 'package:shop/shop.dart',
        defaultPolicy: policy,
        nodes: const [
          PageNodeSpec(id: 'browse', segments: [LiteralSegment('shop')]),
        ],
      ),
    ],
    addressBindings: const {'shop.entry': 'shop'},
    hostBuilders: {'home': (context, params) => const Text('home')},
    guards: {'shop': guards},
    loaders: {'shop': loadLibrary},
    moduleBuilders: {'shop': (scope) => _Mod(scope)},
  );
}
