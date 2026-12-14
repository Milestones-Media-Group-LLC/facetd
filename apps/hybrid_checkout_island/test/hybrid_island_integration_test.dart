import 'package:checkout_contract/checkout_contract.dart';
import 'package:facetd_core/facetd_core.dart';
import 'package:facetd_runtime/facetd_runtime.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hybrid_checkout_island/island_app.dart';
import 'package:hybrid_island_bridge/hybrid_island_bridge.dart';

void main() {
  setUpAll(warmUpHybridCheckoutIsland);

  testWidgets(
    'deferred checkout_mfe loads on demand only when shell grants checkout.access '
    'and exchanges StartCheckoutIntent + PaymentAuthorized across the wire bridge',
    (tester) async {
      final pair = InMemoryIslandTransportPair();
      final shellBus = MicroContractBus();
      final shellGrants = RuntimeCapabilityGrantController();

      final shellBridge = HybridShellBridge(
        bus: shellBus,
        grantController: shellGrants,
        transport: pair.shell,
      );

      final islandSession = HybridCheckoutIslandSession(
        initialRoute: '/',
        transport: pair.island,
      );

      addTearDown(() async {
        await shellBridge.dispose();
        await islandSession.dispose();
        await pair.close();
        shellBus.dispose();
      });

      await tester.pumpWidget(HybridCheckoutIslandApp(session: islandSession));
      await tester.pump();

      // Before navigation to /checkout/:cartId, checkout_mfe is NOT loaded.
      expect(islandSession.app.registry.isLoaded('checkout'), isFalse);
      expect(find.text('Checkout Island Standby'), findsOneWidget);

      // Navigate to /checkout/cart_e2e while shell has NOT granted checkout.access.
      islandSession.routerConfig.delegate.push(CheckoutRoutes.cart('cart_e2e'));
      await tester.pump();
      await tester.pump();

      // ACL denies the route synchronously and never loads checkout_mfe.
      expect(islandSession.app.registry.isLoaded('checkout'), isFalse);
      expect(find.textContaining('checkout.access'), findsWidgets);

      // Shell grants checkout.access -> pushed over wire -> island loads checkout_mfe!
      shellGrants.grant(checkoutAccessCapability);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();

      expect(islandSession.app.registry.isLoaded('checkout'), isTrue);
      expect(find.text('Checkout MFE'), findsOneWidget);
      expect(find.text('Order Summary'), findsOneWidget);

      // Shell dispatches StartCheckoutIntent over its bus -> wire -> CheckoutModule.
      final future = shellBus.dispatch<StartCheckoutIntent, CheckoutResult>(
        StartCheckoutIntent(cartId: 'cart_e2e'),
      );
      await tester.pump();
      final resolution = await future;
      expect(
        resolution,
        isA<MicroCompleted<CheckoutResult>>(),
        reason: resolution is MicroFaulted<CheckoutResult>
            ? 'Faulted with: ${resolution.error}'
            : '$resolution',
      );
      final result =
          (resolution as MicroCompleted<CheckoutResult>).result
              as CartModifiedResult;
      expect(result.cartId, 'cart_e2e');

      // Listen on shell bus for PaymentAuthorized coming back from the Flutter widget.
      final authorizedEvents = <PaymentAuthorized>[];
      final sub = shellBus.on<PaymentAuthorized>().listen(authorizedEvents.add);
      addTearDown(sub.cancel);

      // Tap "Authorize Payment ($173.42)" inside the real Flutter CheckoutModule route.
      final authorizeButton = find.textContaining('Authorize Payment');
      expect(authorizeButton, findsOneWidget);
      await tester.ensureVisible(authorizeButton);
      await tester.tap(authorizeButton);
      await tester.pumpAndSettle();

      expect(authorizedEvents, hasLength(1));
      expect(authorizedEvents.single.transactionId, contains('tx_cart_e2e_'));

      // Re-open checkout route and verify shell revocation syncs across wire!
      islandSession.routerConfig.delegate.push(CheckoutRoutes.cart('cart_e2e'));
      await tester.pumpAndSettle();
      expect(find.text('Checkout MFE'), findsOneWidget);

      shellGrants.deny(checkoutAccessCapability);
      await tester.pumpAndSettle();

      expect(find.text('Checkout MFE'), findsNothing);
      expect(find.textContaining('checkout.access'), findsWidgets);
    },
  );
}
