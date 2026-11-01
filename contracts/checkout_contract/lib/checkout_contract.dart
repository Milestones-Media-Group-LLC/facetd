import 'package:mfe_annotations/mfe_annotations.dart';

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
