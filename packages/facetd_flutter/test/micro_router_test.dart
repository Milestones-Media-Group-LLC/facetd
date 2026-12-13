import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends MicroRestorableState<_Counter> {
  final RestorableInt count = RestorableInt(0);

  @override
  String get restorationKey => 'counter';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(count, 'count');
  }

  @override
  void dispose() {
    count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => count.value++),
    child: Text('count ${count.value} @ $restorationId'),
  );
}

/// Owns its [MicroRouterConfig] so `restartAndRestore` really rebuilds the
/// router from restoration data.
class _RestorableRouterApp extends StatefulWidget {
  final MicroFederationRegistry registry;

  const _RestorableRouterApp(this.registry);

  @override
  State<_RestorableRouterApp> createState() => _RestorableRouterAppState();
}

class _RestorableRouterAppState extends State<_RestorableRouterApp> {
  late final MicroRouterConfig config = MicroRouterConfig(
    registry: widget.registry,
    restorationScopeId: 'micro-router',
    hostPageBuilder: (context, location) =>
        location.path == '/' ? const Text('Home') : null,
  );

  @override
  void dispose() {
    config.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(restorationScopeId: 'app', routerConfig: config);
}

/// Federation stand-in that records the per-route child scopes it creates so
/// tests can assert INV-05 disposal.
class _RoutedFederation extends MicroAppModule {
  final MicroScope scope;
  final childScopes = <String, MicroScope>{};
  final disposedRoutes = <String>[];

  _RoutedFederation(this.scope);

  @override
  void registerOnBus(MicroContractBus bus) {}

  @override
  Page<Object?>? buildPage(
    RouteSettings settings, {
    LocalKey? key,
    String? restorationId,
  }) {
    final name = settings.name!;
    if (name.startsWith('/shop/modal')) {
      return MicroPage<Object?>(
        key: key,
        name: name,
        restorationId: restorationId,
        transition: MicroTransition.modal,
        child: Text('Modal $name'),
      );
    }
    if (!Uri.parse(name).path.startsWith('/shop')) return null;
    final child = childScopes[name] ??= scope.createChildScope()
      ..onDispose(() => disposedRoutes.add(name));
    return MicroPage<Object?>(
      key: key,
      name: name,
      restorationId: restorationId,
      child: MicroBoundary(
        scope: child,
        child: Scaffold(
          body: Column(
            children: [
              Text('Shop $name'),
              Text('q=${Uri.parse(name).queryParameters['q']}'),
              const _Counter(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SilentFederation extends MicroAppModule {
  _SilentFederation(MicroScope _);

  @override
  void registerOnBus(MicroContractBus bus) {}
}

List<Page<Object?>> _routerPages(WidgetTester tester) {
  final navigators = tester.widgetList<Navigator>(find.byType(Navigator));
  return navigators
      .firstWhere((nav) => nav.pages.any((page) => page.name == '/'))
      .pages;
}

void main() {
  group('MicroRouteConfiguration', () {
    test('round-trips path params and query strings', () {
      const location = '/shop/product/p-2?ref=home&q=a%20b';
      final config = MicroRouteConfiguration.parse(location);

      expect(config.location, location);
      expect(config.path, '/shop/product/p-2');
      expect(config.queryParameters, {'ref': 'home', 'q': 'a b'});
      expect(MicroRouteConfiguration.parse(config.location), config);
    });

    test('normalizes scheme, host, fragment and empty paths', () {
      expect(
        MicroRouteConfiguration(
          Uri.parse('https://app.example.com/shop?x=1#top'),
        ).location,
        '/shop?x=1',
      );
      expect(MicroRouteConfiguration(Uri()).location, '/');
      expect(MicroRouteConfiguration(Uri(path: 'shop')).location, '/shop');
      expect(MicroRouteConfiguration.parse('/shop?').location, '/shop');
    });

    test('equality is by location', () {
      expect(
        MicroRouteConfiguration.parse('/a?b=1'),
        MicroRouteConfiguration.parse('/a?b=1'),
      );
      expect(
        MicroRouteConfiguration.parse('/a?b=1'),
        isNot(MicroRouteConfiguration.parse('/a?b=2')),
      );
    });
  });

  group('MicroRouteInformationParser', () {
    const parser = MicroRouteInformationParser();

    test('parses and restores RouteInformation', () async {
      final config = await parser.parseRouteInformation(
        RouteInformation(uri: Uri.parse('/shop/cart/c-9?coupon=SAVE')),
      );

      expect(config.location, '/shop/cart/c-9?coupon=SAVE');
      expect(
        parser.restoreRouteInformation(config).uri.toString(),
        '/shop/cart/c-9?coupon=SAVE',
      );
    });
  });

  group('MicroRouterDelegate', () {
    late MicroContractBus bus;
    late MicroFederationRegistry registry;
    late int loadCalls;
    _RoutedFederation? built;

    void register({
      List<MicroRouteGuard> guards = const [],
      bool silent = false,
      bool itemUnderShop = false,
    }) {
      registry.dispose().ignore();
      final app = MicroApp(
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
            defaultPolicy: FacetdLoadPolicy.onDemand,
            nodes: [
              const PageNodeSpec(
                id: 'shop',
                segments: [LiteralSegment('shop')],
              ),
              PageNodeSpec(
                id: 'item',
                parent: itemUnderShop ? 'shop' : null,
                segments: itemUnderShop
                    ? const [LiteralSegment('item'), ParamSegment('id')]
                    : const [
                        LiteralSegment('shop'),
                        LiteralSegment('item'),
                        ParamSegment('id'),
                      ],
              ),
              const PageNodeSpec(
                id: 'modal',
                segments: [
                  LiteralSegment('shop'),
                  LiteralSegment('modal'),
                  ParamSegment('id'),
                ],
              ),
              const PageNodeSpec(
                id: 'entry',
                segments: [LiteralSegment('shop'), ParamSegment('id')],
              ),
            ],
          ),
        ],
        addressBindings: const {'shop.entry': 'shop'},
        hostBuilders: {'home': (context, params) => const SizedBox.shrink()},
        guards: {'shop': guards},
        loaders: {
          'shop': () async {
            loadCalls++;
            await Future<void>.value();
          },
        },
        moduleBuilders: {
          'shop': (scope) => silent
              ? _SilentFederation(scope)
              : (built = _RoutedFederation(scope)),
        },
      );
      registry = app.registry;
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

    Widget host(BuildContext context, MicroRouteConfiguration location) {
      if (location.path != '/') return const Text('host-not-found');
      return Scaffold(
        body: TextButton(
          onPressed: () => MicroNavigation.of(context).push<String>('/shop/1'),
          child: const Text('Home'),
        ),
      );
    }

    Future<MicroRouterDelegate> pumpRouter(
      WidgetTester tester, {
      String? deepLink,
      MicroStackBuilder? stackBuilder,
    }) async {
      final delegate = MicroRouterDelegate(
        registry: registry,
        hostPageBuilder: host,
        stackBuilder: stackBuilder,
      );
      addTearDown(delegate.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerDelegate: delegate,
          routeInformationParser: const MicroRouteInformationParser(),
          routeInformationProvider: PlatformRouteInformationProvider(
            initialRouteInformation: RouteInformation(
              uri: Uri.parse(deepLink ?? '/'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return delegate;
    }

    testWidgets('starts at the initial host location', (tester) async {
      final delegate = await pumpRouter(tester);

      expect(find.text('Home'), findsOneWidget);
      expect(delegate.currentConfiguration.location, '/');
      expect(loadCalls, 0);
    });

    testWidgets(
      'a deep link lazily loads the MFE on top of the default stack',
      (tester) async {
        register();
        final delegate = await pumpRouter(
          tester,
          deepLink: '/shop/item/7?q=lamp',
        );

        expect(loadCalls, 1);
        expect(registry.isLoaded('shop'), isTrue);
        expect(find.text('Shop /shop/item/7?q=lamp'), findsOneWidget);
        expect(find.text('q=lamp'), findsOneWidget);
        expect(delegate.stack.map((c) => c.location), [
          '/',
          '/shop/item/7?q=lamp',
        ]);
      },
    );

    testWidgets(
      'a custom stackBuilder synthesizes parent pages for back navigation',
      (tester) async {
        final delegate = MicroRouterDelegate(
          registry: registry,
          hostPageBuilder: (context, location) => Text('Host ${location.path}'),
          stackBuilder: (target) => [
            MicroRouteConfiguration.parse('/'),
            if (target.path.startsWith('/host/item/'))
              MicroRouteConfiguration.parse('/host'),
            target,
          ],
        );
        addTearDown(delegate.dispose);
        await tester.pumpWidget(
          MaterialApp.router(
            routerDelegate: delegate,
            routeInformationParser: const MicroRouteInformationParser(),
            routeInformationProvider: PlatformRouteInformationProvider(
              initialRouteInformation: RouteInformation(
                uri: Uri.parse('/host/item/7'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(delegate.stack.map((c) => c.location), [
          '/',
          '/host',
          '/host/item/7',
        ]);
        expect(find.text('Host /host/item/7'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Host /host'), findsOneWidget);
        expect(delegate.currentConfiguration.location, '/host');
      },
    );

    testWidgets(
      'a composed parent node synthesizes parent MFE pages for back navigation',
      (tester) async {
        register(itemUnderShop: true);
        final delegate = await pumpRouter(tester, deepLink: '/shop/item/7');

        expect(delegate.stack.map((c) => c.location), [
          '/',
          '/shop',
          '/shop/item/7',
        ]);
        expect(find.text('Shop /shop/item/7'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Shop /shop'), findsOneWidget);
        expect(delegate.currentConfiguration.location, '/shop');
      },
    );

    testWidgets('popping a page disposes only its route child scope (INV-05)', (
      tester,
    ) async {
      register();
      final delegate = await pumpRouter(tester, deepLink: '/shop/1');
      final federation = built!;
      var moduleScopeDisposed = false;
      federation.scope.onDispose(() => moduleScopeDisposed = true);

      expect(delegate.pop(), isTrue);
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(delegate.currentConfiguration.location, '/');
      expect(federation.disposedRoutes, ['/shop/1']);
      expect(moduleScopeDisposed, isFalse);
      expect(delegate.pop(), isFalse, reason: 'the root page is never popped');
    });

    testWidgets(
      'push completes with the pop result and the URL tracks the top page',
      (tester) async {
        register();
        final delegate = await pumpRouter(tester);
        final reported = <String>[];
        delegate.addListener(
          () => reported.add(delegate.currentConfiguration.location),
        );

        final result = delegate.push<String>('/shop/2?q=desk');
        await tester.pumpAndSettle();
        expect(find.text('Shop /shop/2?q=desk'), findsOneWidget);
        expect(reported.last, '/shop/2?q=desk');

        Navigator.of(tester.element(find.text('q=desk'))).pop('bought');
        await tester.pumpAndSettle();

        expect(await result, 'bought');
        expect(reported.last, '/');
        expect(built!.disposedRoutes, ['/shop/2?q=desk']);
      },
    );

    testWidgets('MicroNavigation.push goes through the delegate', (
      tester,
    ) async {
      register();
      final delegate = await pumpRouter(tester);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(find.text('Shop /shop/1'), findsOneWidget);
      expect(delegate.stack.map((c) => c.location), ['/', '/shop/1']);
    });

    testWidgets(
      'MicroNavigation.push falls back to Navigator.pushNamed without a router',
      (tester) async {
        register();
        final owner = registry.bundleById('shop');
        await tester.pumpWidget(
          Builder(
            builder: (outerContext) => MaterialApp(
              onGenerateRoute: (settings) => registry
                  .buildPage(settings, owner: owner)
                  ?.createRoute(outerContext),
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      MicroNavigation.of(context).push<void>('/shop/3'),
                  child: const Text('go'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('go'));
        await tester.pumpAndSettle();
        expect(find.text('Shop /shop/3'), findsOneWidget);
      },
    );

    testWidgets('a synchronous guard rejection renders instead of loading', (
      tester,
    ) async {
      register(
        guards: [
          CallbackRouteGuard(
            (settings) => false,
            rejectedBuilder: (context, settings) => const Text('Denied'),
          ),
        ],
      );
      await pumpRouter(tester, deepLink: '/shop/secret');

      expect(find.text('Denied'), findsOneWidget);
      expect(loadCalls, 0);
    });

    testWidgets('an asynchronous guard is awaited before loading', (
      tester,
    ) async {
      final gate = Completer<bool>();
      register(guards: [CallbackRouteGuard((settings) => gate.future)]);
      final delegate = MicroRouterDelegate(
        registry: registry,
        hostPageBuilder: host,
      );
      addTearDown(delegate.dispose);
      await tester.pumpWidget(MaterialApp.router(routerDelegate: delegate));
      await tester.pump();

      delegate.go('/shop/9');
      await tester.pump();
      await tester.pump();
      expect(loadCalls, 0);

      gate.complete(true);
      await tester.pumpAndSettle();
      expect(loadCalls, 1);
      expect(find.text('Shop /shop/9'), findsOneWidget);
    });

    testWidgets('pages stay identical across notifyListeners and truncation', (
      tester,
    ) async {
      register();
      final delegate = await pumpRouter(tester);
      unawaited(delegate.push<void>('/shop/a'));
      unawaited(delegate.push<void>('/shop/b'));
      await tester.pumpAndSettle();

      final before = _routerPages(tester);
      expect(before.map((page) => page.name), ['/', '/shop/a', '/shop/b']);

      delegate.notifyListeners();
      await tester.pump();
      final afterNotify = _routerPages(tester);
      expect(afterNotify, hasLength(before.length));
      for (var i = 0; i < before.length; i++) {
        expect(identical(afterNotify[i], before[i]), isTrue);
      }

      await delegate.setNewRoutePath(MicroRouteConfiguration.parse('/shop/a'));
      await tester.pumpAndSettle();

      final afterTruncate = _routerPages(tester);
      expect(delegate.stack.map((c) => c.location), ['/', '/shop/a']);
      expect(afterTruncate.map((page) => page.name), ['/', '/shop/a']);
      expect(identical(afterTruncate[0], before[0]), isTrue);
      expect(identical(afterTruncate[1], before[1]), isTrue);
      expect(built!.disposedRoutes, ['/shop/b']);
    });

    testWidgets('a fresh location reuses the common-prefix pages', (
      tester,
    ) async {
      register();
      final delegate = await pumpRouter(tester);
      unawaited(delegate.push<void>('/shop/a'));
      await tester.pumpAndSettle();
      final before = _routerPages(tester);

      await delegate.setNewRoutePath(MicroRouteConfiguration.parse('/shop/b'));
      await tester.pumpAndSettle();

      final after = _routerPages(tester);
      expect(delegate.stack.map((c) => c.location), ['/', '/shop/b']);
      expect(after.map((page) => page.name), ['/', '/shop/b']);
      expect(identical(after[0], before[0]), isTrue);
      expect(identical(after[1], before[1]), isFalse);
      expect(built!.disposedRoutes, ['/shop/a']);
    });

    testWidgets(
      'a claimed route the module does not recognize never falls through to the host',
      (tester) async {
        register(silent: true);
        final delegate = MicroRouterDelegate(
          registry: registry,
          hostPageBuilder: (context, location) =>
              location.path == '/' ? const Text('Home') : const Text('HOST'),
        );
        addTearDown(delegate.dispose);
        await tester.pumpWidget(MaterialApp.router(routerDelegate: delegate));
        await tester.pumpAndSettle();

        delegate.go('/shop/missing');
        await tester.pumpAndSettle();

        expect(find.text('Route not found'), findsNWidgets(2));
        expect(find.text('HOST'), findsNothing);
        expect(loadCalls, 1);
      },
    );

    testWidgets(
      'setNewRoutePath to a location already on the stack truncates to it',
      (tester) async {
        register();
        final delegate = await pumpRouter(tester);
        unawaited(delegate.push<void>('/shop/a'));
        unawaited(delegate.push<void>('/shop/b'));
        await tester.pumpAndSettle();

        await delegate.setNewRoutePath(
          MicroRouteConfiguration.parse('/shop/a'),
        );
        await tester.pumpAndSettle();

        expect(delegate.stack.map((c) => c.location), ['/', '/shop/a']);
        expect(find.text('Shop /shop/a'), findsOneWidget);
        expect(built!.disposedRoutes, ['/shop/b']);
      },
    );

    testWidgets('unknown locations render the not-found page', (tester) async {
      final delegate = MicroRouterDelegate(registry: registry);
      addTearDown(delegate.dispose);
      await tester.pumpWidget(MaterialApp.router(routerDelegate: delegate));
      await tester.pumpAndSettle();

      expect(find.text('Route not found'), findsWidgets);
    });
  });

  group('MicroPage', () {
    for (final (transition, routeType, fullscreen) in [
      (MicroTransition.native, MaterialPageRoute<Object?>, false),
      (MicroTransition.fade, PageRouteBuilder<Object?>, false),
      (MicroTransition.modal, PageRouteBuilder<Object?>, true),
      (MicroTransition.none, PageRouteBuilder<Object?>, false),
    ]) {
      testWidgets(
        '${transition.name} creates a page-based ${routeType.toString().split('<').first}',
        (tester) async {
          late Route<Object?> route;
          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) {
                  final page = MicroPage<Object?>(
                    name: '/x',
                    transition: transition,
                    child: const SizedBox(),
                  );
                  route = page.createRoute(context);
                  return const SizedBox();
                },
              ),
            ),
          );

          expect(route.runtimeType, routeType);
          expect((route as PageRoute<Object?>).fullscreenDialog, fullscreen);
          expect(route.settings.name, '/x');
          if (transition == MicroTransition.none) {
            expect(
              (route as PageRoute<Object?>).transitionDuration,
              Duration.zero,
            );
          }
        },
      );
    }

    testWidgets('the router uses a loaded module\'s generated buildPage', (
      tester,
    ) async {
      final bus = MicroContractBus();
      final app = MicroApp(
        bus: bus,
        host: const FacetdGraphDescriptor(
          mfeId: 'host',
          moduleUri: 'package:host/app.dart',
          nodes: [
            PageNodeSpec(id: 'home', segments: []),
            MountNodeSpec(
              id: 'mount_shop',
              parent: 'home',
              addressId: 'shop.modal',
            ),
          ],
        ),
        modules: const [
          FacetdGraphDescriptor(
            mfeId: 'shop',
            moduleUri: 'package:shop/shop.dart',
            defaultPolicy: FacetdLoadPolicy.onDemand,
            nodes: [
              PageNodeSpec(
                id: 'modal',
                segments: [
                  LiteralSegment('shop'),
                  LiteralSegment('modal'),
                  ParamSegment('id'),
                ],
              ),
            ],
          ),
        ],
        addressBindings: const {'shop.modal': 'shop'},
        hostBuilders: {'home': (context, params) => const SizedBox.shrink()},
        loaders: {'shop': () async {}},
        moduleBuilders: {'shop': _RoutedFederation.new},
      );
      addTearDown(() async {
        await app.registry.dispose();
        bus.dispose();
      });
      await app.registry.ensureLoaded('shop');

      final delegate = MicroRouterDelegate(registry: app.registry);
      addTearDown(delegate.dispose);
      await tester.pumpWidget(MaterialApp.router(routerDelegate: delegate));
      delegate.go('/shop/modal/1');
      await tester.pumpAndSettle();

      expect(find.text('Modal /shop/modal/1'), findsOneWidget);
      final route = ModalRoute.of(
        tester.element(find.text('Modal /shop/modal/1')),
      )!;
      expect(route.settings, isA<MicroPage<Object?>>());
      expect((route as PageRoute<Object?>).fullscreenDialog, isTrue);
    });
  });

  group('Restoration', () {
    testWidgets(
      'restartAndRestore restores the router stack and per-route MicroRestorableState',
      (tester) async {
        final bus = MicroContractBus();
        final app = MicroApp(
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
          modules: const [
            FacetdGraphDescriptor(
              mfeId: 'shop',
              moduleUri: 'package:shop/shop.dart',
              defaultPolicy: FacetdLoadPolicy.onDemand,
              nodes: [
                PageNodeSpec(
                  id: 'entry',
                  segments: [LiteralSegment('shop'), ParamSegment('id')],
                ),
              ],
            ),
          ],
          addressBindings: const {'shop.entry': 'shop'},
          hostBuilders: {'home': (context, params) => const SizedBox.shrink()},
          loaders: {'shop': () async {}},
          moduleBuilders: {'shop': _RoutedFederation.new},
        );
        addTearDown(() async {
          await app.registry.dispose();
          bus.dispose();
        });

        await tester.pumpWidget(_RestorableRouterApp(app.registry));
        final delegate = MicroNavigation.maybeDelegateOf(
          tester.element(find.text('Home')),
        )!;
        unawaited(delegate.push<void>('/shop/a'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('count 0 @ micro:/shop/a:counter'));
        await tester.pump();
        expect(find.text('count 1 @ micro:/shop/a:counter'), findsOneWidget);

        unawaited(delegate.push<void>('/shop/b'));
        await tester.pumpAndSettle();
        expect(
          find.text('count 0 @ micro:/shop/b:counter'),
          findsOneWidget,
          reason: 'restoration ids are keyed by route',
        );
        await tester.tap(find.text('count 0 @ micro:/shop/b:counter'));
        await tester.pump();
        await tester.tap(find.text('count 1 @ micro:/shop/b:counter'));
        await tester.pump();

        await tester.restartAndRestore();
        await tester.pumpAndSettle();

        final restored = MicroNavigation.maybeDelegateOf(
          tester.element(find.byType(Navigator).first),
        )!;
        expect(restored, isNot(same(delegate)));
        expect(restored.currentConfiguration.location, '/shop/b');
        expect(find.text('count 2 @ micro:/shop/b:counter'), findsOneWidget);

        expect(restored.pop(), isTrue);
        await tester.pumpAndSettle();
        expect(restored.currentConfiguration.location, '/');
        expect(find.text('Home'), findsOneWidget);
      },
    );
  });
}
