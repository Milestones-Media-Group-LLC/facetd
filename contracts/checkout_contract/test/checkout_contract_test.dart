import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:test/test.dart';

// Exhaustive switches without a default branch: if either hierarchy stops
// being sealed (INV-03) or gains a leaf, these stop compiling.
String describeIntent(CheckoutIntent intent) => switch (intent) {
  StartCheckoutIntent(:final cartId) => 'start:$cartId',
  OneClickBuyIntent(:final productId) => 'buy:$productId',
};

String describeResult(CheckoutResult result) => switch (result) {
  CartModifiedResult(:final cartId) => 'modified:$cartId',
};

void main() {
  group('CheckoutRoutes', () {
    test('prefix is /checkout', () {
      expect(CheckoutRoutes.prefix, '/checkout');
    });

    test('cart builds a path under the prefix', () {
      expect(CheckoutRoutes.cart('cart-42'), '/checkout/cart-42');
      expect(
        CheckoutRoutes.cart('cart-42'),
        startsWith('${CheckoutRoutes.prefix}/'),
      );
    });
  });

  group('CheckoutIntent', () {
    test('StartCheckoutIntent carries its cartId and is a MicroIntent', () {
      final intent = StartCheckoutIntent(cartId: 'cart-1');
      expect(intent.cartId, 'cart-1');
      expect(intent, isA<MicroIntent>());
      expect(describeIntent(intent), 'start:cart-1');
    });

    test('OneClickBuyIntent carries its productId and is a MicroIntent', () {
      final intent = OneClickBuyIntent(productId: 'p-2');
      expect(intent.productId, 'p-2');
      expect(intent, isA<MicroIntent>());
      expect(describeIntent(intent), 'buy:p-2');
    });
  });

  group('CheckoutResult', () {
    test('CartModifiedResult carries its cartId and is a MicroResult', () {
      final result = CartModifiedResult(cartId: 'cart-1');
      expect(result.cartId, 'cart-1');
      expect(result, isA<MicroResult>());
      expect(describeResult(result), 'modified:cart-1');
    });

    test('pattern-matches inside a MicroResolution', () {
      final MicroResolution<CheckoutResult> resolution =
          MicroCompleted<CheckoutResult>(CartModifiedResult(cartId: 'cart-9'));
      final outcome = switch (resolution) {
        MicroCompleted(:final result) => describeResult(result),
        MicroCancelled() => 'cancelled',
        MicroFaulted() => 'faulted',
      };
      expect(outcome, 'modified:cart-9');
    });
  });

  group('PaymentAuthorized', () {
    test('carries its transactionId and is a MicroEvent', () {
      final event = PaymentAuthorized(transactionId: 'tx-7');
      expect(event.transactionId, 'tx-7');
      expect(event, isA<MicroEvent>());
    });
  });
}
