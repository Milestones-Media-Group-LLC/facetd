import 'dart:async';

import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';

const _host = FacetdGraphDescriptor(
  mfeId: 'host',
  moduleUri: 'package:host/host.dart',
  nodes: [
    PageNodeSpec(id: 'home', segments: [LiteralSegment('home')]),
    GroupNodeSpec(id: 'app', segments: [LiteralSegment('app')]),
    MountNodeSpec(id: 'mount_catalog', parent: 'app', addressId: 'catalog'),
  ],
);

const _catalog = FacetdGraphDescriptor(
  mfeId: 'catalog',
  moduleUri: 'package:catalog_mfe/catalog.dart',
  nodes: [
    PageNodeSpec(
      id: 'product',
      segments: [LiteralSegment('product')],
      requiredCaps: {'admin'},
    ),
  ],
);

void main() {
  group('resolveJasprRoute', () {
    test('denies before any chunk would be considered', () {
      final app = _app(rootGrants: const {});
      final resolution = resolveJasprRoute(app, Uri.parse('/app/product'));
      expect(resolution, isA<JasprRouteDenied>());
      final denied = resolution as JasprRouteDenied;
      expect(denied.mfeId, 'catalog');
      expect(denied.decision.missing, {'admin'});
      expect(app.chunks.log, isEmpty);
    });

    test('grants when the root holds the capability', () {
      final app = _app(rootGrants: const {'admin'});
      final resolution = resolveJasprRoute(app, Uri.parse('/app/product'));
      expect(resolution, isA<JasprRouteMatched>());
      final matched = resolution as JasprRouteMatched;
      expect(matched.mfeId, 'catalog');
      expect(matched.leaf.nodeId, 'product');
    });

    test('locate returns the catalog mount', () {
      final app = _app(rootGrants: const {'admin'});
      expect(app.locate('catalog').nodeId, 'mount_catalog');
    });
  });

  testComponents('does not fetch a chunk for a denied MFE', (tester) async {
    final app = _app(rootGrants: const {});
    tester.pumpComponent(
      JasprMicroRouter(app: app, initialLocation: '/app/product'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(find.text('Access denied'), findsOneComponent);
    expect(find.text('Missing capability: admin'), findsOneComponent);
    expect(app.chunks.log, isEmpty);
    expect(app.registry.isLoaded('catalog'), isFalse);
  });

  testComponents('loads the chunk and renders the module after a grant', (
    tester,
  ) async {
    final app = _app(rootGrants: const {'admin'});
    tester.pumpComponent(
      JasprMicroRouter(app: app, initialLocation: '/app/product'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(app.chunks.log, ['catalog']);
    expect(find.text('catalog product'), findsOneComponent);
    expect(app.registry.registerOnBusCount('catalog'), 1);
  });

  testComponents('a rejecting guard skips the chunk', (tester) async {
    final app = _app(
      rootGrants: const {'admin'},
      guards: [CallbackJasprRouteGuard((location) => false)],
    );
    tester.pumpComponent(
      JasprMicroRouter(app: app, initialLocation: '/app/product'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(find.text('Route blocked'), findsOneComponent);
    expect(app.chunks.log, isEmpty);
    expect(app.registry.isLoaded('catalog'), isFalse);
  });

  testComponents('releases DAG mount scopes when the route goes away', (
    tester,
  ) async {
    var configured = 0;
    var disposed = false;
    final app = _app(
      rootGrants: const {'admin'},
      mountScopes: {
        const NodeKey('', 'mount_catalog'): (scope) {
          configured++;
          scope.onDispose(() {
            disposed = true;
          });
        },
      },
    );
    final location = JasprLocationController('/app/product');
    tester.pumpComponent(JasprMicroRouter(app: app, location: location));
    await Future<void>.delayed(Duration.zero);
    expect(configured, 1);
    expect(app.registry.isLoaded('catalog'), isTrue);
    expect(disposed, isFalse);

    location.go('/home');
    await Future<void>.delayed(Duration.zero);
    expect(find.text('home'), findsOneComponent);
    expect(disposed, isTrue);
  });

  testComponents(
    'JasprMicroNavigation supports push, pop, go, canPop, and app.initialLocation',
    (tester) async {
      final app = JasprMicroApp(
        bus: MicroContractBus(),
        host: _host,
        modules: const [_catalog],
        addressBindings: const {'catalog': 'catalog'},
        rootGrants: const {'admin'},
        initialLocation: '/home',
        hostBuilders: {
          'home': (context, params) {
            final nav = JasprMicroNavigation.of(context);
            return div([
              Component.text('home:${nav.currentLocation}:${nav.canPop}'),
              button(const [
                Component.text('open product'),
              ], onClick: () => nav.push('/app/product')),
            ]);
          },
        },
        loaders: {'catalog': () async {}},
        moduleBuilders: {
          'catalog': (scope) => _ConfigurableCatalogModule(
            scope,
            productBuilder: (context, params) {
              final nav = JasprMicroNavigation.of(context);
              return div([
                Component.text('product:${nav.currentLocation}:${nav.canPop}'),
                button(const [
                  Component.text('back'),
                ], onClick: () => nav.pop()),
                button(const [
                  Component.text('reset home'),
                ], onClick: () => nav.go('/home')),
              ]);
            },
          ),
        },
      );
      addTearDown(app.registry.dispose);

      tester.pumpComponent(JasprMicroRouter(app: app));
      await Future<void>.delayed(Duration.zero);
      expect(find.text('home:/home:false'), findsOneComponent);

      await tester.click(
        find.ancestor(
          of: find.text('open product'),
          matching: find.tag('button'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('product:/app/product:true'), findsOneComponent);

      await tester.click(
        find.ancestor(of: find.text('back'), matching: find.tag('button')),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('home:/home:false'), findsOneComponent);

      await tester.click(
        find.ancestor(
          of: find.text('open product'),
          matching: find.tag('button'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('product:/app/product:true'), findsOneComponent);

      await tester.click(
        find.ancestor(
          of: find.text('reset home'),
          matching: find.tag('button'),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('home:/home:false'), findsOneComponent);
    },
  );

  testComponents(
    'grantController reacts with PreserveInPlace, TruncateToAllowed, and TruncateWithDenialPage',
    (tester) async {
      // PreserveInPlace
      final preserveGrants = RuntimeCapabilityGrantController(
        const CapabilityGrants({'admin'}),
      );
      addTearDown(preserveGrants.dispose);
      final preserveApp = _app(
        rootGrants: const {},
        initialLocation: '/home',
        grantController: preserveGrants,
        revocationStrategy: const PreserveInPlace(),
      );
      addTearDown(preserveApp.registry.dispose);

      tester.pumpComponent(
        JasprMicroRouter(app: preserveApp, initialLocation: '/app/product'),
      );
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('catalog product'), findsOneComponent);

      preserveGrants.revoke('admin');
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('Access denied'), findsOneComponent);
      expect(find.text('Missing capability: admin'), findsOneComponent);

      preserveGrants.grant('admin');
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('catalog product'), findsOneComponent);

      // TruncateToAllowed
      final truncateGrants = RuntimeCapabilityGrantController(
        const CapabilityGrants({'admin'}),
      );
      addTearDown(truncateGrants.dispose);
      JasprNavigator? nav;
      final truncateApp = JasprMicroApp(
        bus: MicroContractBus(),
        host: _host,
        modules: const [_catalog],
        addressBindings: const {'catalog': 'catalog'},
        initialLocation: '/home',
        grantController: truncateGrants,
        revocationStrategy: const TruncateToAllowed(),
        hostBuilders: {
          'home': (context, params) {
            nav = JasprMicroNavigation.of(context);
            return const div([Component.text('home')]);
          },
        },
        loaders: {'catalog': () async {}},
        moduleBuilders: {'catalog': (scope) => _CatalogModule(scope)},
      );
      addTearDown(truncateApp.registry.dispose);

      tester.pumpComponent(JasprMicroRouter(app: truncateApp));
      await Future<void>.delayed(Duration.zero);
      expect(find.text('home'), findsOneComponent);

      nav!.push('/app/product');
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('catalog product'), findsOneComponent);

      truncateGrants.revoke('admin');
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('home'), findsOneComponent);
      expect(nav!.canPop, isFalse);

      // TruncateWithDenialPage
      final denialPageGrants = RuntimeCapabilityGrantController(
        const CapabilityGrants({'admin'}),
      );
      addTearDown(denialPageGrants.dispose);
      JasprNavigator? denialNav;
      final denialApp = JasprMicroApp(
        bus: MicroContractBus(),
        host: _host,
        modules: const [_catalog],
        addressBindings: const {'catalog': 'catalog'},
        initialLocation: '/home',
        grantController: denialPageGrants,
        revocationStrategy: const TruncateWithDenialPage(),
        hostBuilders: {
          'home': (context, params) {
            denialNav = JasprMicroNavigation.of(context);
            return const div([Component.text('home')]);
          },
        },
        loaders: {'catalog': () async {}},
        moduleBuilders: {
          'catalog': (scope) => _ConfigurableCatalogModule(
            scope,
            productBuilder: (context, params) {
              denialNav = JasprMicroNavigation.of(context);
              return const div([Component.text('catalog product')]);
            },
          ),
        },
      );
      addTearDown(denialApp.registry.dispose);

      tester.pumpComponent(JasprMicroRouter(app: denialApp));
      await Future<void>.delayed(Duration.zero);
      denialNav!.push('/app/product');
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('catalog product'), findsOneComponent);

      denialPageGrants.revoke('admin');
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('Access denied'), findsOneComponent);
      expect(denialNav!.canPop, isTrue);

      denialNav!.pop();
      await Future<void>.delayed(Duration.zero);
      await tester.pump();
      expect(find.text('home'), findsOneComponent);
    },
  );

  group('WCAG 4.1.3 live regions and alert roles on router fallbacks', () {
    testComponents(
      'default loading fallback exposes role=status and aria-live=polite',
      (tester) async {
        final loadCompleter = Completer<void>();
        final app = JasprMicroApp(
          bus: MicroContractBus(),
          host: _host,
          modules: const [_catalog],
          addressBindings: const {'catalog': 'catalog'},
          rootGrants: const {'admin'},
          hostBuilders: {
            'home': (context, params) => const div([Component.text('home')]),
          },
          loaders: {'catalog': () => loadCompleter.future},
          moduleBuilders: {'catalog': (scope) => _CatalogModule(scope)},
        );
        addTearDown(app.registry.dispose);

        tester.pumpComponent(
          JasprMicroRouter(app: app, initialLocation: '/app/product'),
        );
        await tester.pump();

        final loadingDiv =
            find
                    .ancestor(
                      of: find.text('Loading catalog'),
                      matching: find.byType(div),
                    )
                    .evaluate()
                    .single
                    .component
                as div;
        expect(loadingDiv.attributes?['data-facetd-loading'], 'true');
        expect(loadingDiv.attributes?['role'], 'status');
        expect(loadingDiv.attributes?['aria-live'], 'polite');

        loadCompleter.complete();
        await Future<void>.delayed(Duration.zero);
        await tester.pump();
        expect(find.text('catalog product'), findsOneComponent);
      },
    );

    testComponents(
      'denied, not-found, failed, rejected, and missing-host-builder fallbacks expose role=alert',
      (tester) async {
        // Denied fallback
        final deniedApp = _app(rootGrants: const {});
        addTearDown(deniedApp.registry.dispose);
        tester.pumpComponent(
          JasprMicroRouter(
            key: const ValueKey<String>('denied'),
            app: deniedApp,
            initialLocation: '/app/product',
          ),
        );
        await tester.pump();
        final deniedDiv =
            find
                    .ancestor(
                      of: find.text('Access denied'),
                      matching: find.byType(div),
                    )
                    .evaluate()
                    .single
                    .component
                as div;
        expect(deniedDiv.attributes?['role'], 'alert');

        // Not-found fallback
        final notFoundApp = _app(rootGrants: const {'admin'});
        addTearDown(notFoundApp.registry.dispose);
        tester.pumpComponent(
          JasprMicroRouter(
            key: const ValueKey<String>('not-found'),
            app: notFoundApp,
            initialLocation: '/does-not-exist',
          ),
        );
        await tester.pump();
        final notFoundDiv =
            find
                    .ancestor(
                      of: find.text('Not found: /does-not-exist'),
                      matching: find.byType(div),
                    )
                    .evaluate()
                    .single
                    .component
                as div;
        expect(notFoundDiv.attributes?['role'], 'alert');

        // Missing host builder fallback
        final missingHostApp = JasprMicroApp(
          bus: MicroContractBus(),
          host: _host,
          modules: const [_catalog],
          addressBindings: const {'catalog': 'catalog'},
          rootGrants: const {'admin'},
          hostBuilders: const {},
          loaders: {'catalog': () async {}},
          moduleBuilders: {'catalog': (scope) => _CatalogModule(scope)},
        );
        addTearDown(missingHostApp.registry.dispose);
        tester.pumpComponent(
          JasprMicroRouter(
            key: const ValueKey<String>('missing-host'),
            app: missingHostApp,
            initialLocation: '/home',
          ),
        );
        await tester.pump();
        final missingHostDiv =
            find
                    .ancestor(
                      of: find.text('Not found: /home'),
                      matching: find.byType(div),
                    )
                    .evaluate()
                    .single
                    .component
                as div;
        expect(missingHostDiv.attributes?['role'], 'alert');

        // Failed chunk load fallback
        final failedApp = JasprMicroApp(
          bus: MicroContractBus(),
          host: _host,
          modules: const [_catalog],
          addressBindings: const {'catalog': 'catalog'},
          rootGrants: const {'admin'},
          hostBuilders: {
            'home': (context, params) => const div([Component.text('home')]),
          },
          loaders: {'catalog': () async => throw StateError('chunk offline')},
          moduleBuilders: {'catalog': (scope) => _CatalogModule(scope)},
        );
        addTearDown(failedApp.registry.dispose);
        tester.pumpComponent(
          JasprMicroRouter(
            key: const ValueKey<String>('failed'),
            app: failedApp,
            initialLocation: '/app/product',
          ),
        );
        try {
          await failedApp.chunks.load('catalog');
        } catch (_) {}
        await Future<void>.delayed(Duration.zero);
        await tester.pump();
        final failedDiv =
            find
                    .ancestor(
                      of: find.text(
                        'Failed to load MFE: Bad state: chunk offline',
                      ),
                      matching: find.byType(div),
                    )
                    .evaluate()
                    .single
                    .component
                as div;
        expect(failedDiv.attributes?['role'], 'alert');

        // Rejected guard fallback
        final rejectedApp = _app(
          rootGrants: const {'admin'},
          guards: [CallbackJasprRouteGuard((location) => false)],
        );
        addTearDown(rejectedApp.registry.dispose);
        tester.pumpComponent(
          JasprMicroRouter(
            key: const ValueKey<String>('rejected'),
            app: rejectedApp,
            initialLocation: '/app/product',
          ),
        );
        await Future<void>.delayed(Duration.zero);
        await tester.pump();
        final rejectedDiv =
            find
                    .ancestor(
                      of: find.text('Route blocked'),
                      matching: find.byType(div),
                    )
                    .evaluate()
                    .single
                    .component
                as div;
        expect(rejectedDiv.attributes?['role'], 'alert');
      },
    );
  });
}

JasprMicroApp _app({
  required Set<String> rootGrants,
  List<JasprRouteGuard> guards = const [],
  Map<NodeKey, MicroScopeConfigurator> mountScopes = const {},
  String initialLocation = '/',
  RuntimeCapabilityGrantController? grantController,
  CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),
}) {
  return JasprMicroApp(
    bus: MicroContractBus(),
    host: _host,
    modules: const [_catalog],
    addressBindings: const {'catalog': 'catalog'},
    rootGrants: rootGrants,
    mountScopes: mountScopes,
    initialLocation: initialLocation,
    grantController: grantController,
    revocationStrategy: revocationStrategy,
    guards: {'catalog': guards},
    hostBuilders: {
      'home': (context, params) => const div([Component.text('home')]),
    },
    loaders: {'catalog': () async {}},
    moduleBuilders: {'catalog': (scope) => _CatalogModule(scope)},
  );
}

class _CatalogModule implements JasprMicroModule {
  _CatalogModule(this.scope);

  final MicroScope scope;

  @override
  void registerOnBus(MicroContractBus bus) {}

  @override
  Map<String, JasprRouteBuilder> get builders => {
    'product': (context, params) =>
        const div([Component.text('catalog product')]),
  };
}

class _ConfigurableCatalogModule implements JasprMicroModule {
  _ConfigurableCatalogModule(this.scope, {required this.productBuilder});

  final MicroScope scope;
  final JasprRouteBuilder productBuilder;

  @override
  void registerOnBus(MicroContractBus bus) {}

  @override
  Map<String, JasprRouteBuilder> get builders => {'product': productBuilder};
}
