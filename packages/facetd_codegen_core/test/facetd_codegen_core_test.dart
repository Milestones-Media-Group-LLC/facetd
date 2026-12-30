import 'package:build/build.dart';
import 'package:facetd_codegen_core/facetd_codegen_core.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:source_gen/source_gen.dart';
import 'package:test/test.dart';

void main() {
  group('shared federation helpers', () {
    test('inferSegmentPattern and demoPath produce expected patterns', () {
      expect(inferSegmentPattern('int', false), r'-?\d+');
      expect(inferSegmentPattern('double', false), r'-?\d+(?:\.\d+)?');
      expect(inferSegmentPattern('bool', false), 'true|false');
      expect(inferSegmentPattern('String', false), '[^/?#]+');
      expect(inferSegmentPattern('String', true), '.*');
      expect(
        demoPath('/catalog/product/:productId'),
        '/catalog/product/demo-productId',
      );
      expect(demoPath('/orders/:id?'), '/orders/demo-id');
      expect(demoPath('/docs/*rest'), '/docs/demo-rest');
    });

    test(
      'coerceRouteParam handles int, double, bool, String, and custom types',
      () {
        expect(
          coerceRouteParam(
            const FacetdParamSpec(
              name: 'count',
              extractedName: 'count',
              typeName: 'int',
            ),
            'raw0',
          ),
          "(raw0 is int ? raw0 : int.tryParse('\$raw0')) ?? 0",
        );
        expect(
          coerceRouteParam(
            const FacetdParamSpec(
              name: 'page',
              extractedName: 'page',
              typeName: 'int?',
              isNullable: true,
            ),
            'raw0',
          ),
          "raw0 is int ? raw0 : int.tryParse('\$raw0')",
        );
        expect(
          coerceRouteParam(
            const FacetdParamSpec(
              name: 'ratio',
              extractedName: 'ratio',
              typeName: 'double',
              defaultValueCode: '1.5',
            ),
            'raw0',
          ),
          "(raw0 is double ? raw0 : double.tryParse('\$raw0')) ?? 1.5",
        );
        expect(
          coerceRouteParam(
            const FacetdParamSpec(
              name: 'enabled',
              extractedName: 'enabled',
              typeName: 'bool',
            ),
            'raw0',
          ),
          "(raw0 is bool ? raw0 : switch (raw0?.toString().toLowerCase()) { 'true' => true, 'false' => false, _ => null }) ?? false",
        );
        expect(
          coerceRouteParam(
            const FacetdParamSpec(
              name: 'tag',
              extractedName: 'tag',
              typeName: 'String?',
              isNullable: true,
            ),
            'raw0',
          ),
          'raw0?.toString()',
        );
      },
    );

    test(
      'writeBuilderParamExtraction and routeCallExpression emit expected Dart',
      () {
        const route = FacetdRouteSpec(
          methodName: 'detail',
          isStatic: true,
          path: '/items/:id',
          parameters: [
            FacetdParamSpec.context(),
            FacetdParamSpec(
              name: 'id',
              extractedName: 'id',
              typeName: 'String',
              isPathParam: true,
            ),
            FacetdParamSpec(
              name: 'verbose',
              extractedName: 'verbose',
              typeName: 'bool',
              isQueryParam: true,
              isNamed: true,
              defaultValueCode: 'false',
            ),
          ],
        );
        final buffer = StringBuffer();
        writeBuilderParamExtraction(buffer, route);
        expect(buffer.toString(), contains("final raw0 = params['id'];"));
        expect(
          buffer.toString(),
          contains("final id = raw0?.toString() ?? '';"),
        );
        expect(buffer.toString(), contains("final raw1 = params['verbose'];"));
        expect(
          routeCallExpression('ItemsModule', route),
          'ItemsModule.detail(context, id, verbose: verbose)',
        );
        expect(
          routeCallExpression('ItemsModule', route, contextVar: 'viewContext'),
          'ItemsModule.detail(viewContext, id, verbose: verbose)',
        );
      },
    );
  });

  group('FacetdDescriptorEmitter', () {
    test('emits scanner-literal descriptor with sorted intent imports', () {
      const emitter = FacetdDescriptorEmitter();
      const model = FacetdModuleModel(
        className: 'CatalogModule',
        mfeId: 'catalog',
        moduleUri: 'package:catalog_mfe/catalog_module.dart',
        requires: {'catalog': '^1.0.0'},
        intents: [
          FacetdIntentSpec(
            name: 'BrowseCatalogIntent',
            importUri: 'package:catalog_contract/catalog_contract.dart',
          ),
        ],
        routes: [
          FacetdRouteSpec(
            methodName: 'list',
            isStatic: true,
            path: '/catalog',
            transition: MicroTransition.fade,
          ),
        ],
        hasOnRegisterHook: true,
      );
      final source = emitter.emit(model);
      expect(
        source,
        contains('const FacetdGraphDescriptor catalogDescriptor = '),
      );
      expect(
        source,
        contains("import 'package:catalog_contract/catalog_contract.dart';"),
      );
    });
  });

  group('emitTargetHostLibrary and serialization helpers', () {
    const customConfig = HostEmitConfig(
      headerPrefix: 'Generated custom host composition',
      runtimeImports: ['package:custom_runtime/custom_runtime.dart'],
      generatedClassSuffix: 'CustomMicroApp',
      appTypeName: 'CustomMicroApp',
      routeBuilderTypeName: 'CustomRouteBuilder',
      routeGuardTypeName: 'CustomRouteGuard',
      grantControllerTypeName: 'CustomGrantController',
      registryTypeName: 'CustomFederationRegistry',
      warmUpFunctionName: 'warmUpCustomFederatedLibraries',
    );

    test('emits target-configured host composition and serializes nodes', () {
      final source = emitTargetHostLibrary(
        const HostProgram(
          className: 'DemoHost',
          libraryUri: 'package:demo_host/app.dart',
          hostNodes: [PageNodeSpec(id: 'home', segments: [])],
        ),
        customConfig,
        onWarning: (_) {},
      );
      expect(
        source,
        contains('// Generated custom host composition for DemoHost.'),
      );
      expect(
        source,
        contains("import 'package:custom_runtime/custom_runtime.dart';"),
      );
      expect(source, contains('class \$DemoHostCustomMicroApp'));
      expect(source, contains('CustomMicroApp('));
      expect(source, contains('Future<void> warmUpCustomFederatedLibraries()'));
    });

    test(
      'reports validation warnings via log.warning when onWarning is omitted',
      () {
        final records = <String>[];
        final sub = log.onRecord.listen((record) {
          if (record.level.name == 'WARNING') {
            records.add(record.message);
          }
        });
        addTearDown(sub.cancel);

        final source = emitTargetHostLibrary(
          const HostProgram(
            className: 'WarnHost',
            libraryUri: 'package:warn_host/app.dart',
            hostNodes: [
              PageNodeSpec(id: 'home', segments: []),
              GroupNodeSpec(id: 'emptyGroup', parent: 'home'),
            ],
          ),
          customConfig,
        );

        expect(source, contains('class \$WarnHostCustomMicroApp'));
        expect(records, contains('ChildlessGroup(emptyGroup)'));
      },
    );

    test('quoteHostLiteral rejects quotes and escapes', () {
      expect(quoteHostLiteral('safe'), "'safe'");
      expect(
        () => quoteHostLiteral("bad'quote"),
        throwsA(isA<InvalidGenerationSourceError>()),
      );
      expect(
        () => quoteHostLiteral(r'bad$interp'),
        throwsA(isA<InvalidGenerationSourceError>()),
      );
    });

    test('mountId sanitizes non-identifier characters', () {
      expect(mountId(0, 'catalog.page'), 'mount_0_catalog_page');
    });
  });
}
