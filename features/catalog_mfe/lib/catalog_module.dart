import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_tokens_flutter/tokens/default.tokens.g.dart';
import 'package:material_ui/material_ui.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

part 'catalog_module.mfe.g.dart';

/// A product listed by the catalog MFE.
class CatalogProduct {
  final String id;
  final String name;
  final String tagline;
  final String category;
  final int priceCents;

  const CatalogProduct({
    required this.id,
    required this.name,
    required this.tagline,
    required this.category,
    required this.priceCents,
  });

  String get priceLabel => '\$${(priceCents / 100).toStringAsFixed(2)}';
}

/// Product source for the catalog MFE.
///
/// The host may register its own instance on the federation's [MicroScope]
/// (or any ancestor scope); route widgets resolve it through
/// [CatalogRepository.of] and fall back to [CatalogRepository.demo].
class CatalogRepository {
  final List<CatalogProduct> products;

  const CatalogRepository(this.products);

  static const CatalogRepository demo = CatalogRepository([
    CatalogProduct(
      id: 'p-laptop',
      name: 'Quantum Laptop Pro',
      tagline: '14-core compute module with a 120Hz micro-LED panel.',
      category: 'Compute',
      priceCents: 149900,
    ),
    CatalogProduct(
      id: 'p-headphones',
      name: 'Nebula Headphones',
      tagline: 'Adaptive noise cancelling tuned per design token.',
      category: 'Audio',
      priceCents: 24900,
    ),
    CatalogProduct(
      id: 'p-watch',
      name: 'Photon Smartwatch',
      tagline:
          'Always-on display, 10-day battery, isolate-powered health sync.',
      category: 'Wearables',
      priceCents: 39900,
    ),
    CatalogProduct(
      id: 'p-lamp',
      name: 'Aurora Desk Lamp',
      tagline: 'Circadian lighting that follows your motion tokens.',
      category: 'Home',
      priceCents: 8900,
    ),
  ]);

  CatalogProduct? byId(String id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  List<CatalogProduct> browse({String? category}) {
    if (category == null) return List.unmodifiable(products);
    return List.unmodifiable(products.where((p) => p.category == category));
  }

  /// Resolves the repository bound on the nearest [MicroScope] (host DI via
  /// `scope.registerSingleton<CatalogRepository>(...)`), or [demo].
  static CatalogRepository of(BuildContext context) {
    return MicroScopeProvider.maybeOf(context)?.maybeGet<CatalogRepository>() ??
        demo;
  }
}

/// Catalog MFE: browses products and hands purchases over to the checkout MFE
/// exclusively through `checkout_contract` intents on the [MicroContractBus]
/// (INV-01) while styling everything via `context.tokens` (INV-04).
@MicroFrontend('catalog', requires: {'checkout': '^1.0.0'})
class CatalogModule {
  /// Registers the catalog's own contract handlers, resolving
  /// [CatalogRepository] from [scope] when bound (falling back to demo).
  static void onRegister(MicroContractBus bus, MicroScope scope) {
    bus.registerIntentHandler<BrowseCatalogIntent, CatalogResult>((
      intent,
    ) async {
      final repo =
          scope.maybeGet<CatalogRepository>() ?? CatalogRepository.demo;
      final products = repo.browse(category: intent.category);
      return MicroCompleted(
        CatalogBrowsedResult(productIds: [for (final p in products) p.id]),
      );
    });

    bus.registerIntentHandler<InspectProductIntent, CatalogResult>((
      intent,
    ) async {
      final repo =
          scope.maybeGet<CatalogRepository>() ?? CatalogRepository.demo;
      final product = repo.byId(intent.productId);
      if (product == null) {
        return MicroCancelled('Unknown product "${intent.productId}".');
      }
      return MicroCompleted(
        ProductSelectedResult(
          productId: product.id,
          name: product.name,
          priceCents: product.priceCents,
        ),
      );
    });
  }

  @MicroRoute('/catalog', transition: MicroTransition.fade)
  static Widget catalogPage(BuildContext context) => const _CatalogListPage();

  @MicroRoute(
    '/catalog/product/:productId',
    parent: 'catalogPage',
    transition: MicroTransition.modal,
  )
  static Widget productPage(
    BuildContext context,
    @PathParam('productId') String productId,
  ) => _ProductDetailPage(productId: productId);
}

/// Dispatches [OneClickBuyIntent] for [product] and reports the outcome via a
/// snackbar. Shared by the list and detail pages.
Future<void> _buyNow(BuildContext context, CatalogProduct product) async {
  final bus = MicroScopeProvider.of(context).bus;
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    final resolution = await bus
        .dispatch<OneClickBuyIntent, CartModifiedResult>(
          OneClickBuyIntent(productId: product.id),
        );
    switch (resolution) {
      case MicroCompleted<CartModifiedResult>(:final result):
        bus.fireEvent(CartUpdatedEvent(cartId: result.cartId, itemCount: 1));
        message = 'Purchased ${product.name} (cart ${result.cartId})';
      case MicroCancelled<CartModifiedResult>(:final reason):
        message = 'Purchase cancelled: ${reason ?? 'no reason given'}';
      case MicroFaulted<CartModifiedResult>(:final error):
        message = 'Purchase failed: $error';
    }
  } on StateError catch (error) {
    message = 'Checkout MFE unavailable: ${error.message}';
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}

/// Dispatches [StartCheckoutIntent] and, on success, navigates into the
/// checkout MFE route declared by `checkout_contract`.
Future<void> _startCheckout(
  BuildContext context,
  CatalogProduct product, {
  int quantity = 1,
}) async {
  final bus = MicroScopeProvider.of(context).bus;
  final navigation = MicroNavigation.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final cartId = 'cart_${product.id}';
  try {
    final resolution = await bus
        .dispatch<StartCheckoutIntent, CartModifiedResult>(
          StartCheckoutIntent(cartId: cartId),
        );
    switch (resolution) {
      case MicroCompleted<CartModifiedResult>(:final result):
        bus.fireEvent(
          CartUpdatedEvent(cartId: result.cartId, itemCount: quantity),
        );
        await navigation.push<Object?>(CheckoutRoutes.cart(result.cartId));
      case MicroCancelled<CartModifiedResult>(:final reason):
        messenger.showSnackBar(
          SnackBar(
            content: Text('Checkout cancelled: ${reason ?? 'no reason given'}'),
          ),
        );
      case MicroFaulted<CartModifiedResult>(:final error):
        messenger.showSnackBar(
          SnackBar(content: Text('Checkout failed: $error')),
        );
    }
  } on StateError catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text('Checkout MFE unavailable: ${error.message}')),
    );
  }
}

class _CatalogListPage extends StatelessWidget {
  const _CatalogListPage();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final products = CatalogRepository.of(context).products;

    return Scaffold(
      backgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      appBar: AppBar(
        title: Text(
          'Catalog MFE',
          style: tokens
              .resolveTypography(tokens.typographyHeadingMd)
              .copyWith(color: tokens.resolveSurface(tokens.surfaceOnPrimary)),
        ),
        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
        foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
        elevation: tokens.resolveElevation(tokens.elevationNone),
      ),
      body: ListView.separated(
        padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
        itemCount: products.length,
        separatorBuilder: (_, _) =>
            SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
        itemBuilder: (context, index) => _ProductCard(product: products[index]),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final CatalogProduct product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(
      tokens.resolveRadius(tokens.radiusMedium),
    );

    return Material(
      color: tokens.resolveSurface(tokens.surfaceSurface),
      elevation: tokens.resolveElevation(tokens.elevationLow),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () =>
            MicroNavigation.of(context)
                .push<void>(CatalogRoutes.product(product.id)),
        child: Padding(
          padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      style: tokens
                          .resolveTypography(tokens.typographyHeadingMd)
                          .copyWith(
                            color: tokens.resolveSurface(
                              tokens.surfaceTextPrimary,
                            ),
                          ),
                    ),
                  ),
                  Text(
                    product.priceLabel,
                    style: tokens
                        .resolveTypography(tokens.typographyBodyMd)
                        .copyWith(
                          color: tokens.resolveSurface(tokens.surfacePrimary),
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
              SizedBox(height: tokens.resolveSpacing(tokens.spacingSm) / 2),
              Text(
                product.tagline,
                style: tokens
                    .resolveTypography(tokens.typographyBodyMd)
                    .copyWith(
                      color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                    ),
              ),
              SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
              Row(
                children: [
                  Text(
                    product.category.toUpperCase(),
                    style: tokens
                        .resolveTypography(tokens.typographyCaption)
                        .copyWith(
                          color: tokens.resolveSurface(
                            tokens.surfaceTextSecondary,
                          ),
                          letterSpacing: 1.2,
                        ),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => _buyNow(context, product),
                    icon: const Icon(Icons.flash_on, size: 16),
                    label: const Text('Buy now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tokens.resolveSurface(
                        tokens.surfacePrimary,
                      ),
                      foregroundColor: tokens.resolveSurface(
                        tokens.surfaceOnPrimary,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          tokens.resolveRadius(tokens.radiusSmall),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductDetailPage extends StatefulWidget {
  final String productId;

  const _ProductDetailPage({required this.productId});

  @override
  State<_ProductDetailPage> createState() => _ProductDetailPageState();
}

/// The selected quantity survives process death and route rebuilds; it is
/// keyed by the product route, so each product restores its own quantity.
class _ProductDetailPageState extends MicroRestorableState<_ProductDetailPage> {
  static const int maxQuantity = 9;

  final RestorableInt _quantity = RestorableInt(1);

  @override
  String get restorationKey => 'product-detail';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_quantity, 'quantity');
  }

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _changeQuantity(int delta) => setState(() {
    _quantity.value = (_quantity.value + delta).clamp(1, maxQuantity);
  });

  @override
  Widget build(BuildContext context) {
    final productId = widget.productId;
    final tokens = context.tokens;
    final product = CatalogRepository.of(context).byId(productId);

    return Scaffold(
      backgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      appBar: AppBar(
        title: Text(
          'Product Details',
          style: tokens
              .resolveTypography(tokens.typographyHeadingMd)
              .copyWith(color: tokens.resolveSurface(tokens.surfaceOnPrimary)),
        ),
        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
        foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
        elevation: tokens.resolveElevation(tokens.elevationNone),
      ),
      body: product == null
          ? Center(
              child: Text(
                'Product not found: $productId',
                style: tokens
                    .resolveTypography(tokens.typographyBodyMd)
                    .copyWith(
                      color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                    ),
              ),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: tokens.resolveSurface(tokens.surfaceSurface),
                    elevation: tokens.resolveElevation(tokens.elevationMedium),
                    borderRadius: BorderRadius.circular(
                      tokens.resolveRadius(tokens.radiusLarge),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(
                        tokens.resolveSpacing(tokens.spacingLg),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            style: tokens
                                .resolveTypography(tokens.typographyHeadingLg)
                                .copyWith(
                                  color: tokens.resolveSurface(
                                    tokens.surfaceTextPrimary,
                                  ),
                                ),
                          ),
                          SizedBox(
                            height: tokens.resolveSpacing(tokens.spacingSm),
                          ),
                          Text(
                            product.priceLabel,
                            style: tokens
                                .resolveTypography(tokens.typographyHeadingMd)
                                .copyWith(
                                  color: tokens.resolveSurface(
                                    tokens.surfacePrimary,
                                  ),
                                ),
                          ),
                          SizedBox(
                            height: tokens.resolveSpacing(tokens.spacingMd),
                          ),
                          Text(
                            product.tagline,
                            style: tokens
                                .resolveTypography(tokens.typographyBodyMd)
                                .copyWith(
                                  color: tokens.resolveSurface(
                                    tokens.surfaceTextSecondary,
                                  ),
                                ),
                          ),
                          SizedBox(
                            height: tokens.resolveSpacing(tokens.spacingMd),
                          ),
                          Text(
                            'SKU: ${product.id} · ${product.category}',
                            style: tokens
                                .resolveTypography(tokens.typographyCaption)
                                .copyWith(
                                  color: tokens.resolveSurface(
                                    tokens.surfaceTextSecondary,
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: 'Decrease quantity',
                        onPressed: _quantity.value > 1
                            ? () => _changeQuantity(-1)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        'Quantity: ${_quantity.value}',
                        style: tokens
                            .resolveTypography(tokens.typographyBodyMd)
                            .copyWith(
                              color: tokens.resolveSurface(
                                tokens.surfaceTextPrimary,
                              ),
                            ),
                      ),
                      IconButton(
                        tooltip: 'Increase quantity',
                        onPressed: _quantity.value < maxQuantity
                            ? () => _changeQuantity(1)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => _startCheckout(
                        context,
                        product,
                        quantity: _quantity.value,
                      ),
                      icon: const Icon(Icons.shopping_cart_checkout),
                      label: const Text('Checkout'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: tokens.resolveSurface(
                          tokens.surfacePrimary,
                        ),
                        foregroundColor: tokens.resolveSurface(
                          tokens.surfaceOnPrimary,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.resolveRadius(tokens.radiusSmall),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => _buyNow(context, product),
                      icon: const Icon(Icons.flash_on),
                      label: const Text('Buy now (1-click)'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.resolveSurface(
                          tokens.surfaceTextPrimary,
                        ),
                        side: BorderSide(
                          color: tokens.resolveSurface(
                            tokens.surfaceTextSecondary,
                          ),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.resolveRadius(tokens.radiusSmall),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
