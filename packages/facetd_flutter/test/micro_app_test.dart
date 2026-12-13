import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

FacetdGraphDescriptor _shop() => const FacetdGraphDescriptor(
  mfeId: 'shop',
  moduleUri: 'package:shop/shop.dart',
  nodes: [
    PageNodeSpec(
      id: 'browse',
      segments: [LiteralSegment('shop')],
      requiredCaps: {'browse'},
    ),
    PageNodeSpec(
      id: 'vip',
      parent: 'browse',
      segments: [LiteralSegment('vip')],
      requiredCaps: {'vip'},
    ),
  ],
);

FacetdGraphDescriptor _host({List<MicroNodeSpec>? nodes}) =>
    FacetdGraphDescriptor(
      mfeId: 'host',
      moduleUri: 'package:host/app.dart',
      nodes:
          nodes ??
          const [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_shop',
              parent: 'home',
              addressId: 'shop.entry',
            ),
          ],
    );

class _ShopModule extends MicroAppModule {
  _ShopModule(this.scope);

  final MicroScope scope;

  @override
  void registerOnBus(MicroContractBus bus) {}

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
      child: Text('loaded ${settings.name}'),
    );
  }
}

MicroApp _app({
  required MicroContractBus bus,
  Set<String> rootGrants = const {},
  Map<NodeKey, Set<String>> mountGrants = const {},
  List<MicroRouteGuard> guards = const [],
  FacetdGraphDescriptor? host,
  List<FacetdGraphDescriptor>? modules,
  Map<String, String>? addressBindings,
  Set<NodeKey> canonicalMounts = const {},
}) {
  final resolvedModules = modules ?? [_shop()];
  return MicroApp(
    bus: bus,
    host: host ?? _host(),
    modules: resolvedModules,
    addressBindings:
        addressBindings ??
        {for (final module in resolvedModules) 'shop.entry': module.mfeId},
    canonicalMounts: canonicalMounts,
    rootGrants: rootGrants,
    mountGrants: mountGrants,
    hostBuilders: {'home': (context, params) => const Text('home-builder')},
    guards: {'shop': guards},
    loaders: {for (final module in resolvedModules) module.mfeId: () async {}},
    moduleBuilders: {
      for (final module in resolvedModules)
        module.mfeId: (scope) => _ShopModule(scope),
    },
  );
}

void main() {
  test('children add requirements and cannot drop a parent cap', () {
    final bus = MicroContractBus();
    final app = _app(bus: bus, rootGrants: {'browse', 'vip'});
    addTearDown(() async {
      await app.registry.dispose();
      bus.dispose();
    });

    final matched = match(
      app.descriptors,
      Uri.parse('/shop/vip'),
      addressBindings: app.addressBindings,
    );
    expect(matched, isA<MatchedChain>());
    final chain = matched as MatchedChain;
    expect(chain.requiredCaps, {'browse', 'vip'});
    expect(app.evaluate(chain), isA<Granted>());
  });

  test('deny-override removes a granted capability', () {
    final bus = MicroContractBus();
    final app = _app(bus: bus, rootGrants: {'browse', 'vip'});
    addTearDown(() async {
      await app.registry.dispose();
      bus.dispose();
    });

    // Explicit deny of vip overrides the root grant.
    app.registry.rootScope.registerSingleton(
      const CapabilityGrants({'browse', 'vip'}, denied: {'vip'}),
    );

    final matched = match(
      app.descriptors,
      Uri.parse('/shop/vip'),
      addressBindings: app.addressBindings,
    );
    expect(matched, isA<MatchedChain>());
    final chain = matched as MatchedChain;
    final decision = app.evaluate(chain);
    expect(decision, isA<Denied>());
    expect((decision as Denied).missing, {'vip'});
  });

  test('locate prefers the canonical mount and rejects a param mismatch', () {
    final bus = MicroContractBus();
    const checkout = FacetdGraphDescriptor(
      mfeId: 'checkout',
      moduleUri: 'package:checkout/checkout.dart',
      nodes: [
        PageNodeSpec(
          id: 'cart',
          segments: [LiteralSegment('checkout'), ParamSegment('cartId')],
        ),
      ],
    );
    const host = FacetdGraphDescriptor(
      mfeId: 'host',
      moduleUri: 'package:host/app.dart',
      nodes: [
        PageNodeSpec(id: 'home', segments: []),
        GroupNodeSpec(
          id: 'product',
          segments: [
            LiteralSegment('catalog'),
            LiteralSegment('product'),
            ParamSegment('productId'),
          ],
        ),
        MountNodeSpec(
          id: 'mount_canonical',
          parent: 'product',
          addressId: 'checkout.cart',
        ),
        MountNodeSpec(
          id: 'mount_guest',
          parent: 'home',
          addressId: 'checkout.cart',
        ),
      ],
    );
    final app = MicroApp(
      bus: bus,
      host: host,
      modules: const [checkout],
      addressBindings: const {'checkout.cart': 'checkout'},
      canonicalMounts: {const NodeKey('', 'mount_canonical')},
      hostBuilders: {'home': (context, params) => const SizedBox.shrink()},
      loaders: const {'checkout': _noop},
      moduleBuilders: {'checkout': (scope) => _ShopModule(scope)},
    );
    addTearDown(() async {
      await app.registry.dispose();
      bus.dispose();
    });

    expect(
      app.locate('checkout.cart', params: {'productId': 'p', 'cartId': 'c'}),
      const NodeKey('', 'mount_canonical'),
    );
    expect(
      () => app.locate('checkout.cart', params: {'cartId': 'c'}),
      throwsA(isA<ParamMismatch>()),
    );

    final ambiguous = MicroApp(
      bus: MicroContractBus(),
      host: host,
      modules: const [checkout],
      addressBindings: const {'checkout.cart': 'checkout'},
      hostBuilders: {'home': (context, params) => const SizedBox.shrink()},
      loaders: const {'checkout': _noop},
      moduleBuilders: {'checkout': (scope) => _ShopModule(scope)},
    );
    addTearDown(() async {
      await ambiguous.registry.dispose();
    });
    expect(
      () => ambiguous.locate(
        'checkout.cart',
        params: {'productId': 'p', 'cartId': 'c'},
      ),
      throwsA(isA<AmbiguousLocate>()),
    );
  });

  testWidgets('root grant of browse denies a child that also requires vip', (
    tester,
  ) async {
    final bus = MicroContractBus();
    final app = _app(bus: bus, rootGrants: {'browse'});
    final config = MicroRouterConfig(
      registry: app.registry,
      initialRoute: '/shop/vip',
      hostPageBuilder: (context, location) => const Text('dashboard'),
    );
    addTearDown(() async {
      config.dispose();
      await app.registry.dispose();
      bus.dispose();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: config));
    await tester.pump();

    expect(find.text('Access denied: vip'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(config.delegate.stack.map((entry) => entry.location), [
      '/',
      '/shop',
      '/shop/vip',
    ]);
  });

  testWidgets('an ungranted route is rejected before the chunk loads', (
    tester,
  ) async {
    final bus = MicroContractBus();
    final app = _app(bus: bus);
    app.registry.rootScope.createChildScope().registerSingleton(
      const CapabilityGrants({'browse', 'vip'}),
    );
    final config = MicroRouterConfig(
      registry: app.registry,
      initialRoute: '/shop',
    );
    addTearDown(() async {
      config.dispose();
      await app.registry.dispose();
      bus.dispose();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: config));
    await tester.pump();

    expect(find.text('Access denied: browse'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(app.registry.isLoaded('shop'), isFalse);
  });

  testWidgets(
    'a mount-edge vip grant allows the child; a child scope does not',
    (tester) async {
      final bus = MicroContractBus();
      final allowed = _app(
        bus: bus,
        rootGrants: {'browse'},
        mountGrants: {
          const NodeKey('', 'mount_shop'): {'vip'},
        },
      );
      final config = MicroRouterConfig(
        registry: allowed.registry,
        initialRoute: '/shop/vip',
      );
      addTearDown(() async {
        config.dispose();
        await allowed.registry.dispose();
        bus.dispose();
      });

      await tester.pumpWidget(MaterialApp.router(routerConfig: config));
      await tester.pump();
      await tester.pump();

      expect(find.text('loaded /shop/vip'), findsOneWidget);
      expect(allowed.registry.isLoaded('shop'), isTrue);

      final hidden = MicroContractBus();
      final denied = _app(bus: hidden, rootGrants: {'browse'});
      denied.registry.rootScope.createChildScope().registerSingleton(
        const CapabilityGrants({'vip'}),
      );
      final deniedConfig = MicroRouterConfig(
        registry: denied.registry,
        initialRoute: '/shop/vip',
      );
      addTearDown(() async {
        deniedConfig.dispose();
        await denied.registry.dispose();
        hidden.dispose();
      });
      await tester.pumpWidget(MaterialApp.router(routerConfig: deniedConfig));
      await tester.pump();

      expect(find.text('Access denied: vip'), findsOneWidget);
    },
  );

  testWidgets('a synchronous guard still rejects before load', (tester) async {
    final bus = MicroContractBus();
    final app = _app(
      bus: bus,
      rootGrants: {'browse'},
      guards: [
        CallbackRouteGuard(
          (settings) => false,
          rejectedBuilder: (context, settings) =>
              Text('blocked ${settings.name}'),
        ),
      ],
    );
    final config = MicroRouterConfig(
      registry: app.registry,
      initialRoute: '/shop',
    );
    addTearDown(() async {
      config.dispose();
      await app.registry.dispose();
      bus.dispose();
    });

    await tester.pumpWidget(MaterialApp.router(routerConfig: config));
    await tester.pump();

    expect(find.text('blocked /shop'), findsOneWidget);
    expect(app.registry.isLoaded('shop'), isFalse);
  });

  test('invokes chunkInstaller.installChunk before loaders[mfeId] and marks installed', () async {
    final bus = MicroContractBus();
    final callOrder = <String>[];
    final installer = AndroidDeferredComponentInstaller(
      installComponent: (componentName) async {
        callOrder.add('installChunk:$componentName');
      },
      uninstallComponent: (_) async {},
    );
    final app = MicroApp(
      bus: bus,
      host: _host(),
      modules: [_shop()],
      addressBindings: const {'shop.entry': 'shop'},
      hostBuilders: {'home': (context, params) => const SizedBox.shrink()},
      loaders: {
        'shop': () async {
          callOrder.add('loadLibrary:shop');
        },
      },
      moduleBuilders: {'shop': (scope) => _ShopModule(scope)},
      chunkInstaller: installer,
    );
    addTearDown(() async {
      installer.dispose();
      await app.registry.dispose();
      bus.dispose();
    });

    expect(installer.statusOf('shop'), FacetdChunkStatus.notInstalled);

    await app.mfeLoader.load('shop');

    expect(callOrder, <String>['installChunk:shop', 'loadLibrary:shop']);
    expect(installer.statusOf('shop'), FacetdChunkStatus.installed);
    expect(app.registry.isLoaded('shop'), isTrue);
  });
}

Future<void> _noop() async {}
