import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

sealed class _ReloadIntent implements MicroIntent {
  const _ReloadIntent();
}

final class _PingIntent extends _ReloadIntent {
  const _PingIntent();
}

sealed class _ReloadResult implements MicroResult {
  const _ReloadResult();
}

final class _PongResult extends _ReloadResult {
  final String version;
  const _PongResult(this.version);
}

class _ReloadableModule extends MicroAppModule {
  final MicroScope scope;
  final String Function() labelProvider;
  final String Function() handlerVersionProvider;
  final List<MicroScope> createdRouteScopes;
  final bool Function() shouldThrow;

  _ReloadableModule(
    this.scope, {
    required this.labelProvider,
    required this.handlerVersionProvider,
    required this.createdRouteScopes,
    required this.shouldThrow,
  });

  @override
  void registerOnBus(MicroContractBus bus) {
    final version = handlerVersionProvider();
    bus.registerIntentHandler<_PingIntent, _ReloadResult>(
      (_) async => MicroCompleted<_ReloadResult>(_PongResult(version)),
    );
  }

  @override
  Map<String, MicroRouteBuilder> get builders => {
    'home': (context, params) {
      final routeScope = scope.createChildScope();
      createdRouteScopes.add(routeScope);
      final label = labelProvider();
      return MicroBoundary(
        scope: routeScope,
        mfeId: 'reload_mfe',
        routeName: '/reload',
        child: Builder(
          builder: (context) {
            if (shouldThrow()) {
              throw StateError('Simulated post-reload fault');
            }
            return Scaffold(body: Center(child: Text(label)));
          },
        ),
      );
    },
  };
}

void main() {
  group('MicroContractBus trackRegistrations & replace', () {
    test('trackRegistrations captures and cancels subscriptions cleanly', () async {
      final bus = MicroContractBus();
      addTearDown(bus.dispose);

      final subs = bus.trackRegistrations(() {
        bus.registerIntentHandler<_PingIntent, _ReloadResult>(
          (_) async => const MicroCompleted(_PongResult('v1')),
        );
      });
      expect(subs, hasLength(1));
      expect(bus.hasHandler<_PingIntent>(), isTrue);

      for (final sub in subs) {
        sub.cancel();
      }
      expect(bus.hasHandler<_PingIntent>(), isFalse);

      // Re-registering after cancel must not throw StateError.
      bus.registerIntentHandler<_PingIntent, _ReloadResult>(
        (_) async => const MicroCompleted(_PongResult('v2')),
      );
      final result = await bus.dispatch<_PingIntent, _ReloadResult>(
        const _PingIntent(),
      );
      expect(result, isA<MicroCompleted<_ReloadResult>>());
      expect(
        ((result as MicroCompleted<_ReloadResult>).result as _PongResult)
            .version,
        'v2',
      );
    });

    test(
      'registerIntentHandler throws StateError by default and replaces when replace: true',
      () async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        bus.registerIntentHandler<_PingIntent, _ReloadResult>(
          (_) async => const MicroCompleted(_PongResult('v1')),
        );

        expect(
          () => bus.registerIntentHandler<_PingIntent, _ReloadResult>(
            (_) async => const MicroCompleted(_PongResult('v2')),
          ),
          throwsStateError,
        );

        bus.registerIntentHandler<_PingIntent, _ReloadResult>(
          (_) async => const MicroCompleted(_PongResult('v2')),
          replace: true,
        );

        final result = await bus.dispatch<_PingIntent, _ReloadResult>(
          const _PingIntent(),
        );
        expect(
          ((result as MicroCompleted<_ReloadResult>).result as _PongResult)
              .version,
          'v2',
        );
      },
    );
  });

  group('Hot Reload reassemble() & BusSubscription re-binding', () {
    test(
      'MicroFederationRegistry.reassemble() re-binds module bus subscriptions without StateError',
      () async {
        final bus = MicroContractBus();
        final registry = MicroFederationRegistry(bus: bus);
        addTearDown(() async {
          await registry.dispose();
          bus.dispose();
        });

        var version = 'v1';
        registry.registerBundle(
          FacetdBundleRegistration(
            id: 'reload_mfe',
            loadLibrary: () async {},
            builder: (scope) => _ReloadableModule(
              scope,
              labelProvider: () => version,
              handlerVersionProvider: () => version,
              createdRouteScopes: <MicroScope>[],
              shouldThrow: () => false,
            ),
            intents: const {_PingIntent},
          ),
        );

        await registry.ensureLoaded('reload_mfe');
        final first = await bus.dispatch<_PingIntent, _ReloadResult>(
          const _PingIntent(),
        );
        expect(
          ((first as MicroCompleted<_ReloadResult>).result as _PongResult)
              .version,
          'v1',
        );

        version = 'v2';
        registry.reassemble();

        final second = await bus.dispatch<_PingIntent, _ReloadResult>(
          const _PingIntent(),
        );
        expect(
          ((second as MicroCompleted<_ReloadResult>).result as _PongResult)
              .version,
          'v2',
        );
      },
    );

    testWidgets(
      'reassembleApplication() invalidates cached route builder, preserves INV-05 MicroBoundary, and re-binds bus',
      (tester) async {
        final bus = MicroContractBus();
        var uiLabel = 'Route v1';
        var handlerVersion = 'handler-v1';
        var shouldThrow = false;
        final createdRouteScopes = <MicroScope>[];

        const hostDescriptor = FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/host.dart',
          nodes: [
            MountNodeSpec(
              id: 'mount_reload',
              addressId: 'reload.home',
            ),
          ],
        );
        const mfeDescriptor = FacetdGraphDescriptor(
          mfeId: 'reload_mfe',
          moduleUri: 'package:reload_mfe/reload_module.dart',
          intents: {_PingIntent},
          nodes: [
            PageNodeSpec(id: 'home', segments: [LiteralSegment('reload')]),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDescriptor,
          modules: const [mfeDescriptor],
          addressBindings: const {'reload.home': 'reload_mfe'},
          hostBuilders: const {},
          loaders: {'reload_mfe': () async {}},
          moduleBuilders: {
            'reload_mfe': (scope) => _ReloadableModule(
              scope,
              labelProvider: () => uiLabel,
              handlerVersionProvider: () => handlerVersion,
              createdRouteScopes: createdRouteScopes,
              shouldThrow: () => shouldThrow,
            ),
          },
          initialLocation: '/reload',
        );

        // Pre-load so buildPage mounts _CachedRouteBuilderWidget directly.
        await app.registry.ensureLoaded('reload_mfe');

        final routerConfig = MicroRouterConfig(
          registry: app.registry,
          initialLocation: '/reload',
        );

        addTearDown(() async {
          routerConfig.dispose();
          await app.registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: routerConfig));
        await tester.pump();

        expect(find.text('Route v1'), findsOneWidget);
        expect(createdRouteScopes, hasLength(1));
        expect(createdRouteScopes.first.isDisposed, isFalse);

        final firstRes = await bus.dispatch<_PingIntent, _ReloadResult>(
          const _PingIntent(),
        );
        expect(
          ((firstRes as MicroCompleted<_ReloadResult>).result as _PongResult)
              .version,
          'handler-v1',
        );

        // Simulate a Flutter Hot Reload: mutate route output & bus handler.
        uiLabel = 'Route v2';
        handlerVersion = 'handler-v2';

        final reload1 = tester.binding.reassembleApplication();
        await tester.pump();
        await reload1;

        expect(find.text('Route v2'), findsOneWidget);
        expect(find.text('Route v1'), findsNothing);
        // Replaced route child scope is disposed; new scope is active (INV-05).
        expect(createdRouteScopes.length, greaterThanOrEqualTo(2));
        expect(createdRouteScopes.first.isDisposed, isTrue);
        expect(createdRouteScopes.last.isDisposed, isFalse);

        // Bus handler was re-bound cleanly without StateError.
        final secondRes = await bus.dispatch<_PingIntent, _ReloadResult>(
          const _PingIntent(),
        );
        expect(
          ((secondRes as MicroCompleted<_ReloadResult>).result as _PongResult)
              .version,
          'handler-v2',
        );

        // INV-05: MicroBoundary still traps build faults after reassemble().
        shouldThrow = true;
        final reload2 = tester.binding.reassembleApplication();
        await tester.pump();
        await reload2;

        expect(find.text('This section stopped working'), findsOneWidget);
      },
    );

    testWidgets(
      'deferred route updates UI and re-binds bus cleanly on reassembleApplication()',
      (tester) async {
        final bus = MicroContractBus();
        var uiLabel = 'Deferred v1';
        var handlerVersion = 'def-v1';
        final createdRouteScopes = <MicroScope>[];

        const hostDescriptor = FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/host.dart',
          nodes: [
            MountNodeSpec(
              id: 'mount_reload',
              addressId: 'reload.home',
            ),
          ],
        );
        const mfeDescriptor = FacetdGraphDescriptor(
          mfeId: 'reload_mfe',
          moduleUri: 'package:reload_mfe/reload_module.dart',
          intents: {_PingIntent},
          nodes: [
            PageNodeSpec(id: 'home', segments: [LiteralSegment('reload')]),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDescriptor,
          modules: const [mfeDescriptor],
          addressBindings: const {'reload.home': 'reload_mfe'},
          hostBuilders: const {},
          loaders: {'reload_mfe': () => Future<void>.microtask(() {})},
          moduleBuilders: {
            'reload_mfe': (scope) => _ReloadableModule(
              scope,
              labelProvider: () => uiLabel,
              handlerVersionProvider: () => handlerVersion,
              createdRouteScopes: createdRouteScopes,
              shouldThrow: () => false,
            ),
          },
          initialLocation: '/reload',
        );

        final routerConfig = MicroRouterConfig(
          registry: app.registry,
          initialLocation: '/reload',
        );

        addTearDown(() async {
          routerConfig.dispose();
          await app.registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: routerConfig));
        await tester.pump();
        await tester.pump();

        expect(find.text('Deferred v1'), findsOneWidget);

        uiLabel = 'Deferred v2';
        handlerVersion = 'def-v2';

        final reload = tester.binding.reassembleApplication();
        await tester.pump();
        await reload;
        await tester.pump();

        expect(find.text('Deferred v2'), findsOneWidget);
        final res = await bus.dispatch<_PingIntent, _ReloadResult>(
          const _PingIntent(),
        );
        expect(
          ((res as MicroCompleted<_ReloadResult>).result as _PongResult)
              .version,
          'def-v2',
        );
      },
    );
  });
}
