/// Deterministic fixture catalog item shared by the Jaspr storefront shell
/// and the deferred Jaspr catalog MFE without cross-MFE eager imports (INV-07).
final class StorefrontProduct {
  final String id;
  final String name;
  final String category;
  final String summary;
  final int priceCents;

  const StorefrontProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.summary,
    required this.priceCents,
  });

  String get formattedPrice => '\$${(priceCents / 100).toStringAsFixed(2)}';
}

/// Static fixture products rendered on the storefront and catalog routes.
const List<StorefrontProduct> storefrontProducts = <StorefrontProduct>[
  StorefrontProduct(
    id: 'sku-studio-deck',
    name: 'Facetd Studio Deck',
    category: 'hardware',
    summary:
        'Modular tactile controller tuned for live microfrontend workflows.',
    priceCents: 14900,
  ),
  StorefrontProduct(
    id: 'sku-token-kit',
    name: 'DTCG Token Reference Kit',
    category: 'design',
    summary: 'Cross-renderer surface, typography, and spacing token handbook.',
    priceCents: 4900,
  ),
  StorefrontProduct(
    id: 'sku-island-pass',
    name: 'Hybrid Island Pro Pass',
    category: 'license',
    summary:
        'Unlocks interactive Flutter Web configurator and checkout islands.',
    priceCents: 9900,
  ),
];

/// Looks up a [StorefrontProduct] by [productId], or returns `null`.
StorefrontProduct? findStorefrontProduct(String productId) {
  for (final product in storefrontProducts) {
    if (product.id == productId) return product;
  }
  return null;
}
