import 'package:material_ui/material_ui.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_tokens_flutter/tokens/default.tokens.g.dart';

part 'checkout_module.mfe.g.dart';

@MicroFrontend('checkout')
class CheckoutModule {
  /// Carts that have already thrown their one simulated fault. Lets the
  /// `?fault=true` route demonstrate `MicroBoundary` retry recovery: the first
  /// build throws, the retried build succeeds.
  static final Set<String> _transientFaults = <String>{};

  /// Clears recorded transient faults (used by tests).
  static void resetTransientFaults() => _transientFaults.clear();

  /// Self-configuration hook invoked by `$CheckoutModuleFederation.registerOnBus`.
  ///
  /// Registers every `CheckoutIntent` handler this MFE owns so the host never
  /// duplicates checkout business logic; it only dispatches intents.
  static void onRegister(MicroContractBus bus) {
    bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>((
      intent,
    ) async {
      // Opens a checkout session for the cart. Payment is authorized by the
      // user inside the mounted route, which then fires [PaymentAuthorized].
      return MicroCompleted(CartModifiedResult(cartId: intent.cartId));
    });

    bus.registerIntentHandler<OneClickBuyIntent, CartModifiedResult>((
      intent,
    ) async {
      bus.fireEvent(
        PaymentAuthorized(
          transactionId:
              'oneclick_${intent.productId}_${DateTime.now().millisecondsSinceEpoch}',
        ),
      );
      return MicroCompleted(
        CartModifiedResult(cartId: 'cart_instant_${intent.productId}'),
      );
    });
  }

  @MicroRoute('/checkout/:cartId')
  static Widget checkoutPage(
    BuildContext context,
    @PathParam('cartId') String cartId, {
    @QueryParam('fault') bool fault = false,
  }) {
    if (fault && _transientFaults.add(cartId)) {
      throw StateError(
        'Simulated Checkout MFE Subtree Fault for Cart "$cartId"',
      );
    }

    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
      appBar: AppBar(
        title: Text(
          'Checkout MFE',
          style: tokens
              .resolveTypography(tokens.typographyHeadingMd)
              .copyWith(color: tokens.resolveSurface(tokens.surfaceOnPrimary)),
        ),
        backgroundColor: tokens.resolveSurface(tokens.surfacePrimary),
        foregroundColor: tokens.resolveSurface(tokens.surfaceOnPrimary),
        elevation: tokens.resolveElevation(tokens.elevationNone),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Material(
              color: tokens.resolveSurface(tokens.surfaceSurface),
              elevation: tokens.resolveElevation(tokens.elevationLow),
              borderRadius: BorderRadius.circular(
                tokens.resolveRadius(tokens.radiusMedium),
              ),
              child: Padding(
                padding: EdgeInsets.all(
                  tokens.resolveSpacing(tokens.spacingMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order Summary',
                      style: tokens
                          .resolveTypography(tokens.typographyHeadingMd)
                          .copyWith(
                            color: tokens.resolveSurface(
                              tokens.surfaceTextPrimary,
                            ),
                          ),
                    ),
                    SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
                    Text(
                      'Cart Identifier: $cartId',
                      style: tokens
                          .resolveTypography(tokens.typographyCaption)
                          .copyWith(
                            color: tokens.resolveSurface(
                              tokens.surfaceTextSecondary,
                            ),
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
            ),
            SizedBox(height: tokens.resolveSpacing(tokens.spacingMd)),
            const _OrderNoteField(),
            SizedBox(height: tokens.resolveSpacing(tokens.spacingLg)),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  // Payment authorization is a cross-MFE fact: broadcast it on
                  // the bus (receipt MFE, host telemetry) before leaving.
                  MicroScopeProvider.maybeOf(context)?.bus.fireEvent(
                    PaymentAuthorized(
                      transactionId:
                          'tx_${cartId}_${DateTime.now().millisecondsSinceEpoch}',
                    ),
                  );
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
                  style: tokens
                      .resolveTypography(tokens.typographyBodyMd)
                      .copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.resolveSurface(tokens.surfaceOnPrimary),
                      ),
                ),
              ),
            ),
            SizedBox(height: tokens.resolveSpacing(tokens.spacingSm)),
            SizedBox(
              width: double.infinity,
              height: 48,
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
                  style: tokens
                      .resolveTypography(tokens.typographyBodyMd)
                      .copyWith(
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
    final style = tokens
        .resolveTypography(tokens.typographyBodyMd)
        .copyWith(
          fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          color: tokens.resolveSurface(tokens.surfaceTextPrimary),
        );
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: tokens.resolveSpacing(tokens.spacingSm) / 2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

/// Free-text delivery note for the cart; restored after process death and
/// keyed by the checkout route, so each cart keeps its own draft.
class _OrderNoteField extends StatefulWidget {
  const _OrderNoteField();

  @override
  State<_OrderNoteField> createState() => _OrderNoteFieldState();
}

class _OrderNoteFieldState extends MicroRestorableState<_OrderNoteField> {
  final RestorableTextEditingController _note =
      RestorableTextEditingController();

  @override
  String get restorationKey => 'order-note';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_note, 'note');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return TextField(
      controller: _note.value,
      maxLines: 2,
      style: tokens
          .resolveTypography(tokens.typographyBodyMd)
          .copyWith(color: tokens.resolveSurface(tokens.surfaceTextPrimary)),
      decoration: InputDecoration(
        labelText: 'Order note',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            tokens.resolveRadius(tokens.radiusSmall),
          ),
        ),
      ),
    );
  }
}
