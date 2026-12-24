import 'dart:async';

import 'package:catalog_contract/catalog_contract.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'app.jaspr_host.g.dart';
import 'island_loader_js.dart';

/// Prewarms deferred Jaspr MFE libraries for synchronous component tests.
Future<void> warmUpHybridStorefront() => warmUpJasprFederatedLibraries();

/// Factory that creates a [HybridIslandTransport] only when the user activates
/// the deferred Flutter Web checkout island.
typedef HybridIslandTransportFactory = HybridIslandTransport Function(
  String cartId,
);

/// Isolated per-request / per-session runtime for the Hybrid Jaspr Storefront.
///
/// Holds one [MicroContractBus], one [RuntimeCapabilityGrantController], one
/// [MicroScope], and one composed [$HybridStorefrontHostJasprMicroApp].
/// The Flutter Web island bridge is **not** created until [activateIsland] is
/// invoked (either by navigating to an authorized `/checkout/:cartId` route or
/// explicitly activating the island).
final class HybridStorefrontSession {
  HybridStorefrontSession({
    CapabilityGrants initialGrants = const CapabilityGrants(<String>{}),
    this.islandTransportFactory,
    this.islandBasePath = '/island',
    CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),
  }) : grantController = RuntimeCapabilityGrantController(initialGrants) {
    rootScope = DefaultMicroScope(bus: bus);
    bus.addInterceptor(
      RuntimeCapabilityBusInterceptor<RuntimeCapabilityGrantController>(
        controller: grantController,
        requiredCaps: const <Type, Set<String>>{
          StartCheckoutIntent: <String>{checkoutAccessCapability},
          OneClickBuyIntent: <String>{checkoutAccessCapability},
        },
      ),
    );
    _cartSub = bus.on<CartUpdatedEvent>().listen((CartUpdatedEvent event) {
      cartItemCount += event.itemCount;
      activeCartId = event.cartId;
      _notify();
    });
    _paymentSub = bus.on<PaymentAuthorized>().listen((PaymentAuthorized event) {
      authorizedTransactions.add(event.transactionId);
      _notify();
    });
    grantController.addListener(_notify);

    _hostMicroApp = $HybridStorefrontHostJasprMicroApp(
      bus: bus,
      rootScope: rootScope,
      grantController: grantController,
      revocationStrategy: revocationStrategy,
      homeBuilder: (context, params) => _StorefrontHomeView(session: this),
      checkout_islandBuilder: (context, params) {
        final cartId = (params['cartId'] as String?) ?? activeCartId;
        return FlutterIslandSlot(session: this, cartId: cartId);
      },
      providedContracts: <String, String>{
        'catalog': catalogContractVersion,
        'checkout': checkoutContractVersion,
      },
    );
  }

  final MicroContractBus bus = MicroContractBus();
  final RuntimeCapabilityGrantController grantController;
  final HybridIslandTransportFactory? islandTransportFactory;
  final String islandBasePath;

  late final MicroScope rootScope;
  late final $HybridStorefrontHostJasprMicroApp _hostMicroApp;
  late final StreamSubscription<CartUpdatedEvent> _cartSub;
  late final StreamSubscription<PaymentAuthorized> _paymentSub;

  final List<void Function()> _listeners = <void Function()>[];
  final List<String> authorizedTransactions = <String>[];
  int cartItemCount = 0;
  String activeCartId = 'cart_hybrid_1';
  int islandActivationCount = 0;
  String? activeIslandCartId;
  HybridShellBridge? _islandBridge;

  JasprMicroApp get app => _hostMicroApp.app;

  bool get isIslandMounted =>
      _islandBridge != null || islandActivationCount > 0;

  bool get hasCheckoutAccess =>
      grantController.value.allowsCapability(checkoutAccessCapability);

  void addListener(void Function() listener) => _listeners.add(listener);

  void removeListener(void Function() listener) => _listeners.remove(listener);

  void _notify() {
    for (final listener in List<void Function()>.of(_listeners)) {
      listener();
    }
  }

  /// Lazily activates the deferred Flutter Web checkout island for [cartId].
  ///
  /// Throws [StateError] if `checkout.access` is not granted.
  void activateIsland(String cartId, {bool notify = true}) {
    final grants = grantController.value;
    if (!grants.allowsCapability(checkoutAccessCapability)) {
      throw StateError(
        'Cannot activate checkout island without "$checkoutAccessCapability" capability.',
      );
    }
    if (activeIslandCartId == cartId && _islandBridge != null) return;
    activeIslandCartId = cartId;
    islandActivationCount++;

    final factory = islandTransportFactory;
    if (factory != null && _islandBridge == null) {
      final transport = factory(cartId);
      _islandBridge = HybridShellBridge(
        bus: bus,
        grantController: grantController,
        transport: transport,
        onIslandReady: (_) => _notify(),
      );
    }
    if (notify) {
      _notify();
    }
  }

  Future<void> dispose() async {
    grantController.removeListener(_notify);
    await _islandBridge?.dispose();
    _islandBridge = null;
    await _cartSub.cancel();
    await _paymentSub.cancel();
    await app.registry.dispose();
    bus.dispose();
  }
}

/// Root Jaspr component for the Hybrid SSR Storefront Shell.
class HybridStorefrontApp extends StatefulComponent {
  final HybridStorefrontSession? session;
  final String? initialRoute;
  final bool dark;

  const HybridStorefrontApp({
    super.key,
    this.session,
    this.initialRoute,
    this.dark = false,
  });

  @override
  State<HybridStorefrontApp> createState() => _HybridStorefrontAppState();
}

class _HybridStorefrontAppState extends State<HybridStorefrontApp> {
  late final HybridStorefrontSession _session =
      component.session ?? HybridStorefrontSession();
  late final JasprLocationController _locationController =
      JasprLocationController(component.initialRoute ?? '/');

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  void _onLocationChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSessionChanged);
    _locationController.addListener(_onLocationChanged);
  }

  @override
  void dispose() {
    _locationController.removeListener(_onLocationChanged);
    _session.removeListener(_onSessionChanged);
    if (component.session == null) {
      unawaited(_session.dispose());
    }
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final granted = _session.hasCheckoutAccess;
    final currentPath = Uri.parse(_locationController.location).path;
    final isHome = currentPath.isEmpty || currentPath == '/';
    final isCatalog =
        currentPath == CatalogRoutes.catalog ||
        currentPath.startsWith('${CatalogRoutes.catalog}/');
    final isCheckout = currentPath.startsWith('/checkout');
    return FacetdJasprThemeProvider(
      tokens: FacetdCssDesignTokens.baseline(),
      darkTokens: FacetdCssDesignTokens.dark(),
      dark: component.dark,
      child: div(
        <Component>[
          raw('<style>${hybridStorefrontStylesheet()}</style>'),
          const a(
            <Component>[Component.text('Skip to main content')],
            href: '#main-content',
            classes: 'facetd-skip-link',
          ),
          header(<Component>[
            const div(<Component>[
              Component.text('Facetd Hybrid Storefront (Jaspr SSR)'),
            ], classes: 'hybrid-brand'),
            nav(
              <Component>[
                a(
                  const <Component>[Component.text('Home')],
                  href: '/',
                  attributes: isHome
                      ? const <String, String>{'aria-current': 'page'}
                      : null,
                  events: <String, EventCallback>{
                    'click': (_) => _locationController.go('/'),
                  },
                ),
                a(
                  const <Component>[Component.text('Catalog MFE')],
                  href: CatalogRoutes.catalog,
                  attributes: isCatalog
                      ? const <String, String>{'aria-current': 'page'}
                      : null,
                  events: <String, EventCallback>{
                    'click': (_) =>
                        _locationController.go(CatalogRoutes.catalog),
                  },
                ),
                a(
                  const <Component>[Component.text('Checkout Island')],
                  href: CheckoutRoutes.cart(_session.activeCartId),
                  attributes: isCheckout
                      ? const <String, String>{'aria-current': 'page'}
                      : null,
                  events: <String, EventCallback>{
                    'click': (_) => _locationController.go(
                      CheckoutRoutes.cart(_session.activeCartId),
                    ),
                  },
                ),
                button(
                  <Component>[
                    Component.text(
                      granted
                          ? 'Revoke checkout.access'
                          : 'Grant checkout.access',
                    ),
                  ],
                  attributes: const <String, String>{
                    'type': 'button',
                    'data-acl-toggle': 'checkout.access',
                  },
                  onClick: () {
                    if (granted) {
                      _session.grantController.deny(checkoutAccessCapability);
                    } else {
                      _session.grantController.grant(checkoutAccessCapability);
                    }
                  },
                ),
              ],
              classes: 'hybrid-nav',
              attributes: const <String, String>{
                'aria-label': 'Storefront navigation',
              },
            ),
          ], classes: 'hybrid-topbar'),
          main_(
            <Component>[
              div(<Component>[
              span(
                <Component>[
                  Component.text('Cart items: ${_session.cartItemCount}'),
                ],
                classes: 'facetd-badge',
                attributes: const <String, String>{'data-cart-badge': ''},
              ),
              span(
                <Component>[
                  Component.text(
                    granted
                        ? 'ACL: checkout.access granted'
                        : 'ACL: checkout.access denied',
                  ),
                ],
                classes: 'facetd-badge',
                attributes: const <String, String>{'data-acl-status': ''},
              ),
              span(
                <Component>[
                  Component.text(
                    'Payments authorized: ${_session.authorizedTransactions.length}',
                  ),
                ],
                classes: 'facetd-badge',
                attributes: const <String, String>{'data-payments-badge': ''},
              ),
            ], classes: 'hybrid-metrics'),
            JasprMicroRouter(app: _session.app, location: _locationController),
            if (_session.authorizedTransactions.isNotEmpty)
              section(<Component>[
                const h2(<Component>[
                  Component.text('Authorized Transactions'),
                ]),
                ul(
                  <Component>[
                    for (final tx in _session.authorizedTransactions)
                      li(<Component>[Component.text('PaymentAuthorized: $tx')]),
                  ],
                  attributes: const <String, String>{'data-payment-log': ''},
                ),
              ], classes: 'facetd-card')
            else
              const ul(
                <Component>[],
                attributes: <String, String>{'data-payment-log': ''},
              ),
            ],
            id: 'main-content',
            classes: 'hybrid-main',
            attributes: const <String, String>{'tabindex': '-1'},
          ),
        ],
        classes: 'hybrid-shell',
        attributes: component.dark
            ? const <String, String>{'data-facetd-theme': 'dark'}
            : null,
      ),
    );
  }
}

class _StorefrontHomeView extends StatelessComponent {
  final HybridStorefrontSession session;

  const _StorefrontHomeView({required this.session});

  @override
  Component build(BuildContext context) {
    final nav = JasprMicroNavigation.maybeOf(context);
    return section(
      <Component>[
        div(<Component>[
          const h1(<Component>[
            Component.text('Fast-TTFB Jaspr SSR Storefront'),
          ]),
          const p(<Component>[
            Component.text(
              'Indexable HTML styled with W3C DTCG CSS custom properties. '
              'The interactive Flutter Web checkout MFE island is deferred '
              'and only loads when you navigate to an authorized checkout route.',
            ),
          ], classes: 'facetd-type-body'),
          div(<Component>[
            button(
              const <Component>[Component.text('Browse Catalog MFE')],
              classes: 'facetd-btn facetd-btn-primary',
              attributes: const <String, String>{'type': 'button'},
              onClick: () => nav?.push(CatalogRoutes.catalog),
            ),
            button(
              const <Component>[Component.text('Open Checkout Island')],
              classes: 'facetd-btn facetd-btn-secondary',
              attributes: const <String, String>{'type': 'button'},
              onClick: () =>
                  nav?.push(CheckoutRoutes.cart(session.activeCartId)),
            ),
          ], classes: 'hybrid-actions'),
        ], classes: 'facetd-card hybrid-hero'),
        div(<Component>[
          for (final product in storefrontProducts)
            article(<Component>[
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
            ], classes: 'facetd-card hybrid-product-card'),
        ], classes: 'hybrid-grid'),
      ],
      attributes: const <String, String>{'data-route-id': 'home'},
    );
  }
}

/// Host-shell mount point for the deferred Flutter Web checkout MFE island.
///
/// Rendered only after [JasprMicroRouter] verifies `checkout.access` via
/// `CapabilityGrants` ACL evaluation.
class FlutterIslandSlot extends StatefulComponent {
  final HybridStorefrontSession session;
  final String cartId;

  const FlutterIslandSlot({
    super.key,
    required this.session,
    required this.cartId,
  });

  @override
  State<FlutterIslandSlot> createState() => _FlutterIslandSlotState();
}

class _FlutterIslandSlotState extends State<FlutterIslandSlot> {
  @override
  void initState() {
    super.initState();
    if (component.session.hasCheckoutAccess) {
      component.session.activateIsland(component.cartId, notify: false);
    }
  }

  @override
  Component build(BuildContext context) {
    final grants = component.session.grantController.value;
    final capsCsv = (grants.caps.toList()..sort()).join(',');
    final deniedCsv = (grants.denied.toList()..sort()).join(',');
    final islandSrc =
        '${component.session.islandBasePath}/index.html?cartId=${Uri.encodeQueryComponent(component.cartId)}';

    return section(
      <Component>[
        div(<Component>[
          h1(<Component>[
            Component.text('Interactive Checkout Island (${component.cartId})'),
          ]),
          const p(<Component>[
            Component.text(
              'Mounted on demand inside a capability-gated host route. '
              'Communicates strictly via checkout_contract and catalog_contract '
              'over MicroContractBus.',
            ),
          ], classes: 'facetd-type-body'),
          p(
            <Component>[
              Component.text(
                component.session.isIslandMounted
                    ? 'Island host activated for ${component.cartId}'
                    : 'Waiting to activate Flutter Web island...',
              ),
            ],
            classes: 'hybrid-status-note',
            attributes: const <String, String>{
              'data-island-status': '',
              'role': 'status',
            },
          ),
          div(<Component>[
            button(
              const <Component>[Component.text('Launch Flutter Island')],
              classes: 'facetd-btn facetd-btn-primary',
              attributes: const <String, String>{
                'type': 'button',
                'data-activate-island': 'true',
              },
              onClick: () => component.session.activateIsland(component.cartId),
            ),
          ], classes: 'hybrid-actions'),
          const div(
            <Component>[
              p(<Component>[
                Component.text('Deferred Flutter Web island container ready.'),
              ], classes: 'facetd-type-body'),
            ],
            classes: 'hybrid-island-container',
            attributes: <String, String>{'data-island-mount': 'true'},
          ),
        ], classes: 'facetd-card'),
      ],
      id: 'facetd-flutter-island',
      attributes: <String, String>{
        'data-island-src': islandSrc,
        'data-cart-id': component.cartId,
        'data-auto-mount': 'true',
        'data-acl-caps': capsCsv,
        'data-acl-denied': deniedCsv,
        'data-island-state': component.session.isIslandMounted
            ? 'activated'
            : 'idle',
      },
    );
  }
}
