import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:host_shell/main.dart';

void main() {
  testWidgets('Host shell can dispatch StartCheckoutIntent', (tester) async {
    final bus = MicroContractBus();

    // Mock the MFE module handling
    bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>((
      intent,
    ) async {
      return MicroCompleted(CartModifiedResult(cartId: intent.cartId));
    });

    await tester.pumpWidget(HostShellApp(bus: bus));

    expect(find.text('Host Shell'), findsOneWidget);
    expect(find.text('Start Checkout'), findsOneWidget);

    await tester.tap(find.text('Start Checkout'));

    // Wait for the SnackBar animation to complete
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('Checkout successful for cart: cart_123'), findsOneWidget);
  });
}
