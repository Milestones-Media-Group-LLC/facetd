import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';
import 'package:material_ui/material_ui.dart';

import 'island_app.dart';

void main() {
  final cartId = Uri.base.queryParameters['cartId'];
  final initialRoute = (cartId != null && cartId.isNotEmpty)
      ? CheckoutRoutes.cart(cartId)
      : '/';
  // When opened directly via query param inside an authorized host iframe, the
  // host shell immediately pushes the authoritative CapabilityGrants snapshot
  // upon receiving `island.ready`.
  final initialGrants = (cartId != null && cartId.isNotEmpty)
      ? const CapabilityGrants(<String>{checkoutAccessCapability})
      : const CapabilityGrants(<String>{});

  runApp(
    HybridCheckoutIslandApp(
      initialRoute: initialRoute,
      initialGrants: initialGrants,
    ),
  );
}
