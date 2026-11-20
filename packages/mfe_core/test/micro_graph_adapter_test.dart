import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';

class _IdleModule extends MicroAppModule {
  @override
  void registerOnBus(MicroContractBus bus) {}
}

MfeManifest _manifest(
  String id,
  List<String> prefixes, {
  Set<Type> intents = const {},
  Map<String, String> requires = const {},
}) {
  return MfeManifest(
    id: id,
    routePrefixes: prefixes,
    loadLibrary: () async {},
    builder: (_) => _IdleModule(),
    intents: intents,
    requires: requires,
  );
}

void main() {
  group('descriptorsFromManifests', () {
    test('one literal page per prefix, empty caps, copied metadata', () {
      final manifests = [
        _manifest(
          'catalog',
          const ['/catalog', '/'],
          intents: {int},
          requires: const {'catalog': '^1.0.0'},
        ),
      ];

      final descriptors = descriptorsFromManifests(manifests);

      expect(descriptors, hasLength(1));
      expect(descriptors.single.mfeId, 'catalog');
      expect(descriptors.single.moduleUri, 'manifest://catalog');
      expect(descriptors.single.intents, {int});
      expect(descriptors.single.requires, {'catalog': '^1.0.0'});
      expect(descriptors.single.nodes, hasLength(2));
      final catalog = descriptors.single.nodes[0] as PageNodeSpec;
      final root = descriptors.single.nodes[1] as PageNodeSpec;
      expect(catalog.segments, [const LiteralSegment('catalog')]);
      expect(root.segments, isEmpty);
      expect(catalog.requiredCaps, isEmpty);
      expect(root.requiredCaps, isEmpty);
      expect(match(descriptors, Uri.parse('/catalog')), isA<MatchedChain>());
      // Full-path match does not consume a suffix. The adapter does.
      expect(
        match(descriptors, Uri.parse('/catalog/product/p-2')),
        isA<NoMatch>(),
      );
    });
  });

  group('matchManifests', () {
    final manifests = [
      _manifest('shop', const ['/shop']),
      _manifest('special', const ['/shop/special']),
      _manifest('root', const ['/']),
    ];

    MfeManifest? legacy(String route) {
      for (final manifest in manifests) {
        if (manifest.matchesRoute(route)) return manifest;
      }
      return null;
    }

    for (final route in const [
      '/shop',
      '/shop/item',
      '/shop/item?q=lamp',
      '/shopping',
      '/shop/special',
      '/shop/special/x',
      '/other',
      '/',
      '',
      'shop',
      '/shop/',
    ]) {
      test('agrees with matchesRoute for $route', () {
        final matched = matchManifests(manifests, Uri.parse(route));
        expect(matched.manifest?.id, legacy(route)?.id);
        expect(matched.result, isA<MatchedChain>());
        expect((matched.result as MatchedChain).requiredCaps, isEmpty);
      });
    }

    test('a later longer prefix does not steal an earlier manifest', () {
      expect(
        matchManifests(manifests, Uri.parse('/shop/special')).manifest?.id,
        'shop',
      );
    });

    test('an earlier root prefix claims everything else', () {
      final rooted = [
        _manifest('root', const ['/']),
        _manifest('shop', const ['/shop']),
      ];
      expect(
        matchManifests(rooted, Uri.parse('/shop/item')).manifest?.id,
        'root',
      );
    });
  });
}
