import 'package:build/build.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_codegen/mfe_codegen.dart';
import 'package:test/test.dart';

void main() {
  group('mfe_codegen builders', () {
    test('mfeModuleBuilder creates PartBuilder with .mfe.g.dart extension', () {
      final builder = mfeModuleBuilder(BuilderOptions.empty);
      expect(builder, isNotNull);
      expect(builder.buildExtensions['.dart'], contains('.mfe.g.dart'));
    });

    test('mfeSandboxBuilder creates LibraryBuilder with .sandbox.g.dart extension', () {
      final builder = mfeSandboxBuilder(BuilderOptions.empty);
      expect(builder, isNotNull);
      expect(builder.buildExtensions['.dart'], contains('.sandbox.g.dart'));
    });

    test('mfeDescriptorBuilder creates LibraryBuilder with .descriptor.g.dart extension', () {
      final builder = mfeDescriptorBuilder(BuilderOptions.empty);
      expect(builder, isNotNull);
      expect(builder.buildExtensions['.dart'], contains('.descriptor.g.dart'));
    });

    test('generators are const constructible', () {
      const moduleGenerator = MicroModuleGenerator();
      const sandboxGenerator = MicroSandboxGenerator();
      const descriptorGenerator = MicroDescriptorGenerator();
      expect(moduleGenerator, isNotNull);
      expect(sandboxGenerator, isNotNull);
      expect(descriptorGenerator, isNotNull);
    });
  });

  group('MfeFederationEmitter', () {
    const emitter = MfeFederationEmitter();

    const listRoute = MfeRouteSpec(
      methodName: 'catalogPage',
      isStatic: true,
      path: '/catalog',
      transition: MicroTransition.fade,
      parameters: [MfeParamSpec.context()],
    );
    const detailRoute = MfeRouteSpec(
      methodName: 'productPage',
      isStatic: true,
      path: '/catalog/product/:productId',
      transition: MicroTransition.modal,
      parameters: [
        MfeParamSpec.context(),
        MfeParamSpec(
          name: 'productId',
          extractedName: 'productId',
          typeName: 'String',
          isPathParam: true,
          segmentPattern: '[^/?#]+',
        ),
      ],
    );
    const nativeRoute = MfeRouteSpec(
      methodName: 'checkoutPage',
      isStatic: true,
      path: '/checkout/:cartId',
      parameters: [
        MfeParamSpec.context(),
        MfeParamSpec(
          name: 'cartId',
          extractedName: 'cartId',
          typeName: 'String',
          isPathParam: true,
          segmentPattern: '[^/?#]+',
        ),
        MfeParamSpec(
          name: 'fault',
          extractedName: 'fault',
          typeName: 'bool',
          isQueryParam: true,
          isNamed: true,
          defaultValueCode: 'false',
        ),
      ],
    );
    const instantRoute = MfeRouteSpec(
      methodName: 'splash',
      isStatic: false,
      path: '/splash',
      transition: MicroTransition.none,
    );

    String emitAll() => emitter.emit(
      className: 'CatalogModule',
      mfeId: 'catalog',
      routes: [listRoute, detailRoute, nativeRoute, instantRoute],
      hasOnRegisterHook: true,
    );

    test('emits federation header, route metadata and onRegister hook call', () {
      final source = emitAll();
      expect(source, contains('class \$CatalogModuleFederation implements MicroAppModule'));
      expect(source, contains("static const String mfeId = 'catalog';"));
      expect(
        source,
        contains(
          "static const List<String> routePatterns = ['/catalog', '/catalog/product/:productId', '/checkout/:cartId', '/splash'];",
        ),
      );
      expect(
        source,
        contains(
          "static const Map<String, MicroTransition> routeTransitions = {'/catalog': MicroTransition.fade, '/catalog/product/:productId': MicroTransition.modal, '/checkout/:cartId': MicroTransition.native, '/splash': MicroTransition.none};",
        ),
      );
      expect(source, contains('CatalogModule.onRegister(bus);'));
      expect(source, contains('@override\n  Widget? handleRoute('));
      expect(source, contains('@override\n  Route<dynamic>? onGenerateRoute('));
    });

    test('emits a builders map keyed by node id', () {
      final source = emitAll();
      expect(source, contains('static final Map<String, MicroRouteBuilder> builders = {'));
      expect(source, contains("    'catalogPage': (context, params) => CatalogModule.catalogPage(context),"));
      expect(
        source,
        contains("    'productPage': (context, params) => CatalogModule.productPage(context, params['productId'] as String),"),
      );
      expect(
        source,
        contains(
          "    'checkoutPage': (context, params) => CatalogModule.checkoutPage(context, params['cartId'] as String, fault: (params['fault'] as bool?) ?? false),",
        ),
      );
      expect(source, contains("    'splash': (context, params) => CatalogModule().splash(),"));
      expect(source, contains('throw StateError(\'builders map is missing node "\$id".\');'));

      final renamed = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [
          MfeRouteSpec(
            methodName: 'catalogPage',
            isStatic: true,
            path: '/catalog',
            nodeId: 'catalog.home',
            parameters: const [MfeParamSpec.context()],
          ),
        ],
        hasOnRegisterHook: false,
      );
      expect(renamed, contains("        'catalog.home',"));
      expect(renamed, contains("    'catalog.home': (context, params) => CatalogModule.catalogPage(context),"));
    });

    test('omits the hook call when the module has no onRegister', () {
      final source = emitter.emit(
        className: 'Plain',
        mfeId: 'plain',
        routes: const [listRoute],
        hasOnRegisterHook: false,
      );
      expect(source, isNot(contains('Plain.onRegister(bus);')));
      expect(source, contains('No `static void onRegister(MicroContractBus bus)` hook declared on Plain.'));
    });

    test('emits contractRequirements from MicroFrontend.requires', () {
      final source = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [listRoute],
        hasOnRegisterHook: false,
        requires: const {'checkout': '^1.0.0', 'pricing': '>=2.1.0 <4.0.0'},
      );
      expect(
        source,
        contains(
          'static const Map<String, String> contractRequirements = '
          "{'checkout': '^1.0.0', 'pricing': '>=2.1.0 <4.0.0'};",
        ),
      );

      final plain = emitter.emit(
        className: 'Plain',
        mfeId: 'plain',
        routes: const [listRoute],
        hasOnRegisterHook: false,
      );
      expect(plain, contains('static const Map<String, String> contractRequirements = {};'));
    });

    test('wraps every mounted route in MicroBoundary with a per-route child scope', () {
      final source = emitAll();
      final boundaries = 'MicroBoundary('.allMatches(source).length;
      final childScopes = 'scope: scope.createChildScope(),'.allMatches(source).length;
      // 4 routes × (handleRoute + onGenerateRoute + buildPage)
      expect(boundaries, 12);
      expect(childScopes, 12);
      expect(source, isNot(contains('scope: scope,')));
      // Fault reports identify their MFE and route pattern.
      expect('mfeId: mfeId,'.allMatches(source).length, 12);
      expect(source, contains("routeName: '/catalog/product/:productId',"));
    });

    test('MicroTransition.native emits MaterialPageRoute', () {
      final source = emitter.emit(
        className: 'CheckoutModule',
        mfeId: 'checkout',
        routes: const [nativeRoute],
        hasOnRegisterHook: false,
      );
      expect(source, contains('MaterialPageRoute<dynamic>('));
      expect(source, isNot(contains('PageRouteBuilder')));
      expect(source, contains("CheckoutModule.checkoutPage(context, cartId, fault: fault)"));
      expect(source, contains("final cartId = match0.namedGroup('cartId') ?? '';"));
      expect(source, contains("final fault = (uri.queryParameters['fault'] ?? '').toLowerCase() == 'true';"));
    });

    test('MicroTransition.fade emits a PageRouteBuilder with FadeTransition', () {
      final source = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [listRoute],
        hasOnRegisterHook: false,
      );
      expect(source, contains('PageRouteBuilder<dynamic>('));
      expect(source, contains('FadeTransition(opacity: animation, child: child)'));
      expect(source, isNot(contains('fullscreenDialog: true')));
      expect(source, isNot(contains('MaterialPageRoute')));
    });

    test('MicroTransition.modal emits a fullscreen bottom-up SlideTransition', () {
      final source = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [detailRoute],
        hasOnRegisterHook: false,
      );
      expect(source, contains('fullscreenDialog: true'));
      expect(source, contains('SlideTransition('));
      expect(source, contains('Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)'));
      expect(source, contains("final productId = match0.namedGroup('productId') ?? '';"));
      expect(source, contains('CatalogModule.productPage(context, productId)'));
    });

    test('MicroTransition.none emits a zero-duration PageRouteBuilder', () {
      final source = emitter.emit(
        className: 'Splash',
        mfeId: 'splash',
        routes: const [instantRoute],
        hasOnRegisterHook: false,
      );
      expect(source, contains('transitionDuration: Duration.zero'));
      expect(source, contains('reverseTransitionDuration: Duration.zero'));
      expect(source, isNot(contains('transitionsBuilder')));
      // Instance route methods are invoked on a fresh module instance.
      expect(source, contains('Splash().splash()'));
    });

    test('buildPage emits a transition-aware MicroPage per route', () {
      final source = emitAll();
      final buildPage = source.substring(source.indexOf('Page<Object?>? buildPage('));

      expect(buildPage, contains('LocalKey? key,'));
      expect(buildPage, contains('String? restorationId,'));
      expect('return MicroPage<Object?>('.allMatches(buildPage).length, 4);
      for (final transition in MicroTransition.values) {
        expect(buildPage, contains('transition: MicroTransition.${transition.name},'));
      }
      expect(buildPage, contains("restorationId: restorationId ?? 'catalog:\$name',"));
      expect(buildPage, contains('arguments: settings.arguments,'));
      // Path params are extracted exactly like onGenerateRoute.
      expect(buildPage, contains("final productId = match1.namedGroup('productId') ?? '';"));
      expect(buildPage, contains('CatalogModule.productPage(context, productId)'));
      // INV-05: every page wraps its route in a fresh child-scoped boundary.
      expect('MicroBoundary('.allMatches(buildPage).length, 4);
      expect('scope: scope.createChildScope(),'.allMatches(buildPage).length, 4);
    });

    test('pathToRegex handles literals, params, optional and catch-all segments', () {
      expect(emitter.pathToRegex(listRoute), r'^/catalog/?$');
      expect(emitter.pathToRegex(detailRoute), r'^/catalog/product/(?<productId>[^/?#]+)/?$');

      const optional = MfeRouteSpec(
        methodName: 'm',
        isStatic: true,
        path: '/orders/:id?',
        parameters: [
          MfeParamSpec(
            name: 'id',
            extractedName: 'id',
            typeName: 'int?',
            isPathParam: true,
            segmentPattern: r'-?\d+',
          ),
        ],
      );
      expect(emitter.pathToRegex(optional), r'^/orders(?:/(?<id>-?\d+))?/?$');

      const catchAll = MfeRouteSpec(
        methodName: 'm',
        isStatic: true,
        path: '/docs/*rest',
      );
      expect(emitter.pathToRegex(catchAll), r'^/docs/(?<rest>.*)/?$');
    });

    test('typed path params are parsed with fallbacks', () {
      const typed = MfeRouteSpec(
        methodName: 'page',
        isStatic: true,
        path: '/p/:count/:ratio/:flag',
        parameters: [
          MfeParamSpec(name: 'count', extractedName: 'count', typeName: 'int', isPathParam: true, segmentPattern: r'-?\d+'),
          MfeParamSpec(name: 'ratio', extractedName: 'ratio', typeName: 'double?', isPathParam: true, isNullable: true),
          MfeParamSpec(name: 'flag', extractedName: 'flag', typeName: 'bool', isPathParam: true, defaultValueCode: 'true'),
        ],
      );
      final source = emitter.emit(className: 'T', mfeId: 't', routes: const [typed], hasOnRegisterHook: false);
      expect(source, contains("final count = int.tryParse(match0.namedGroup('count') ?? '') ?? 0;"));
      expect(source, contains("final ratio = double.tryParse(match0.namedGroup('ratio') ?? '');"));
      expect(
        source,
        contains("final flag = (match0.namedGroup('flag') == null ? true : match0.namedGroup('flag')!.toLowerCase() == 'true');"),
      );
    });

    test('inferSegmentPattern and demoPath helpers', () {
      expect(MfeFederationEmitter.inferSegmentPattern('int', false), r'-?\d+');
      expect(MfeFederationEmitter.inferSegmentPattern('double', false), r'-?\d+(?:\.\d+)?');
      expect(MfeFederationEmitter.inferSegmentPattern('bool', false), 'true|false');
      expect(MfeFederationEmitter.inferSegmentPattern('String', false), '[^/?#]+');
      expect(MfeFederationEmitter.inferSegmentPattern('String', true), '.*');
      expect(MfeFederationEmitter.demoPath('/catalog/product/:productId'), '/catalog/product/demo-productId');
      expect(MfeFederationEmitter.demoPath('/orders/:id?'), '/orders/demo-id');
      expect(MfeFederationEmitter.demoPath('/docs/*rest'), '/docs/demo-rest');
      expect(MfeFederationEmitter.demoPath('/catalog'), '/catalog');
    });
  });
}
