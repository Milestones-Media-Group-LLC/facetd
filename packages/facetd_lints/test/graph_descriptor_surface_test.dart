import 'dart:io';

import 'package:facetd_lints/facetd_lints.dart';
import 'package:test/test.dart';

void main() {
  group('GraphDescriptorSurface', () {
    test('isDescriptorPath opts in only *.descriptor.g.dart', () {
      expect(
        GraphDescriptorSurface.isDescriptorPath(
          'features/catalog_mfe/lib/catalog_module.descriptor.g.dart',
        ),
        isTrue,
      );
      expect(
        GraphDescriptorSurface.isDescriptorPath(
          r'features\catalog_mfe\lib\catalog_module.descriptor.g.dart',
        ),
        isTrue,
      );
      expect(
        GraphDescriptorSurface.isDescriptorPath(
          'features/catalog_mfe/lib/catalog_module.mfe.g.dart',
        ),
        isFalse,
      );
      expect(
        GraphDescriptorSurface.isDescriptorPath(
          'features/catalog_mfe/lib/catalog_module.sandbox.g.dart',
        ),
        isFalse,
      );
      expect(
        GraphDescriptorSurface.isDescriptorPath(
          'features/catalog_mfe/lib/catalog_module.dart',
        ),
        isFalse,
      );
    });

    test('extract ignores other generated dart', () {
      final root = Directory.systemTemp.createTempSync('descriptor-surface');
      addTearDown(() => root.deleteSync(recursive: true));
      final lib = Directory('${root.path}/lib')..createSync();
      File('${lib.path}/catalog_module.mfe.g.dart').writeAsStringSync('''
class \$CatalogModuleFederation {}
''');
      File('${lib.path}/catalog_module.descriptor.g.dart').writeAsStringSync('''
import 'package:facetd_annotations/facetd_annotations.dart';

const FacetdGraphDescriptor catalogDescriptor = FacetdGraphDescriptor(
  mfeId: 'catalog',
  moduleUri: 'package:catalog_mfe/catalog_module.dart',
  requires: {},
  intents: {},
  nodes: [],
);
''');

      final surface = GraphDescriptorSurface.extract(root);
      expect(surface.problems, isEmpty);
      expect(surface.variableName, 'catalogDescriptor');
      expect(surface.mfeId, 'catalog');
    });

    test('parses implicit and explicit const node constructors', () {
      const implicit = '''
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:checkout_contract/checkout_contract.dart';

const FacetdGraphDescriptor sampleDescriptor = FacetdGraphDescriptor(
  mfeId: 'sample',
  moduleUri: 'package:sample_mfe/sample_module.dart',
  requires: {'checkout': '^1.0.0'},
  intents: {StartCheckoutIntent},
  nodes: [
    PageNodeSpec(
      id: 'home',
      segments: [LiteralSegment('home')],
      transition: MicroTransition.fade,
    ),
    MountNodeSpec(id: 'toCheckout', parent: 'home', addressId: 'checkout.cart'),
    RedirectNodeSpec(
      id: 'old',
      segments: [LiteralSegment('old')],
      toNodeId: 'home',
    ),
    GroupNodeSpec(
      id: 'group',
      segments: [ParamSegment('n', type: ParamType.integer)],
    ),
  ],
);
''';
      const explicit = '''
const FacetdGraphDescriptor sampleDescriptor = const FacetdGraphDescriptor(
  mfeId: 'sample',
  moduleUri: 'package:sample_mfe/sample_module.dart',
  requires: {},
  intents: {},
  nodes: [
    const PageNodeSpec(
      id: 'home',
      segments: const [const LiteralSegment('home')],
      transition: MicroTransition.native,
    ),
  ],
);
''';

      final implicitSurface = GraphDescriptorSurface.fromSources([implicit]);
      expect(implicitSurface.problems, isEmpty);
      expect(implicitSurface.imports, [
        'package:facetd_annotations/facetd_annotations.dart',
        'package:checkout_contract/checkout_contract.dart',
      ]);
      expect(implicitSurface.requires, {'checkout': '^1.0.0'});
      expect(implicitSurface.intents, ['StartCheckoutIntent']);
      expect(implicitSurface.nodes.map((node) => node.kind), [
        'page',
        'mount',
        'redirect',
        'group',
      ]);
      expect(implicitSurface.nodes[1].addressId, 'checkout.cart');
      expect(implicitSurface.nodes[1].parent, 'home');
      expect(implicitSurface.nodes[2].toNodeId, 'home');
      expect(implicitSurface.nodes[3].segments.single.paramType, 'integer');
      expect(implicitSurface.nodes[0].requiredCaps, isEmpty);

      final explicitSurface = GraphDescriptorSurface.fromSources([explicit]);
      expect(explicitSurface.problems, isEmpty);
      expect(explicitSurface.nodes.single.id, 'home');
      expect(explicitSurface.nodes.single.transition, 'native');
      expect(explicitSurface.nodes.single.segments.single.value, 'home');
    });

    test('reports interpolation, adjacent strings and bare references', () {
      const source = '''
const mfeId = 'sample';

const FacetdGraphDescriptor sampleDescriptor = FacetdGraphDescriptor(
  mfeId: mfeId,
  moduleUri: 'package:' 'sample_mfe/sample_module.dart',
  requires: {'checkout': '\${name}'},
  intents: {},
  nodes: [],
);
''';
      final surface = GraphDescriptorSurface.fromSources([source]);
      expect(surface.problems, contains('mfeId is a bare reference.'));
      expect(surface.problems, contains('moduleUri uses adjacent strings.'));
      expect(
        surface.problems,
        contains('requires value uses string interpolation.'),
      );
      expect(
        surface.problems,
        contains("Extra top-level 'mfeId' is not an FacetdGraphDescriptor."),
      );
    });

    test('parses maskCaps and deniedCaps on MountNodeSpec cleanly', () {
      const source = '''
import 'package:facetd_annotations/facetd_annotations.dart';

const FacetdGraphDescriptor sampleDescriptor = FacetdGraphDescriptor(
  mfeId: 'sample',
  moduleUri: 'package:sample_mfe/sample_module.dart',
  nodes: [
    MountNodeSpec(
      id: 'toCheckout',
      parent: 'home',
      addressId: 'checkout.cart',
      maskCaps: {'beta', 'write'},
      deniedCaps: {'admin'},
    ),
  ],
);
''';
      final surface = GraphDescriptorSurface.fromSources([source]);
      expect(surface.problems, isEmpty);
      expect(surface.nodes, hasLength(1));
      expect(surface.nodes.single.kind, 'mount');
      expect(surface.nodes.single.maskCaps, ['beta', 'write']);
      expect(surface.nodes.single.deniedCaps, ['admin']);
    });
  });
}
