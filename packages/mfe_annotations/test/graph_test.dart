import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:test/test.dart';

void main() {
  group('MicroNodeSpec hierarchy', () {
    test('PageNodeSpec is const-constructible and exhaustive', () {
      const MicroNodeSpec node = PageNodeSpec(
        id: 'catalog.product',
        segments: [
          LiteralSegment('catalog'),
          LiteralSegment('product'),
          ParamSegment('productId', type: ParamType.string),
        ],
        transition: MicroTransition.fade,
      );
      expect(node.id, 'catalog.product');
      expect(
        node,
        isA<PageNodeSpec>()
            .having((p) => p.segments.length, 'segments', 3)
            .having((p) => p.transition, 'transition', MicroTransition.fade),
      );

      // Exhaustive switch over the sealed supertype (INV-03).
      final label = switch (node) {
        PageNodeSpec() => 'page',
        MountNodeSpec() => 'mount',
        RedirectNodeSpec() => 'redirect',
        GroupNodeSpec() => 'group',
      };
      expect(label, 'page');
    });

    test('GroupNodeSpec supports zero segments', () {
      const group = GroupNodeSpec(
        id: 'catalog.root',
        requiredCaps: {'view_catalog'},
      );
      expect(group.segments, isEmpty);
      expect(group.requiredCaps, {'view_catalog'});
    });

    test('MfeGraphDescriptor accepts Set<Type> intents and moduleUri', () {
      const desc = MfeGraphDescriptor(
        mfeId: 'catalog',
        moduleUri: 'package:catalog_mfe/catalog_module.dart',
        intents: {MicroIntent, MicroResult}, // type literals
        nodes: [
          PageNodeSpec(
            id: 'catalog.home',
            segments: [LiteralSegment('catalog')],
          ),
        ],
      );
      expect(desc.moduleUri, contains('catalog_module'));
      expect(desc.intents, isNotEmpty);
    });
  });

  group('validate', () {
    test('detects IdClash within a descriptor', () {
      const desc = MfeGraphDescriptor(
        mfeId: 'test',
        moduleUri: 'package:test/mod.dart',
        nodes: [
          PageNodeSpec(id: 'dup', segments: [LiteralSegment('a')]),
          PageNodeSpec(id: 'dup', segments: [LiteralSegment('b')]),
        ],
      );
      final result = validate([desc]);
      expect(result.errors, hasLength(1));
      expect(result.errors.first, isA<IdClash>());
      expect(result.isClean, isFalse);
    });

    test('warns on ChildlessGroup', () {
      const desc = MfeGraphDescriptor(
        mfeId: 'test',
        moduleUri: 'package:test/mod.dart',
        nodes: [
          GroupNodeSpec(id: 'empty'),
        ],
      );
      final result = validate([desc]);
      expect(result.errors, isEmpty);
      expect(result.warnings, hasLength(1));
      expect(result.warnings.first, isA<ChildlessGroup>());
    });
  });

  group('NodeKey & MatchResult', () {
    test('NodeKey equality is mount-instance aware', () {
      const a = NodeKey('/host', 'catalog.product');
      const b = NodeKey('/host', 'catalog.product');
      const c = NodeKey('/other', 'catalog.product');
      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });

    test('match returns NoMatch until iterative matcher lands', () {
      final result = match(const [], Uri.parse('/catalog'));
      expect(result, isA<NoMatch>());
    });
  });
}
