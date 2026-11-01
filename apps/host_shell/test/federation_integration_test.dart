import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:host_shell/main.dart';

void main() {
  group('Federation Integration Test', () {
    testWidgets('Host shell lazy-loads checkout_mfe, handles intent, and mounts route', (tester) async {
      final bus = MicroContractBus();
      PaymentAuthorized? capturedEvent;

      bus.on<PaymentAuthorized>().listen((event) {
        capturedEvent = event;
      });

      bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>((intent) async {
        bus.fireEvent(PaymentAuthorized(transactionId: 'tx_${intent.cartId}'));
        return MicroCompleted(CartModifiedResult(cartId: intent.cartId));
      });

      await tester.pumpWidget(ShowcaseHostApp(bus: bus));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Microfrontend Showcase'), findsOneWidget);

      // Dispatch intent
      final dispatchBtn = find.text('Dispatch Checkout Intent');
      await tester.ensureVisible(dispatchBtn);
      await tester.tap(dispatchBtn);
      await tester.pump(const Duration(milliseconds: 200));

      expect(capturedEvent, isNotNull);
      expect(capturedEvent?.transactionId, 'tx_cart_premium_99');

      // Navigate to deferred route
      final mountBtn = find.text('Mount MFE Route');
      await tester.ensureVisible(mountBtn);
      await tester.tap(mountBtn);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Checkout MFE'), findsOneWidget);
      expect(find.text('Cart Identifier: cart_premium_99'), findsOneWidget);
      expect(find.text('Authorize Payment (\$173.42)'), findsOneWidget);

      await tester.tap(find.text('Authorize Payment (\$173.42)'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // Popped back to Host Shell
      expect(find.text('Microfrontend Showcase'), findsOneWidget);

      bus.dispose();
    });

    testWidgets('Simulated MFE route crash is isolated by MicroBoundary without crashing Host Shell', (tester) async {
      final bus = MicroContractBus();

      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exception.toString().contains('Simulated Checkout MFE Subtree Fault')) {
          return;
        }
        originalOnError?.call(details);
      };

      await tester.pumpWidget(ShowcaseHostApp(bus: bus));
      await tester.pump(const Duration(milliseconds: 200));

      // Navigate to simulated fault route
      final faultBtn = find.text('Simulate Fault');
      await tester.ensureVisible(faultBtn);
      await tester.tap(faultBtn);

      // Pump to trigger route transition and build
      await tester.pump(const Duration(milliseconds: 300));
      // Pump post-frame callback
      await tester.pump(Duration.zero);
      // Pump rebuild with error UI
      await tester.pump(const Duration(milliseconds: 300));

      FlutterError.onError = originalOnError;

      // MicroBoundary should have caught the exception and displayed the fallback card
      expect(find.text('MicroFrontend Error'), findsOneWidget);

      bus.dispose();
    });
  });
}
