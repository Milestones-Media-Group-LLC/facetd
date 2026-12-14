import 'dart:async';

import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_tokens_flutter/tokens/default.tokens.g.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:material_ui/material_ui.dart';

import 'app.host.g.dart';
import 'web_transport.dart';

/// Prewarms deferred Flutter MFE libraries for deterministic widget tests.
Future<void> warmUpHybridCheckoutIsland() => warmUpFederatedLibraries();

/// Isolated runtime session for the deferred Flutter Web Checkout MFE Island.
final class HybridCheckoutIslandSession {
  HybridCheckoutIslandSession({
    required String initialRoute,
    CapabilityGrants initialGrants = const CapabilityGrants(<String>{}),
    HybridIslandTransport? transport,
    CapabilityRevocationStrategy revocationStrategy = const PreserveInPlace(),
  }) : transport = transport ?? createBrowserIslandTransport(),
       grantController = CapabilityGrantController(initialGrants) {
    rootScope = DefaultMicroScope(bus: bus);
    bus.addInterceptor(
      CapabilityBusInterceptor(
        controller: grantController,
        requiredCaps: const <Type, Set<String>>{
          StartCheckoutIntent: <String>{checkoutAccessCapability},
          OneClickBuyIntent: <String>{checkoutAccessCapability},
        },
      ),
    );
    _hostApp = $HybridCheckoutIslandHostMicroApp(
      bus: bus,
      rootScope: rootScope,
      initialLocation: initialRoute,
      grantController: grantController,
      revocationStrategy: revocationStrategy,
      homeBuilder: (context, params) => _IslandStandbyView(
        onOpenCheckout: () {
          MicroNavigation.of(context)
              .push(CheckoutRoutes.cart('cart_hybrid_1'));
        },
      ),
      providedContracts: <String, String>{'checkout': checkoutContractVersion},
    );
    routerConfig = MicroRouterConfig(
      registry: _hostApp.registry,
      initialLocation: initialRoute,
    );
    bridge = HybridIslandClientBridge(
      islandId: 'hybrid_checkout_island',
      initialRoute: initialRoute,
      bus: bus,
      grantController: grantController,
      transport: this.transport,
    );
  }

  final MicroContractBus bus = MicroContractBus();
  final CapabilityGrantController grantController;
  final HybridIslandTransport transport;

  late final MicroScope rootScope;
  late final $HybridCheckoutIslandHostMicroApp _hostApp;
  late final MicroRouterConfig routerConfig;
  late final HybridIslandClientBridge bridge;

  MicroApp get app => _hostApp.app;

  Future<void> dispose() async {
    await bridge.dispose();
    await transport.close();
    routerConfig.dispose();
    grantController.dispose();
    await app.registry.dispose();
    bus.dispose();
  }
}

/// Root Flutter widget for the deferred Checkout MFE Island.
class HybridCheckoutIslandApp extends StatefulWidget {
  final HybridCheckoutIslandSession? session;
  final String initialRoute;
  final CapabilityGrants initialGrants;
  final bool dark;

  const HybridCheckoutIslandApp({
    super.key,
    this.session,
    this.initialRoute = '/',
    this.initialGrants = const CapabilityGrants(<String>{}),
    this.dark = false,
  });

  @override
  State<HybridCheckoutIslandApp> createState() =>
      _HybridCheckoutIslandAppState();
}

class _HybridCheckoutIslandAppState extends State<HybridCheckoutIslandApp> {
  late final HybridCheckoutIslandSession _session =
      widget.session ??
      HybridCheckoutIslandSession(
        initialRoute: widget.initialRoute,
        initialGrants: widget.initialGrants,
      );

  @override
  void dispose() {
    if (widget.session == null) {
      unawaited(_session.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.dark
        ? FacetdDesignTokens.dark()
        : FacetdDesignTokens.baseline();
    return MaterialApp.router(
      title: 'Facetd Checkout MFE Island',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: widget.dark ? Brightness.dark : Brightness.light,
        useMaterial3: true,
        extensions: <ThemeExtension<dynamic>>[tokens],
      ),
      routerConfig: _session.routerConfig,
    );
  }
}

class _IslandStandbyView extends StatelessWidget {
  final VoidCallback onOpenCheckout;

  const _IslandStandbyView({required this.onOpenCheckout});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Scaffold(
      backgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      appBar: AppBar(
        title: const Text('Checkout Island Standby'),
        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
        foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Deferred checkout_mfe is not loaded yet.',
                style: tokens.resolveTypography(tokens.typographyHeadingMd),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),
              ElevatedButton(
                onPressed: onOpenCheckout,
                child: const Text('Open Checkout MFE'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
