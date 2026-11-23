import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';

class _BuilderOnlyModule extends MicroAppModule {
  _BuilderOnlyModule(
    this.scope, {
    required this.routeBuilders,
  });

  final MicroScope scope;
  final Map<String, MicroRouteBuilder> routeBuilders;

  @override
  void registerOnBus(MicroContractBus bus) {}

  @override
  Map<String, MicroRouteBuilder> get builders => routeBuilders;
}

class _TaggedService {
  final String origin;
  bool disposed = false;
  _TaggedService(this.origin);
}

class _ModuleOnlyService {
  final String name;
  _ModuleOnlyService(this.name);
}

class _RootOnlyService {
  final String name;
  _RootOnlyService(this.name);
}

class _ShellOnlyService {
  final String name;
  bool disposed = false;
  _ShellOnlyService(this.name);
}

class _RecordingFaultReporter implements MicroFaultReporter {
  final List<MicroFaultReport> reports = [];

  @override
  void report(MicroFaultReport report) => reports.add(report);
}

void main() {
  group('MicroScope & CompositeMicroScope primitives', () {
    test('maybeGetLocal isolates local bindings and isDisposed tracks teardown', () async {
      final bus = MicroContractBus();
      addTearDown(bus.dispose);

      final root = DefaultMicroScope(bus: bus);
      root.registerSingleton<_RootOnlyService>(_RootOnlyService('root'));

      var lazyCreated = 0;
      var lazyDisposed = false;
      final child = root.createChildScope();
      child.registerLazySingleton<_TaggedService>(
        () {
          lazyCreated++;
          return _TaggedService('child');
        },
        dispose: (s) {
          s.disposed = true;
          lazyDisposed = true;
        },
      );

      expect(child.isDisposed, isFalse);
      expect(child.maybeGetLocal<_RootOnlyService>(), isNull);
      expect(child.maybeGet<_RootOnlyService>()?.name, 'root');
      expect(lazyCreated, 0);

      final first = child.maybeGetLocal<_TaggedService>();
      final second = child.maybeGetLocal<_TaggedService>();
      expect(lazyCreated, 1);
      expect(identical(first, second), isTrue);

      await child.dispose();
      expect(child.isDisposed, isTrue);
      expect(lazyDisposed, isTrue);
      expect(first!.disposed, isTrue);
      expect(child.maybeGetLocal<_TaggedService>(), isNull);

      await root.dispose();
    });

    test(
      'CompositeMicroScope resolves route > innerMount > outerMount > shell > module > root',
      () async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        final root = DefaultMicroScope(bus: bus);
        root.registerSingleton<_TaggedService>(_TaggedService('root'));
        root.registerSingleton<_ModuleOnlyService>(
          _ModuleOnlyService('root-default'),
        );
        root.registerSingleton<_RootOnlyService>(_RootOnlyService('app-root'));

        final shell = root.createChildScope()
          ..registerSingleton<_TaggedService>(_TaggedService('shell'))
          ..registerSingleton<_ShellOnlyService>(_ShellOnlyService('shell'));
        final outerMount = shell.createChildScope()
          ..registerSingleton<_TaggedService>(_TaggedService('outerMount'));
        final innerMount = outerMount.createChildScope()
          ..registerSingleton<_TaggedService>(_TaggedService('innerMount'));

        final module = root.createChildScope()
          ..registerSingleton<_TaggedService>(_TaggedService('module'))
          ..registerSingleton<_ModuleOnlyService>(
            _ModuleOnlyService('module-internal'),
          );
        final route = module.createChildScope()
          ..registerSingleton<_TaggedService>(_TaggedService('route'));

        final composite = CompositeMicroScope(
          local: route,
          overrides: [innerMount, outerMount, shell],
        );

        // Route wins over innerMount/outerMount/shell/module/root.
        expect(composite.get<_TaggedService>().origin, 'route');

        // Without route binding, innerMount > outerMount > shell.
        final route2 = module.createChildScope();
        final composite2 = CompositeMicroScope(
          local: route2,
          overrides: [innerMount, outerMount, shell],
        );
        expect(composite2.get<_TaggedService>().origin, 'innerMount');

        // Without innerMount binding, outerMount wins.
        final composite3 = CompositeMicroScope(
          local: route2,
          overrides: [root.createChildScope(), outerMount, shell],
        );
        expect(composite3.get<_TaggedService>().origin, 'outerMount');

        // Without mount bindings, shell wins; module wins over root for module-scoped T!
        expect(composite3.get<_ShellOnlyService>().name, 'shell');
        expect(composite3.get<_ModuleOnlyService>().name, 'module-internal');
        expect(composite3.get<_RootOnlyService>().name, 'app-root');

        // When mount binds a type that module also binds, mount wins.
        outerMount.registerSingleton<_ModuleOnlyService>(
          _ModuleOnlyService('mount-override'),
        );
        expect(composite3.get<_ModuleOnlyService>().name, 'mount-override');

        // Disposing composite disposes only `local`, leaving overrides & module intact.
        var routeDisposed = false;
        var shellDisposed = false;
        composite.onDispose(() => routeDisposed = true);
        shell.onDispose(() => shellDisposed = true);
        await composite.dispose();
        expect(routeDisposed, isTrue);
        expect(composite.isDisposed, isTrue);
        expect(shellDisposed, isFalse);
        expect(shell.isDisposed, isFalse);
        expect(innerMount.isDisposed, isFalse);
        expect(module.isDisposed, isFalse);

        await root.dispose();
      },
    );

    test('DagScopePool rolls back partial scopes when a configurator throws', () async {
      final bus = MicroContractBus();
      addTearDown(bus.dispose);

      final root = DefaultMicroScope(bus: bus);
      final pool = DagScopePool(rootScope: root);
      var outerDisposed = false;

      expect(
        () => pool.acquire([
          DagScopeNode(
            key: const NodeKey('', 'outer'),
            configurator: (scope) {
              scope.onDispose(() => outerDisposed = true);
            },
          ),
          DagScopeNode(
            key: const NodeKey('', 'inner'),
            configurator: (scope) => throw StateError('configurator boom'),
          ),
        ]),
        throwsStateError,
      );

      await Future<void>.delayed(Duration.zero);
      expect(pool.activeScopeCount, 0);
      expect(outerDisposed, isTrue);
      await root.dispose();
    });
  });

  group('DAG-scoped DI via MicroRouterDelegate', () {
    testWidgets(
      'shares mount singleton across sibling routes, keeps alive on single pop, and disposes LIFO when unmounted',
      (tester) async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        var factoryCalls = 0;
        final disposals = <String>[];
        const mountKey = NodeKey('', 'mount_cart');
        final seenInstances = <_TaggedService>[];

        const checkoutDesc = MfeGraphDescriptor(
          mfeId: 'checkout',
          moduleUri: 'package:checkout_mfe/checkout.dart',
          nodes: [
            PageNodeSpec(id: 'cartList', segments: [LiteralSegment('cart')]),
            PageNodeSpec(
              id: 'cartDetail',
              parent: 'cartList',
              segments: [ParamSegment('id')],
            ),
          ],
        );
        const hostDesc = MfeGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_cart',
              parent: 'home',
              addressId: 'checkout.cart',
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDesc,
          modules: const [checkoutDesc],
          addressBindings: const {'checkout.cart': 'checkout'},
          hostBuilders: {'home': (_, __) => const Text('Home')},
          loaders: {'checkout': () async {}},
          moduleBuilders: {
            'checkout': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'cartList': (context, params) {
                  return MicroBoundary(
                    scope: scope.createChildScope(),
                    child: Builder(
                      builder: (context) {
                        final dep = MicroScopeProvider.of(
                          context,
                        ).get<_TaggedService>();
                        seenInstances.add(dep);
                        return Text('List:${dep.origin}');
                      },
                    ),
                  );
                },
                'cartDetail': (context, params) {
                  return MicroBoundary(
                    scope: scope.createChildScope(),
                    child: Builder(
                      builder: (context) {
                        final dep = MicroScopeProvider.of(
                          context,
                        ).get<_TaggedService>();
                        seenInstances.add(dep);
                        return Text('Detail:${params['id']}:${dep.origin}');
                      },
                    ),
                  );
                },
              },
            ),
          },
          mountScopes: {
            mountKey: (scope) {
              scope.registerLazySingleton<_TaggedService>(
                () {
                  factoryCalls++;
                  return _TaggedService('mount-lazy');
                },
                dispose: (svc) {
                  svc.disposed = true;
                  disposals.add(svc.origin);
                },
              );
            },
          },
        );

        final config = MicroRouterConfig(
          registry: app.registry,
          initialRoute: '/cart/item-1',
        );
        addTearDown(() async {
          config.dispose();
          await app.registry.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();

        expect(find.text('Detail:item-1:mount-lazy'), findsOneWidget);
        expect(factoryCalls, 1);
        expect(config.delegate.activeDagScopeCount, 1);
        expect(disposals, isEmpty);

        // Pop detail back to /cart — mount scope must remain alive.
        config.delegate.pop();
        await tester.pumpAndSettle();
        expect(find.text('List:mount-lazy'), findsOneWidget);
        expect(factoryCalls, 1);
        expect(seenInstances.length, 2);
        expect(identical(seenInstances[0], seenInstances[1]), isTrue);
        expect(disposals, isEmpty);
        expect(config.delegate.scopeForNode(mountKey)?.isDisposed, isFalse);

        // Pop /cart back to / — mount scope disposes LIFO.
        config.delegate.pop();
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsOneWidget);
        expect(disposals, ['mount-lazy']);
        expect(seenInstances.first.disposed, isTrue);
        expect(config.delegate.activeDagScopeCount, 0);
      },
    );

    testWidgets(
      'diamond multi-mount isolates guest vs member overrides while sharing one moduleScope',
      (tester) async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        var bundleLoads = 0;
        const checkoutDesc = MfeGraphDescriptor(
          mfeId: 'checkout',
          moduleUri: 'package:checkout_mfe/checkout.dart',
          nodes: [
            PageNodeSpec(
              id: 'cart',
              segments: [LiteralSegment('checkout'), ParamSegment('cartId')],
            ),
          ],
        );
        const hostDesc = MfeGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            GroupNodeSpec(id: 'guestGroup', segments: [LiteralSegment('guest')]),
            GroupNodeSpec(id: 'memberGroup', segments: [LiteralSegment('member')]),
            MountNodeSpec(
              id: 'mount_guest',
              parent: 'guestGroup',
              addressId: 'checkout.cart',
            ),
            MountNodeSpec(
              id: 'mount_member',
              parent: 'memberGroup',
              addressId: 'checkout.cart',
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDesc,
          modules: const [checkoutDesc],
          addressBindings: const {'checkout.cart': 'checkout'},
          hostBuilders: {'home': (_, __) => const Text('Home')},
          loaders: {
            'checkout': () async {
              bundleLoads++;
            },
          },
          moduleBuilders: {
            'checkout': (scope) {
              scope.registerSingleton<_ModuleOnlyService>(
                _ModuleOnlyService('shared-checkout-mod'),
              );
              return _BuilderOnlyModule(
                scope,
                routeBuilders: {
                  'cart': (context, params) {
                    return MicroBoundary(
                      scope: scope.createChildScope(),
                      child: Builder(
                        builder: (context) {
                          final di = MicroScopeProvider.of(context);
                          final mountTag = di.get<_TaggedService>().origin;
                          final modTag = di.get<_ModuleOnlyService>().name;
                          return Text('$mountTag:$modTag:${params['cartId']}');
                        },
                      ),
                    );
                  },
                },
              );
            },
          },
          mountScopes: {
            const NodeKey('', 'mount_guest'): (scope) {
              scope.registerSingleton<_TaggedService>(_TaggedService('guest'));
            },
            const NodeKey('', 'mount_member'): (scope) {
              scope.registerSingleton<_TaggedService>(_TaggedService('member'));
            },
          },
        );

        final config = MicroRouterConfig(registry: app.registry);
        addTearDown(() async {
          config.dispose();
          await app.registry.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();

        config.delegate.push('/guest/checkout/g-1').ignore();
        await tester.pumpAndSettle();
        expect(find.text('guest:shared-checkout-mod:g-1'), findsOneWidget);

        config.delegate.push('/member/checkout/m-2').ignore();
        await tester.pumpAndSettle();
        expect(find.text('member:shared-checkout-mod:m-2'), findsOneWidget);
        expect(bundleLoads, 1);
      },
    );

    testWidgets(
      'nested DAG mount (Host -> Shell -> Mount1 -> MfeA -> Mount2 -> MfeB) inherits parent mount and disposes LIFO',
      (tester) async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        final disposalLog = <String>[];
        const shellKey = NodeKey('', 'appShell');
        const mountAKey = NodeKey('', 'mountA');
        const mountBKey = NodeKey('/app', 'mountB');

        const mfeADesc = MfeGraphDescriptor(
          mfeId: 'mfeA',
          moduleUri: 'package:a_mfe/a.dart',
          nodes: [
            PageNodeSpec(id: 'aHome', segments: [LiteralSegment('a')]),
            MountNodeSpec(
              id: 'mountB',
              parent: 'aHome',
              addressId: 'b.page',
            ),
          ],
        );
        const mfeBDesc = MfeGraphDescriptor(
          mfeId: 'mfeB',
          moduleUri: 'package:b_mfe/b.dart',
          nodes: [
            PageNodeSpec(id: 'bPage', segments: [LiteralSegment('b')]),
          ],
        );
        const hostDesc = MfeGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            ShellNodeSpec(
              id: 'appShell',
              parent: 'home',
              segments: [LiteralSegment('app')],
            ),
            MountNodeSpec(
              id: 'mountA',
              parent: 'appShell',
              addressId: 'a.home',
            ),
          ],
        );

        String? shellSeenFromMountB;
        String? mountASeenFromMountB;

        final app = MicroApp(
          bus: bus,
          host: hostDesc,
          modules: const [mfeADesc, mfeBDesc],
          addressBindings: const {'a.home': 'mfeA', 'b.page': 'mfeB'},
          hostBuilders: {'home': (_, __) => const Text('Home')},
          loaders: {'mfeA': () async {}, 'mfeB': () async {}},
          moduleBuilders: {
            'mfeA': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'aHome': (context, params) => MicroBoundary(
                  scope: scope.createChildScope(),
                  child: const Text('Page A'),
                ),
              },
            ),
            'mfeB': (scope) {
              scope.registerSingleton<_ModuleOnlyService>(
                _ModuleOnlyService('modB'),
              );
              return _BuilderOnlyModule(
                scope,
                routeBuilders: {
                  'bPage': (context, params) => MicroBoundary(
                    scope: scope.createChildScope(),
                    child: Builder(
                      builder: (context) {
                        final di = MicroScopeProvider.of(context);
                        return Text(
                          '${di.get<_ShellOnlyService>().name}|'
                          '${di.get<_TaggedService>().origin}|'
                          '${di.get<_RootOnlyService>().name}|'
                          '${di.get<_ModuleOnlyService>().name}',
                        );
                      },
                    ),
                  ),
                },
              );
            },
          },
          shellScopes: {
            shellKey: (scope) {
              scope.registerSingleton<_ShellOnlyService>(
                _ShellOnlyService('shell-svc'),
                dispose: (_) => disposalLog.add('shell'),
              );
            },
          },
          mountScopes: {
            mountAKey: (scope) {
              scope.registerSingleton<_TaggedService>(
                _TaggedService('mountA-svc'),
                dispose: (_) => disposalLog.add('mountA'),
              );
            },
            mountBKey: (scope) {
              // Child mount configurator sees both MountA and Shell bindings.
              shellSeenFromMountB = scope.get<_ShellOnlyService>().name;
              mountASeenFromMountB = scope.get<_TaggedService>().origin;
              scope.registerSingleton<_RootOnlyService>(
                _RootOnlyService('mountB-svc'),
                dispose: (_) => disposalLog.add('mountB'),
              );
            },
          },
        );

        final config = MicroRouterConfig(
          registry: app.registry,
          initialRoute: '/app/a/b',
        );
        addTearDown(() async {
          config.dispose();
          await app.registry.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();

        expect(shellSeenFromMountB, 'shell-svc');
        expect(mountASeenFromMountB, 'mountA-svc');
        expect(
          find.text('shell-svc|mountA-svc|mountB-svc|modB'),
          findsOneWidget,
        );
        expect(config.delegate.activeDagScopeCount, 3);

        // Pop B -> MountB disposes, while MountA and Shell stay active.
        config.delegate.pop();
        await tester.pumpAndSettle();
        expect(find.text('Page A'), findsOneWidget);
        expect(disposalLog, ['mountB']);
        expect(config.delegate.scopeForNode(mountBKey), isNull);
        expect(config.delegate.scopeForNode(mountAKey)?.isDisposed, isFalse);
        expect(config.delegate.scopeForNode(shellKey)?.isDisposed, isFalse);
        expect(config.delegate.activeDagScopeCount, 2);

        // Pop A -> MountA and Shell dispose cleanly.
        config.delegate.pop();
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsOneWidget);
        expect(disposalLog, ['mountB', 'mountA', 'shell']);
        expect(config.delegate.activeDagScopeCount, 0);
      },
    );

    testWidgets(
      'ShellNavigator preserves shell scope across inner host transitions and exposes rootScope on /',
      (tester) async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        var shellConfigRuns = 0;
        var shellDisposed = false;
        const shellKey = NodeKey('', 'tabs');
        MicroScope? rootSeen;
        final shellDepsSeen = <_ShellOnlyService>[];

        const hostDesc = MfeGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            ShellNodeSpec(id: 'tabs', segments: [LiteralSegment('tabs')]),
            PageNodeSpec(
              id: 'tabOne',
              parent: 'tabs',
              segments: [LiteralSegment('one')],
            ),
            PageNodeSpec(
              id: 'tabTwo',
              parent: 'tabs',
              segments: [LiteralSegment('two')],
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDesc,
          modules: const [],
          addressBindings: const {},
          hostBuilders: {
            'home': (context, _) {
              rootSeen = MicroScopeProvider.of(context);
              return const Text('Host Home');
            },
            'tabOne': (context, _) {
              shellDepsSeen.add(
                MicroScopeProvider.of(context).get<_ShellOnlyService>(),
              );
              return const Text('Tab One');
            },
            'tabTwo': (context, _) {
              shellDepsSeen.add(
                MicroScopeProvider.of(context).get<_ShellOnlyService>(),
              );
              return const Text('Tab Two');
            },
          },
          loaders: const {},
          moduleBuilders: const {},
          shellScopes: {
            shellKey: (scope) {
              shellConfigRuns++;
              scope.registerSingleton<_ShellOnlyService>(
                _ShellOnlyService('persistent-tabs'),
                dispose: (svc) {
                  svc.disposed = true;
                  shellDisposed = true;
                },
              );
            },
          },
        );

        final config = MicroRouterConfig(registry: app.registry);
        addTearDown(() async {
          config.dispose();
          await app.registry.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();

        expect(find.text('Host Home'), findsOneWidget);
        expect(identical(rootSeen, app.registry.rootScope), isTrue);
        expect(shellConfigRuns, 0);

        config.delegate.push('/tabs/one').ignore();
        await tester.pumpAndSettle();
        expect(find.text('Tab One'), findsOneWidget);
        expect(shellConfigRuns, 1);

        config.delegate.push('/tabs/two').ignore();
        await tester.pumpAndSettle();
        expect(find.text('Tab Two'), findsOneWidget);
        expect(shellConfigRuns, 1);
        expect(shellDepsSeen.length, 2);
        expect(identical(shellDepsSeen[0], shellDepsSeen[1]), isTrue);
        expect(shellDisposed, isFalse);

        // Unwind inner tabTwo then tabOne (exiting shell).
        config.delegate.pop();
        await tester.pumpAndSettle();
        expect(find.text('Tab One'), findsOneWidget);
        expect(shellDisposed, isFalse);

        config.delegate.pop();
        await tester.pumpAndSettle();
        expect(find.text('Host Home'), findsOneWidget);
        expect(shellDisposed, isTrue);
        expect(config.delegate.activeDagScopeCount, 0);
      },
    );

    testWidgets(
      'deferred MFE load preserves mount override and routes MicroBoundary faults to mount MicroFaultReporter',
      (tester) async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        final loadGate = Completer<void>();
        final mountReporter = _RecordingFaultReporter();
        final rootReporter = _RecordingFaultReporter();
        const mountKey = NodeKey('', 'mount_catalog');
        const faultMountKey = NodeKey('', 'mount_fault');

        const catalogDesc = MfeGraphDescriptor(
          mfeId: 'catalog',
          moduleUri: 'package:catalog_mfe/catalog.dart',
          nodes: [
            PageNodeSpec(id: 'items', segments: [LiteralSegment('items')]),
          ],
        );
        const faultDesc = MfeGraphDescriptor(
          mfeId: 'fault',
          moduleUri: 'package:fault_mfe/fault.dart',
          nodes: [
            PageNodeSpec(id: 'boom', segments: [LiteralSegment('boom')]),
          ],
        );
        const hostDesc = MfeGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_catalog',
              parent: 'home',
              addressId: 'catalog.items',
            ),
            MountNodeSpec(
              id: 'mount_fault',
              parent: 'home',
              addressId: 'fault.boom',
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDesc,
          modules: const [catalogDesc, faultDesc],
          addressBindings: const {
            'catalog.items': 'catalog',
            'fault.boom': 'fault',
          },
          hostBuilders: {'home': (_, __) => const Text('Home')},
          loaders: {
            'catalog': () => loadGate.future,
            'fault': () async {},
          },
          moduleBuilders: {
            'catalog': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'items': (context, params) => MicroBoundary(
                  scope: scope.createChildScope(),
                  child: Builder(
                    builder: (context) => Text(
                      'Loaded:${MicroScopeProvider.of(context).get<_TaggedService>().origin}',
                    ),
                  ),
                ),
              },
            ),
            'fault': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'boom': (context, params) => MicroBoundary(
                  scope: scope.createChildScope(),
                  mfeId: 'fault',
                  routeName: '/boom',
                  child: Builder(
                    builder: (_) => throw StateError('Mount fault triggered'),
                  ),
                ),
              },
            ),
          },
          mountScopes: {
            mountKey: (scope) {
              scope.registerSingleton<_TaggedService>(
                _TaggedService('deferred-mount-di'),
              );
            },
            faultMountKey: (scope) {
              scope.registerSingleton<MicroFaultReporter>(mountReporter);
            },
          },
        );
        app.registry.rootScope.registerSingleton<MicroFaultReporter>(
          rootReporter,
        );

        final config = MicroRouterConfig(registry: app.registry);
        addTearDown(() async {
          config.dispose();
          await app.registry.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();

        config.delegate.push('/items').ignore();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        loadGate.complete();
        await tester.pumpAndSettle();
        expect(find.text('Loaded:deferred-mount-di'), findsOneWidget);

        config.delegate.push('/boom').ignore();
        await tester.pumpAndSettle();
        expect(mountReporter.reports, hasLength(1));
        expect(mountReporter.reports.single.mfeId, 'fault');
        expect(rootReporter.reports, isEmpty);
      },
    );

    testWidgets(
      'ACL denial skips mount scope creation and revocation disposes active mount scopes',
      (tester) async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        final controller = CapabilityGrantController(
          const CapabilityGrants(const {}),
        );
        var configCalls = 0;
        var mountDisposed = false;
        const mountKey = NodeKey('', 'mount_admin');

        const adminDesc = MfeGraphDescriptor(
          mfeId: 'admin',
          moduleUri: 'package:admin_mfe/admin.dart',
          nodes: [
            PageNodeSpec(
              id: 'panel',
              segments: [LiteralSegment('admin')],
              requiredCaps: {'admin'},
            ),
          ],
        );
        const hostDesc = MfeGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_admin',
              parent: 'home',
              addressId: 'admin.panel',
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDesc,
          modules: const [adminDesc],
          addressBindings: const {'admin.panel': 'admin'},
          hostBuilders: {'home': (_, __) => const Text('Home')},
          grantController: controller,
          revocationStrategy: const PreserveInPlace(),
          loaders: {'admin': () async {}},
          moduleBuilders: {
            'admin': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'panel': (context, params) => MicroBoundary(
                  scope: scope.createChildScope(),
                  child: Builder(
                    builder: (context) => Text(
                      'Admin:${MicroScopeProvider.of(context).get<_TaggedService>().origin}',
                    ),
                  ),
                ),
              },
            ),
          },
          mountScopes: {
            mountKey: (scope) {
              configCalls++;
              mountDisposed = false;
              scope.registerSingleton<_TaggedService>(
                _TaggedService('admin-mount'),
                dispose: (_) => mountDisposed = true,
              );
            },
          },
        );

        final config = MicroRouterConfig(
          registry: app.registry,
          initialRoute: '/admin',
        );
        addTearDown(() async {
          config.dispose();
          await app.registry.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();

        expect(find.text('Access denied: admin'), findsOneWidget);
        expect(configCalls, 0);
        expect(config.delegate.activeDagScopeCount, 0);

        controller.grant('admin');
        await tester.pumpAndSettle();
        expect(find.text('Admin:admin-mount'), findsOneWidget);
        expect(configCalls, 1);
        expect(config.delegate.activeDagScopeCount, 1);

        controller.revoke('admin');
        await tester.pumpAndSettle();
        expect(find.text('Access denied: admin'), findsOneWidget);
        expect(mountDisposed, isTrue);
        expect(config.delegate.activeDagScopeCount, 0);
      },
    );

    testWidgets(
      'TruncateToAllowed revocation pops live mount page and disposes mount scope',
      (tester) async {
        final bus = MicroContractBus();
        addTearDown(bus.dispose);

        final controller = CapabilityGrantController(
          const CapabilityGrants({'admin'}),
        );
        var mountDisposed = false;
        const mountKey = NodeKey('', 'mount_admin');

        const adminDesc = MfeGraphDescriptor(
          mfeId: 'admin',
          moduleUri: 'package:admin_mfe/admin.dart',
          nodes: [
            PageNodeSpec(
              id: 'panel',
              segments: [LiteralSegment('admin')],
              requiredCaps: {'admin'},
            ),
          ],
        );
        const hostDesc = MfeGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_admin',
              parent: 'home',
              addressId: 'admin.panel',
            ),
          ],
        );

        final app = MicroApp(
          bus: bus,
          host: hostDesc,
          modules: const [adminDesc],
          addressBindings: const {'admin.panel': 'admin'},
          hostBuilders: {'home': (_, __) => const Text('Home')},
          grantController: controller,
          revocationStrategy: const TruncateToAllowed(),
          loaders: {'admin': () async {}},
          moduleBuilders: {
            'admin': (scope) => _BuilderOnlyModule(
              scope,
              routeBuilders: {
                'panel': (context, params) => MicroBoundary(
                  scope: scope.createChildScope(),
                  child: const Text('Admin Live'),
                ),
              },
            ),
          },
          mountScopes: {
            mountKey: (scope) {
              scope.onDispose(() => mountDisposed = true);
            },
          },
        );

        final config = MicroRouterConfig(
          registry: app.registry,
          initialRoute: '/admin',
        );
        addTearDown(() async {
          config.dispose();
          await app.registry.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(MaterialApp.router(routerConfig: config));
        await tester.pumpAndSettle();
        expect(find.text('Admin Live'), findsOneWidget);
        expect(config.delegate.activeDagScopeCount, 1);

        controller.revoke('admin');
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsOneWidget);
        expect(mountDisposed, isTrue);
        expect(config.delegate.activeDagScopeCount, 0);
      },
    );
  });
}
