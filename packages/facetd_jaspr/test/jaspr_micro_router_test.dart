import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd/facetd.dart';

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
