import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_codegen/facetd_codegen.dart';
import 'package:facetd_lints/facetd_lints.dart';
import 'package:source_gen/source_gen.dart';
import 'package:test/test.dart';

Matcher get throwsInvalidSource => throwsA(
  isA<InvalidGenerationSourceError>().having(
    (e) => e.todo,
    'todo',
    isNotEmpty,
  ),
);

void main() {
  const emitter = FacetdDescriptorEmitter();

  const catalog = FacetdRouteSpec(
    methodName: 'catalogPage',
    isStatic: true,
    path: '/catalog',
    transition: MicroTransition.fade,
    parameters: [FacetdParamSpec.context()],
  );
  const product = FacetdRouteSpec(
    methodName: 'productPage',
    isStatic: true,
    path: '/catalog/product/:productId',
    transition: MicroTransition.modal,
    parentId: 'catalogPage',
    parameters: [
      FacetdParamSpec.context(),
      FacetdParamSpec(
        name: 'productId',
        extractedName: 'productId',
        typeName: 'String',
        isPathParam: true,
      ),
    ],
  );
  const counted = FacetdRouteSpec(
    methodName: 'countPage',
    isStatic: true,
    path: '/n/:count/:id',
    parameters: [
      FacetdParamSpec(
        name: 'count',
        extractedName: 'count',
        typeName: 'int?',
        isPathParam: true,
      ),
      FacetdParamSpec(
        name: 'id',
        extractedName: 'id',
        typeName: 'Uuid',
        isPathParam: true,
      ),
    ],
  );

  FacetdModuleModel model({
    String mfeId = 'catalog',
    String moduleUri = 'package:catalog_mfe/catalog_module.dart',
    Map<String, String> requires = const {'checkout': '^1.0.0'},
    List<FacetdIntentSpec> intents = const [
      FacetdIntentSpec(
        name: 'InspectProductIntent',
        importUri: 'package:catalog_contract/catalog_contract.dart',
      ),
      FacetdIntentSpec(
        name: 'BrowseCatalogIntent',
        importUri: 'package:catalog_contract/catalog_contract.dart',
      ),
    ],
    List<FacetdRouteSpec> routes = const [catalog, product],
  }) {
    return FacetdModuleModel(
      className: 'CatalogModule',
      mfeId: mfeId,
      moduleUri: moduleUri,
      requires: requires,
      intents: intents,
      routes: routes,
      hasOnRegisterHook: true,
    );
  }

  group('FacetdDescriptorEmitter', () {
    test('descriptorName is the mfe id plus Descriptor', () {
      expect(
        FacetdDescriptorEmitter.descriptorName('catalog'),
        'catalogDescriptor',
      );
      expect(
        () => FacetdDescriptorEmitter.descriptorName('not-an-id'),
        throwsInvalidSource,
      );
    });

    test('emits one scanner-literal descriptor and round-trips it', () {
      final source = emitter.emit(model());
      expect(
        source,
        contains('const FacetdGraphDescriptor catalogDescriptor = '),
      );
      expect(source, isNot(contains('part ')));
      expect(source, isNot(contains(r'$')));

      final surface = GraphDescriptorSurface.fromSources([source]);
      expect(surface.problems, isEmpty);
      expect(surface.variableName, 'catalogDescriptor');
      expect(surface.mfeId, 'catalog');
      expect(surface.moduleUri, 'package:catalog_mfe/catalog_module.dart');
      expect(surface.requires, {'checkout': '^1.0.0'});
      expect(surface.intents, ['InspectProductIntent', 'BrowseCatalogIntent']);
      expect(surface.defaultPolicy, isNull);
      expect(surface.imports, [
        'package:facetd_core/facetd_core.dart',
        'package:catalog_contract/catalog_contract.dart',
      ]);
      expect(surface.imports, isNot(contains(surface.moduleUri)));

      expect(surface.nodes, hasLength(2));
      final root = surface.nodes[0];
      expect(root.kind, 'page');
      expect(root.id, 'catalogPage');
      expect(root.parent, isNull);
      expect(root.transition, 'fade');
      expect(root.requiredCaps, isEmpty);
      expect(root.segments, hasLength(1));
      expect(root.segments.single.isParam, isFalse);
      expect(root.segments.single.value, 'catalog');

      final child = surface.nodes[1];
      expect(child.id, 'productPage');
      expect(child.parent, 'catalogPage');
      expect(child.transition, 'modal');
      expect(child.requiredCaps, isEmpty);
      expect(child.segments.map((segment) => segment.value), [
        'product',
        'productId',
      ]);
      expect(child.segments[0].isParam, isFalse);
      expect(child.segments[1].isParam, isTrue);
      expect(child.segments[1].paramType, 'string');
    });

    test('child segments are the suffix after the parent path', () {
      final segments = emitter.segmentsFor(product, const [catalog, product]);
      expect(segments.map((segment) => segment.value), [
        'product',
        'productId',
      ]);
    });

    test('integer and uuid params name ParamType; string omits it', () {
      final surface = GraphDescriptorSurface.fromSources([
        emitter.emit(
          model(
            mfeId: 'counted',
            moduleUri: 'package:counted_mfe/counted_module.dart',
            requires: const {},
            intents: const [],
            routes: const [counted],
          ),
        ),
      ]);
      expect(surface.problems, isEmpty);
      expect(surface.imports, ['package:facetd_core/facetd_core.dart']);
      expect(surface.intents, isEmpty);
      expect(surface.requires, isEmpty);
      final segments = surface.nodes.single.segments;
      expect(segments[1].paramType, 'integer');
      expect(segments[2].paramType, 'uuid');
      expect(
        emitter.descriptorExpression(
          model(
            mfeId: 'counted',
            moduleUri: 'package:counted_mfe/counted_module.dart',
            requires: const {},
            intents: const [],
            routes: const [counted],
          ),
        ),
        contains("ParamSegment('count', type: ParamType.integer)"),
      );
      expect(
        emitter.descriptorExpression(model()),
        contains("ParamSegment('productId')"),
      );
      expect(
        emitter.descriptorExpression(model()),
        isNot(contains('ParamType.string')),
      );
    });

    test('optional and catch-all segments are rejected', () {
      const optional = FacetdRouteSpec(
        methodName: 'orders',
        isStatic: true,
        path: '/orders/:id?',
      );
      const catchAll = FacetdRouteSpec(
        methodName: 'docs',
        isStatic: true,
        path: '/docs/*rest',
      );
      expect(
        () => emitter.segmentsFor(optional, const [optional]),
        throwsInvalidSource,
      );
      expect(
        () => emitter.segmentsFor(catchAll, const [catchAll]),
        throwsInvalidSource,
      );
    });

    test('a child path must extend its parent', () {
      const stray = FacetdRouteSpec(
        methodName: 'other',
        isStatic: true,
        path: '/other',
        parentId: 'catalogPage',
      );
      expect(
        () => emitter.segmentsFor(stray, const [catalog, stray]),
        throwsInvalidSource,
      );
      expect(
        () => emitter.segmentsFor(product, const [product]),
        throwsInvalidSource,
      );
    });

    test('quotes and interpolation characters are rejected', () {
      expect(
        () => emitter.emit(model(moduleUri: "package:catalog_mfe/it's.dart")),
        throwsInvalidSource,
      );
      expect(
        () => emitter.segmentsFor(
          const FacetdRouteSpec(
            methodName: 'bad',
            isStatic: true,
            path: '/catalog/\$id',
          ),
          const [
            FacetdRouteSpec(
              methodName: 'bad',
              isStatic: true,
              path: '/catalog/\$id',
            ),
          ],
        ),
        throwsInvalidSource,
      );
    });

    test('emits requiredCaps cleanly on PageNodeSpec and round-trips through GraphDescriptorSurface', () {
      const guarded = FacetdRouteSpec(
        methodName: 'adminPage',
        isStatic: true,
        path: '/admin',
        requiredCaps: {'z_audit', 'admin'},
      );
      final source = emitter.emit(model(routes: const [guarded]));
      expect(source, contains("requiredCaps: {'admin', 'z_audit'}"));

      final surface = GraphDescriptorSurface.fromSources([source]);
      expect(surface.problems, isEmpty);
      expect(surface.nodes.single.requiredCaps, ['admin', 'z_audit']);
    });
  });
}
