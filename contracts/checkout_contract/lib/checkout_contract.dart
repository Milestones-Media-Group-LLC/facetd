@MicroContract('checkout', version: '1.1.0')
library checkout_contract;

import 'package:mfe_annotations/mfe_annotations.dart';

/// Version of this contract; must match `@MicroContract` (checked by INV-06).
const String checkoutContractVersion = '1.1.0';

// --- Routes ---

/// Route paths owned by the checkout MFE, so other MFEs can navigate into it
/// without importing `checkout_mfe` (INV-01).
abstract final class CheckoutRoutes {
  static const String prefix = '/checkout';

  static String cart(String cartId) => '$prefix/$cartId';
}

// --- Intents ---

sealed class CheckoutIntent implements MicroIntent {}

final class StartCheckoutIntent extends CheckoutIntent {
  final String cartId;
  StartCheckoutIntent({required this.cartId});
}

final class OneClickBuyIntent extends CheckoutIntent {
  final String productId;
  OneClickBuyIntent({required this.productId});
}

// --- Results ---

sealed class CheckoutResult implements MicroResult {}

final class CartModifiedResult extends CheckoutResult {
  final String cartId;
  CartModifiedResult({required this.cartId});
}

// --- Events ---

final class PaymentAuthorized implements MicroEvent {
  final String transactionId;
  PaymentAuthorized({required this.transactionId});
}

// --- Addresses ---

/// Navigation addresses exported by the checkout contract.
sealed class CheckoutAddress implements MicroNodeAddress {
  const CheckoutAddress();
}

/// A checkout cart. [cartId] is the path parameter of that page.
final class CheckoutCartAddress extends CheckoutAddress {
  static const String nodeId = 'checkout.cart';

  final String cartId;

  const CheckoutCartAddress({required this.cartId});
}
