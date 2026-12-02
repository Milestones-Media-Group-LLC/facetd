import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_jaspr/mfe_jaspr.dart';
import 'package:mfe_runtime/mfe_runtime.dart';

const _host = MfeGraphDescriptor(
  mfeId: 'host',
  moduleUri: 'package:host/host.dart',
  nodes: [
    PageNodeSpec(id: 'home', segments: [LiteralSegment('home')]),
    GroupNodeSpec(id: 'app', segments: [LiteralSegment('app')]),
    MountNodeSpec(id: 'mount_catalog', parent: 'app', addressId: 'catalog'),
  ],
);

const _catalog = MfeGraphDescriptor(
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
}

JasprMicroApp _app({
  required Set<String> rootGrants,
  List<JasprRouteGuard> guards = const [],
  Map<NodeKey, MicroScopeConfigurator> mountScopes = const {},
}) {
  return JasprMicroApp(
    bus: MicroContractBus(),
    host: _host,
    modules: const [_catalog],
    addressBindings: const {'catalog': 'catalog'},
    rootGrants: rootGrants,
    mountScopes: mountScopes,
    guards: {'catalog': guards},
    hostBuilders: {
      'home': (context, params) => div([Component.text('home')]),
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
    'product': (context, params) => div([Component.text('catalog product')]),
  };
}
