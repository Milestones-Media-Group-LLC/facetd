import 'package:flutter/material.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';

part 'checkout_module.mfe.g.dart';

@MicroFrontend('checkout')
class CheckoutModule {
  @MicroRoute('/checkout/:cartId')
  static Widget checkoutPage(
    BuildContext context,
    @PathParam('cartId') String cartId,
  ) {
    final tokens =
        Theme.of(context).extension<MfeDesignTokens>() ??
        MfeDesignTokens.baseline();

    return Scaffold(
      backgroundColor: tokens.surfaceBackground.color,
      appBar: AppBar(
        title: Text(
          'Checkout',
          style: TextStyle(color: tokens.surfaceTextPrimary.color),
        ),
        backgroundColor: tokens.surfacePrimary.color,
      ),
      body: Padding(
        padding: EdgeInsets.all(tokens.spacingMd.value),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cart ID: $cartId',
              style: TextStyle(color: tokens.surfaceTextPrimary.color),
            ),
            SizedBox(height: tokens.spacingMd.value),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.surfacePrimary.color,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.radiusSmall.value),
                ),
              ),
              child: Text(
                'Complete Purchase',
                style: TextStyle(color: tokens.surfaceTextPrimary.color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
