import 'dart:async';

import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

part 'storefront_catalog_module.jaspr.g.dart';

@MicroFrontend(
  'storefront_catalog',
  requires: <String, String>{'catalog': '^1.1.0', 'checkout': '^1.1.0'},
)
class StorefrontCatalogModule {
  const StorefrontCatalogModule();

  static void onRegister(MicroContractBus bus, MicroScope scope) {
    bus.registerIntentHandler<BrowseCatalogIntent, CatalogResult>((
      intent,
    ) async {
      final matching = intent.category == null
          ? storefrontProducts
          : storefrontProducts
                .where((item) => item.category == intent.category)
                .toList();
      return MicroCompleted<CatalogResult>(
        CatalogBrowsedResult(
          productIds: <String>[for (final item in matching) item.id],
        ),
      );
    });

    bus.registerIntentHandler<InspectProductIntent, CatalogResult>((
      intent,
    ) async {
      final product = findStorefrontProduct(intent.productId);
      if (product == null) {
        return MicroFaulted<CatalogResult>(
          StateError('Unknown product "${intent.productId}"'),
          StackTrace.current,
        );
      }
      return MicroCompleted<CatalogResult>(
        ProductSelectedResult(
          productId: product.id,
          name: product.name,
          priceCents: product.priceCents,
        ),
      );
    });
  }

  @MicroRoute('/catalog')
  static Component catalogPage(BuildContext context) {
    return const _StorefrontCatalogPage();
  }

  @MicroRoute('/catalog/product/:productId')
  static Component productDetailPage(
    BuildContext context,
    @PathParam('productId') String productId,
  ) {
    return _StorefrontProductDetailPage(productId: productId);
  }
}

class _StorefrontCatalogPage extends StatelessComponent {
  const _StorefrontCatalogPage();

  @override
  Component build(BuildContext context) {
    final nav = JasprMicroNavigation.maybeOf(context);
    return section(
      <Component>[
        const div(<Component>[
          h1(<Component>[Component.text('Storefront Catalog')]),
          p(<Component>[
            Component.text(
              'Server-rendered Jaspr MFE styled with W3C DTCG CSS tokens. '
              'No Flutter Web engine is loaded on catalog routes.',
            ),
          ], classes: 'facetd-type-body'),
        ], classes: 'hybrid-section-header'),
        div(<Component>[
          for (final product in storefrontProducts)
            article(
              <Component>[
                span(<Component>[
                  Component.text(product.category.toUpperCase()),
                ], classes: 'facetd-badge'),
                h2(<Component>[Component.text(product.name)]),
                p(<Component>[
                  Component.text(product.summary),
                ], classes: 'facetd-type-body'),
                p(<Component>[
                  Component.text(product.formattedPrice),
                ], classes: 'hybrid-price'),
                div(<Component>[
                  a(
                    const <Component>[Component.text('View details')],
                    href: CatalogRoutes.product(product.id),
                    classes: 'facetd-btn facetd-btn-secondary',
                    events: nav == null
                        ? null
                        : <String, EventCallback>{
                            'click': (event) {
                              nav.push(CatalogRoutes.product(product.id));
                            },
                          },
                  ),
                  button(
                    const <Component>[Component.text('Add to cart')],
                    classes: 'facetd-btn facetd-btn-primary',
                    attributes: <String, String>{
                      'type': 'button',
                      'data-add-product': product.id,
                    },
                    onClick: () {
                      final bus = JasprMicroScopeProvider.of(context).bus;
                      bus.fireEvent(
                        CartUpdatedEvent(
                          cartId: 'cart_${product.id}',
                          itemCount: 1,
                        ),
                      );
                    },
                  ),
                ], classes: 'hybrid-actions'),
              ],
              classes: 'facetd-card hybrid-product-card',
              attributes: <String, String>{'data-product-id': product.id},
            ),
        ], classes: 'hybrid-grid'),
      ],
      classes: 'hybrid-catalog-page',
      attributes: const <String, String>{'data-mfe-id': 'storefront_catalog'},
    );
  }
}

class _StorefrontProductDetailPage extends StatefulComponent {
  final String productId;

  const _StorefrontProductDetailPage({required this.productId});

  @override
  State<_StorefrontProductDetailPage> createState() =>
      _StorefrontProductDetailPageState();
}

class _StorefrontProductDetailPageState
    extends State<_StorefrontProductDetailPage> {
  String? _statusMessage;

  @override
  Component build(BuildContext context) {
    final product = findStorefrontProduct(component.productId);
    final nav = JasprMicroNavigation.maybeOf(context);
    if (product == null) {
      return section(
        <Component>[
          const h1(<Component>[Component.text('Product not found')]),
          p(<Component>[
            Component.text('No catalog item matches "${component.productId}".'),
          ]),
        ],
        classes: 'facetd-card',
        attributes: const <String, String>{'role': 'alert'},
      );
    }

    final cartId = 'cart_${product.id}';
    return section(
      <Component>[
        article(<Component>[
          span(<Component>[
            Component.text(product.category.toUpperCase()),
          ], classes: 'facetd-badge'),
          h1(<Component>[Component.text(product.name)]),
          p(<Component>[
            Component.text(product.summary),
          ], classes: 'facetd-type-body'),
          p(<Component>[
            Component.text(product.formattedPrice),
          ], classes: 'hybrid-price'),
          if (_statusMessage != null)
            p(
              <Component>[Component.text(_statusMessage!)],
              classes: 'hybrid-status-note',
              attributes: const <String, String>{'role': 'status'},
            ),
          div(<Component>[
            button(
              const <Component>[Component.text('Add to cart')],
              classes: 'facetd-btn facetd-btn-secondary',
              attributes: const <String, String>{'type': 'button'},
              onClick: () {
                final bus = JasprMicroScopeProvider.of(context).bus;
                bus.fireEvent(CartUpdatedEvent(cartId: cartId, itemCount: 1));
                setState(() {
                  _statusMessage = 'Added ${product.name} to $cartId.';
                });
              },
            ),
            button(
              const <Component>[Component.text('One-click buy via island')],
              classes: 'facetd-btn facetd-btn-secondary',
              attributes: const <String, String>{
                'type': 'button',
                'data-action': 'one-click-buy',
              },
              onClick: () {
                final bus = JasprMicroScopeProvider.of(context).bus;
                unawaited(
                  bus
                      .dispatch<OneClickBuyIntent, CheckoutResult>(
                        OneClickBuyIntent(productId: product.id),
                      )
                      .then((resolution) {
                        if (!mounted) return;
                        setState(() {
                          _statusMessage = switch (resolution) {
                            MicroCompleted<CheckoutResult>(
                              result: final CartModifiedResult res,
                            ) =>
                              'One-click buy completed (${res.cartId}).',
                            MicroFaulted<CheckoutResult>(:final error) =>
                              'Checkout denied or faulted: $error',
                            MicroCancelled<CheckoutResult>(:final reason) =>
                              'Checkout cancelled: ${reason ?? 'unknown'}',
                          };
                        });
                      }),
                );
              },
            ),
            button(
              const <Component>[Component.text('Open Checkout Island')],
              classes: 'facetd-btn facetd-btn-primary',
              attributes: <String, String>{
                'type': 'button',
                'data-open-island': CheckoutRoutes.cart(cartId),
              },
              onClick: () {
                nav?.push(CheckoutRoutes.cart(cartId));
              },
            ),
          ], classes: 'hybrid-actions'),
        ], classes: 'facetd-card'),
      ],
      classes: 'hybrid-product-detail',
      attributes: <String, String>{
        'data-mfe-id': 'storefront_catalog',
        'data-product-id': product.id,
      },
    );
  }
}
