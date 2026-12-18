import 'package:build/build.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_codegen/facetd_codegen.dart';
import 'package:test/test.dart';

void main() {
  group('facetd_codegen builders', () {
    test(
      'facetdModuleBuilder creates PartBuilder with .mfe.g.dart extension',
      () {
        final builder = facetdModuleBuilder(BuilderOptions.empty);
        expect(builder, isNotNull);
        expect(builder.buildExtensions['.dart'], contains('.mfe.g.dart'));
      },
    );

    test('facetdSandboxBuilder creates LibraryBuilder with .sandbox.g.dart extension', () {
      final builder = facetdSandboxBuilder(BuilderOptions.empty);
      expect(builder, isNotNull);
      expect(builder.buildExtensions['.dart'], contains('.sandbox.g.dart'));
    });

    test('facetdDescriptorBuilder creates LibraryBuilder with .descriptor.g.dart extension', () {
      final builder = facetdDescriptorBuilder(BuilderOptions.empty);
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

  group('FacetdFederationEmitter', () {
    const emitter = FacetdFederationEmitter();

    const listRoute = FacetdRouteSpec(
      methodName: 'catalogPage',
      isStatic: true,
      path: '/catalog',
      transition: MicroTransition.fade,
      parameters: [FacetdParamSpec.context()],
    );
    const detailRoute = FacetdRouteSpec(
      methodName: 'productPage',
      isStatic: true,
      path: '/catalog/product/:productId',
      transition: MicroTransition.modal,
      parameters: [
        FacetdParamSpec.context(),
        FacetdParamSpec(
          name: 'productId',
          extractedName: 'productId',
          typeName: 'String',
          isPathParam: true,
          segmentPattern: '[^/?#]+',
        ),
      ],
    );
    const nativeRoute = FacetdRouteSpec(
      methodName: 'checkoutPage',
      isStatic: true,
      path: '/checkout/:cartId',
      parameters: [
        FacetdParamSpec.context(),
        FacetdParamSpec(
          name: 'cartId',
          extractedName: 'cartId',
          typeName: 'String',
          isPathParam: true,
          segmentPattern: '[^/?#]+',
        ),
        FacetdParamSpec(
          name: 'fault',
          extractedName: 'fault',
          typeName: 'bool',
          isQueryParam: true,
          isNamed: true,
          defaultValueCode: 'false',
        ),
      ],
    );
    const instantRoute = FacetdRouteSpec(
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

    test(
      'emits federation header, route metadata and onRegister hook call',
      () {
        final source = emitAll();
        expect(
          source,
          contains('class \$CatalogModuleFederation implements MicroAppModule'),
        );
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
        expect(source, isNot(contains('handleRoute(')));
        expect(source, isNot(contains('onGenerateRoute(')));
        expect(
          source,
          contains(
            r"static final RegExp _routeRegex0 = RegExp(r'^/catalog/?$');",
          ),
        );
        expect(
          source,
          contains(
            r"static final RegExp _routeRegex1 = RegExp(r'^/catalog/product/(?<productId>[^/?#]+)/?$');",
          ),
        );
        expect(
          source,
          contains(
            r"static final RegExp _routeRegex2 = RegExp(r'^/checkout/(?<cartId>[^/?#]+)/?$');",
          ),
        );
        expect(
          source,
          contains(
            r"static final RegExp _routeRegex3 = RegExp(r'^/splash/?$');",
          ),
        );
        expect(source, contains('@override\n  Page<Object?>? buildPage('));
      },
    );

    test('emits instance builders map keyed by node id with MicroBoundary and safe coercion', () {
      final source = emitAll();
      expect(
        source,
        contains(
          "static const Set<String> nodeIds = {'catalogPage', 'productPage', 'checkoutPage', 'splash'};",
        ),
      );
      expect(
        source,
        contains(
          '@override\n  late final Map<String, MicroRouteBuilder> builders = {',
        ),
      );
      expect(
        source,
        isNot(contains('static final Map<String, MicroRouteBuilder> builders')),
      );

      final buildersSection = source.substring(
        source.indexOf(
          'late final Map<String, MicroRouteBuilder> builders = {',
        ),
        source.indexOf('void registerOnBus('),
      );
      expect('MicroBoundary('.allMatches(buildersSection).length, 4);
      expect(
        'scope: scope.createChildScope(),'.allMatches(buildersSection).length,
        4,
      );
      expect('mfeId: mfeId,'.allMatches(buildersSection).length, 4);
      expect(buildersSection, contains("routeName: '/catalog',"));
      expect(
        buildersSection,
        contains("routeName: '/catalog/product/:productId',"),
      );
      expect(buildersSection, contains("routeName: '/checkout/:cartId',"));
      expect(buildersSection, contains("routeName: '/splash',"));
      expect(buildersSection, contains('CatalogModule.catalogPage(context)'));
      expect(buildersSection, contains("final raw0 = params['productId'];"));
      expect(
        buildersSection,
        contains("final productId = raw0?.toString() ?? '';"),
      );
      expect(
        buildersSection,
        contains('CatalogModule.productPage(context, productId)'),
      );
      expect(buildersSection, contains("final raw1 = params['fault'];"));
      expect(
        buildersSection,
        contains(
          "final fault = (raw1 is bool ? raw1 : switch (raw1?.toString().toLowerCase()) { 'true' => true, 'false' => false, _ => null }) ?? false;",
        ),
      );
      expect(
        buildersSection,
        contains('CatalogModule.checkoutPage(context, cartId, fault: fault)'),
      );
      expect(buildersSection, contains('CatalogModule().splash()'));
      expect(
        source,
        contains('throw StateError(\'builders map is missing node "\$id".\');'),
      );

      final renamed = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [
          FacetdRouteSpec(
            methodName: 'catalogPage',
            isStatic: true,
            path: '/catalog',
            nodeId: 'catalog.home',
            parameters: [FacetdParamSpec.context()],
          ),
        ],
        hasOnRegisterHook: false,
      );
      expect(
        renamed,
        contains("static const Set<String> nodeIds = {'catalog.home'};"),
      );
      expect(renamed, contains("        'catalog.home',"));
      expect(renamed, contains("    'catalog.home': (context, params) {"));
    });

    test('coerces int, double, bool, and String params safely in builders', () {
      const typedRoute = FacetdRouteSpec(
        methodName: 'typedPage',
        isStatic: true,
        path: '/typed/:count',
        parameters: [
          FacetdParamSpec.context(),
          FacetdParamSpec(
            name: 'count',
            extractedName: 'count',
            typeName: 'int',
            isPathParam: true,
          ),
          FacetdParamSpec(
            name: 'limit',
            extractedName: 'limit',
            typeName: 'int',
            isQueryParam: true,
            isNamed: true,
            defaultValueCode: '20',
          ),
          FacetdParamSpec(
            name: 'page',
            extractedName: 'page',
            typeName: 'int?',
            isQueryParam: true,
            isNamed: true,
            isNullable: true,
          ),
          FacetdParamSpec(
            name: 'ratio',
            extractedName: 'ratio',
            typeName: 'double',
            isQueryParam: true,
            isNamed: true,
            defaultValueCode: '1.5',
          ),
          FacetdParamSpec(
            name: 'optRatio',
            extractedName: 'optRatio',
            typeName: 'double?',
            isQueryParam: true,
            isNamed: true,
            isNullable: true,
          ),
          FacetdParamSpec(
            name: 'enabled',
            extractedName: 'enabled',
            typeName: 'bool',
            isQueryParam: true,
            isNamed: true,
            defaultValueCode: 'true',
          ),
          FacetdParamSpec(
            name: 'optFlag',
            extractedName: 'optFlag',
            typeName: 'bool?',
            isQueryParam: true,
            isNamed: true,
            isNullable: true,
          ),
          FacetdParamSpec(
            name: 'tag',
            extractedName: 'tag',
            typeName: 'String?',
            isQueryParam: true,
            isNamed: true,
            isNullable: true,
          ),
          FacetdParamSpec(
            name: 'sort',
            extractedName: 'sort',
            typeName: 'String',
            isQueryParam: true,
            isNamed: true,
            defaultValueCode: "'asc'",
          ),
        ],
      );
      final source = emitter.emit(
        className: 'TypedModule',
        mfeId: 'typed',
        routes: const [typedRoute],
        hasOnRegisterHook: false,
      );
      final buildersSection = source.substring(
        source.indexOf(
          'late final Map<String, MicroRouteBuilder> builders = {',
        ),
        source.indexOf('void registerOnBus('),
      );
      expect(
        buildersSection,
        contains(
          "final count = (raw0 is int ? raw0 : int.tryParse('\$raw0')) ?? 0;",
        ),
      );
      expect(
        buildersSection,
        contains(
          "final limit = (raw1 is int ? raw1 : int.tryParse('\$raw1')) ?? 20;",
        ),
      );
      expect(
        buildersSection,
        contains("final page = raw2 is int ? raw2 : int.tryParse('\$raw2');"),
      );
      expect(
        buildersSection,
        contains(
          "final ratio = (raw3 is double ? raw3 : double.tryParse('\$raw3')) ?? 1.5;",
        ),
      );
      expect(
        buildersSection,
        contains(
          "final optRatio = raw4 is double ? raw4 : double.tryParse('\$raw4');",
        ),
      );
      expect(
        buildersSection,
        contains(
          "final enabled = (raw5 is bool ? raw5 : switch (raw5?.toString().toLowerCase()) { 'true' => true, 'false' => false, _ => null }) ?? true;",
        ),
      );
      expect(
        buildersSection,
        contains(
          "final optFlag = raw6 is bool ? raw6 : switch (raw6?.toString().toLowerCase()) { 'true' => true, 'false' => false, _ => null };",
        ),
      );
      expect(buildersSection, contains('final tag = raw7?.toString();'));
      expect(
        buildersSection,
        contains("final sort = raw8?.toString() ?? 'asc';"),
      );
    });

    test('omits the hook call when the module has no onRegister', () {
      final source = emitter.emit(
        className: 'Plain',
        mfeId: 'plain',
        routes: const [listRoute],
        hasOnRegisterHook: false,
      );
      expect(source, isNot(contains('Plain.onRegister(bus);')));
      expect(
        source,
        contains(
          'No `static void onRegister(MicroContractBus bus)` hook declared on Plain.',
        ),
      );
    });

    test('passes scope to onRegister when onRegisterTakesScope is true', () {
      final scoped = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [listRoute],
        hasOnRegisterHook: true,
        onRegisterTakesScope: true,
      );
      expect(scoped, contains('CatalogModule.onRegister(bus, scope);'));

      final legacy = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [listRoute],
        hasOnRegisterHook: true,
        onRegisterTakesScope: false,
      );
      expect(legacy, contains('CatalogModule.onRegister(bus);'));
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
      expect(
        plain,
        contains('static const Map<String, String> contractRequirements = {};'),
      );
    });

    test(
      'wraps every mounted route in MicroBoundary with a per-route child scope',
      () {
        final source = emitAll();
        final boundaries = 'MicroBoundary('.allMatches(source).length;
        final childScopes = 'scope: scope.createChildScope(),'
            .allMatches(source)
            .length;
        // 4 routes in builders + 4 routes in buildPage
        expect(boundaries, 8);
        expect(childScopes, 8);
        expect(source, isNot(contains('scope: scope,')));
        // Fault reports identify their MFE and route pattern.
        expect('mfeId: mfeId,'.allMatches(source).length, 8);
        expect(source, contains("routeName: '/catalog/product/:productId',"));
      },
    );

    test(
      'MicroTransition.native emits MicroTransition.native in buildPage',
      () {
        final source = emitter.emit(
          className: 'CheckoutModule',
          mfeId: 'checkout',
          routes: const [nativeRoute],
          hasOnRegisterHook: false,
        );
        expect(source, contains('transition: MicroTransition.native,'));
        expect(source, isNot(contains('PageRouteBuilder')));
        expect(source, isNot(contains('MaterialPageRoute')));
        expect(
          source,
          contains(
            "CheckoutModule.checkoutPage(context, cartId, fault: fault)",
          ),
        );
        expect(
          source,
          contains("final cartId = match0.namedGroup('cartId') ?? '';"),
        );
        expect(
          source,
          contains(
            "final fault = (uri.queryParameters['fault'] ?? '').toLowerCase() == 'true';",
          ),
        );
      },
    );

    test('MicroTransition.fade emits MicroTransition.fade in buildPage', () {
      final source = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [listRoute],
        hasOnRegisterHook: false,
      );
      expect(source, contains('transition: MicroTransition.fade,'));
      expect(source, isNot(contains('PageRouteBuilder')));
      expect(source, isNot(contains('MaterialPageRoute')));
    });

    test('MicroTransition.modal emits MicroTransition.modal in buildPage', () {
      final source = emitter.emit(
        className: 'CatalogModule',
        mfeId: 'catalog',
        routes: const [detailRoute],
        hasOnRegisterHook: false,
      );
      expect(source, contains('transition: MicroTransition.modal,'));
      expect(
        source,
        contains("final productId = match0.namedGroup('productId') ?? '';"),
      );
      expect(source, contains('CatalogModule.productPage(context, productId)'));
    });

    test('MicroTransition.none emits MicroTransition.none in buildPage', () {
      final source = emitter.emit(
        className: 'Splash',
        mfeId: 'splash',
        routes: const [instantRoute],
        hasOnRegisterHook: false,
      );
      expect(source, contains('transition: MicroTransition.none,'));
      // Instance route methods are invoked on a fresh module instance.
      expect(source, contains('Splash().splash()'));
    });

    test('buildPage emits a transition-aware MicroPage per route', () {
      final source = emitAll();
      final buildPage = source.substring(
        source.indexOf('Page<Object?>? buildPage('),
      );

      expect(buildPage, contains('LocalKey? key,'));
      expect(buildPage, contains('String? restorationId,'));
      expect(buildPage, isNot(contains('RegExp(')));
      for (var i = 0; i < 4; i++) {
        expect(
          buildPage,
          contains('final match$i = _routeRegex$i.firstMatch(normalizedPath);'),
        );
      }
      expect('return MicroPage<Object?>('.allMatches(buildPage).length, 4);
      for (final transition in MicroTransition.values) {
        expect(
          buildPage,
          contains('transition: MicroTransition.${transition.name},'),
        );
      }
      expect(
        buildPage,
        contains("restorationId: restorationId ?? 'catalog:\$name',"),
      );
      expect(buildPage, contains('arguments: settings.arguments,'));
      // Path params are extracted in buildPage.
      expect(
        buildPage,
        contains("final productId = match1.namedGroup('productId') ?? '';"),
      );
      expect(
        buildPage,
        contains('CatalogModule.productPage(context, productId)'),
      );
      // INV-05: every page wraps its route in a fresh child-scoped boundary.
      expect('MicroBoundary('.allMatches(buildPage).length, 4);
      expect(
        'scope: scope.createChildScope(),'.allMatches(buildPage).length,
        4,
      );
    });

    test('empty routes list emits no _routeRegex fields', () {
      final source = emitter.emit(
        className: 'EmptyModule',
        mfeId: 'empty',
        routes: const [],
        hasOnRegisterHook: false,
      );
      expect(source, isNot(contains('_routeRegex')));
      final buildPage = source.substring(
        source.indexOf('Page<Object?>? buildPage('),
      );
      expect(buildPage, isNot(contains('RegExp(')));
    });

    test(
      'pathToRegex handles literals, params, optional and catch-all segments',
      () {
        expect(emitter.pathToRegex(listRoute), r'^/catalog/?$');
        expect(
          emitter.pathToRegex(detailRoute),
          r'^/catalog/product/(?<productId>[^/?#]+)/?$',
        );

        const optional = FacetdRouteSpec(
          methodName: 'm',
          isStatic: true,
          path: '/orders/:id?',
          parameters: [
            FacetdParamSpec(
              name: 'id',
              extractedName: 'id',
              typeName: 'int?',
              isPathParam: true,
              segmentPattern: r'-?\d+',
            ),
          ],
        );
        expect(emitter.pathToRegex(optional), r'^/orders(?:/(?<id>-?\d+))?/?$');

        const catchAll = FacetdRouteSpec(
          methodName: 'm',
          isStatic: true,
          path: '/docs/*rest',
        );
        expect(emitter.pathToRegex(catchAll), r'^/docs/(?<rest>.*)/?$');
      },
    );

    test('typed path params are parsed with fallbacks', () {
      const typed = FacetdRouteSpec(
        methodName: 'page',
        isStatic: true,
        path: '/p/:count/:ratio/:flag',
        parameters: [
          FacetdParamSpec(
            name: 'count',
            extractedName: 'count',
            typeName: 'int',
            isPathParam: true,
            segmentPattern: r'-?\d+',
          ),
          FacetdParamSpec(
            name: 'ratio',
            extractedName: 'ratio',
            typeName: 'double?',
            isPathParam: true,
            isNullable: true,
          ),
          FacetdParamSpec(
            name: 'flag',
            extractedName: 'flag',
            typeName: 'bool',
            isPathParam: true,
            defaultValueCode: 'true',
          ),
        ],
      );
      final source = emitter.emit(
        className: 'T',
        mfeId: 't',
        routes: const [typed],
        hasOnRegisterHook: false,
      );
      expect(
        source,
        contains(
          "final count = int.tryParse(match0.namedGroup('count') ?? '') ?? 0;",
        ),
      );
      expect(
        source,
        contains(
          "final ratio = double.tryParse(match0.namedGroup('ratio') ?? '');",
        ),
      );
      expect(
        source,
        contains(
          "final flag = (match0.namedGroup('flag') == null ? true : match0.namedGroup('flag')!.toLowerCase() == 'true');",
        ),
      );
    });

    test('inferSegmentPattern and demoPath helpers', () {
      expect(
        FacetdFederationEmitter.inferSegmentPattern('int', false),
        r'-?\d+',
      );
      expect(
        FacetdFederationEmitter.inferSegmentPattern('double', false),
        r'-?\d+(?:\.\d+)?',
      );
      expect(
        FacetdFederationEmitter.inferSegmentPattern('bool', false),
        'true|false',
      );
      expect(
        FacetdFederationEmitter.inferSegmentPattern('String', false),
        '[^/?#]+',
      );
      expect(FacetdFederationEmitter.inferSegmentPattern('String', true), '.*');
      expect(
        FacetdFederationEmitter.demoPath('/catalog/product/:productId'),
        '/catalog/product/demo-productId',
      );
      expect(
        FacetdFederationEmitter.demoPath('/orders/:id?'),
        '/orders/demo-id',
      );
      expect(
        FacetdFederationEmitter.demoPath('/docs/*rest'),
        '/docs/demo-rest',
      );
      expect(FacetdFederationEmitter.demoPath('/catalog'), '/catalog');
    });

    test('emits FacetdFlutterViewHost and delegates to sourceClassName for controller routes', () {
      const controllerRoute = FacetdRouteSpec(
        methodName: 'tasksPage',
        isStatic: true,
        path: '/tasks/:boardId',
        isViewController: true,
        parameters: [
          FacetdParamSpec(
            name: 'viewContext',
            extractedName: 'viewContext',
            typeName: 'FacetdViewContext',
            isContext: true,
          ),
          FacetdParamSpec(
            name: 'boardId',
            extractedName: 'boardId',
            typeName: 'String',
            isPathParam: true,
            segmentPattern: '[^/?#]+',
          ),
        ],
      );
      final source = emitter.emit(
        className: 'LaunchpadTasksModule',
        sourceClassName: 'LaunchpadTasksFeature',
        mfeId: 'launchpad_tasks',
        routes: const [controllerRoute],
        hasOnRegisterHook: true,
        onRegisterTakesScope: true,
      );

      expect(
        source,
        contains(
          'class \$LaunchpadTasksModuleFederation implements MicroAppModule',
        ),
      );
      expect(source, contains('LaunchpadTasksFeature.onRegister(bus, scope);'));
      expect(source, contains('FacetdFlutterViewHost('));
      expect(source, contains('params: params,'));
      expect(
        source,
        contains(
          "params: <String, Object?>{...uri.queryParameters, 'boardId': boardId},",
        ),
      );
      expect(
        source,
        contains(
          'controllerFactory: (viewContext) => LaunchpadTasksFeature.tasksPage(viewContext, boardId),',
        ),
      );
    });
  });
}
