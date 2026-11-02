import 'package:flutter/material.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';

part 'checkout_module.mfe.g.dart';

@MicroFrontend('checkout')
class CheckoutModule {
  /// Self-configuration hook invoked by `$CheckoutModuleFederation.registerOnBus`.
  ///
  /// Registers the contract handlers this MFE owns so the host never has to
  /// know about checkout internals; it only dispatches `CheckoutIntent`s.
  static void onRegister(MicroContractBus bus) {
    bus.registerIntentHandler<OneClickBuyIntent, CartModifiedResult>((intent) async {
      bus.fireEvent(
        PaymentAuthorized(
          transactionId: 'oneclick_${intent.productId}_${DateTime.now().millisecondsSinceEpoch}',
        ),
      );
      return MicroCompleted(CartModifiedResult(cartId: 'cart_instant_${intent.productId}'));
    });
  }

  @MicroRoute('/checkout/:cartId')
  static Widget checkoutPage(
    BuildContext context,
    @PathParam('cartId') String cartId, {
    @QueryParam('fault') bool fault = false,
  }) {
    if (fault) {
      throw StateError('Simulated Checkout MFE Subtree Fault for Cart "$cartId"');
    }

    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      appBar: AppBar(
        title: Text(
          'Checkout MFE',
          style: TextStyle(
            color: tokens.resolveSurface(tokens.surfaceTextPrimary),
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
              decoration: BoxDecoration(
                color: tokens.resolveSurface(tokens.surfaceSurface),
                borderRadius: BorderRadius.circular(
                  tokens.resolveRadius(tokens.radiusMedium),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Summary',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: tokens.resolveSurface(tokens.surfaceTextPrimary),
                    ),
                  ),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
                  Text(
                    'Cart Identifier: $cartId',
                    style: TextStyle(
                      color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                    ),
                  ),
                  SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),
                  _buildSummaryRow(context, 'Subtotal (3 items)', '\$149.00'),
                  _buildSummaryRow(context, 'Shipping & Handling', '\$12.50'),
                  _buildSummaryRow(context, 'Estimated Tax', '\$11.92'),
                  Divider(
                    height: tokens.resolveSpacing(tokens.spacingLg),
                    color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                  ),
                  _buildSummaryRow(
                    context,
                    'Total Amount',
                    '\$173.42',
                    isBold: true,
                  ),
                ],
              ),
            ),
            SizedBox(height: tokens.resolveSpacing(tokens.spacingLg)),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop('authorized');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      tokens.resolveRadius(tokens.radiusSmall),
                    ),
                  ),
                ),
                child: Text(
                  'Authorize Payment (\$173.42)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: tokens.resolveSurface(tokens.surfaceTextPrimary),
                  ),
                ),
              ),
            ),
            SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop('cancelled');
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: tokens.resolveSurface(tokens.surfaceTextSecondary),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      tokens.resolveRadius(tokens.radiusSmall),
                    ),
                  ),
                ),
                child: Text(
                  'Cancel & Return',
                  style: TextStyle(
                    color: tokens.resolveSurface(tokens.surfaceTextPrimary),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildSummaryRow(
    BuildContext context,
    String label,
    String value, {
    bool isBold = false,
  }) {
    final tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: tokens.resolveSpacing(tokens.spacingSm) / 2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: tokens.resolveSurface(tokens.surfaceTextPrimary),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: tokens.resolveSurface(tokens.surfaceTextPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
