import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_annotations/facetd_annotations.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_tokens_flutter/tokens/default.tokens.g.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:checkout_mfe/checkout_module.dart';
import 'package:checkout_mfe/checkout_module.descriptor.g.dart';

void main() {
  late MicroContractBus bus;
  late DefaultMicroScope scope;
  late $CheckoutModuleFederation federation;

  setUp(() {
    CheckoutModule.resetTransientFaults();
    bus = MicroContractBus();
    scope = DefaultMicroScope(bus: bus);
    federation = $CheckoutModuleFederation(scope);
  });

  tearDown(() async {
    await scope.dispose();
    bus.dispose();
  });

  Widget routeWidget(String path) {
    final page = federation.buildPage(RouteSettings(name: path))!;
    return (page as MicroPage<Object?>).child;
  }

  Widget host({required Widget home}) => Builder(
    builder: (outerContext) => MaterialApp(
      theme: ThemeData(extensions: [FacetdDesignTokens.baseline()]),
      home: home,
      onGenerateRoute: (settings) =>
          federation.buildPage(settings)?.createRoute(outerContext),
    ),
  );

  group('CheckoutModule', () {
    test('federation metadata', () {
      expect($CheckoutModuleFederation.mfeId, 'checkout');
      expect($CheckoutModuleFederation.routePatterns, ['/checkout/:cartId']);
      expect($CheckoutModuleFederation.routeTransitions, {
        '/checkout/:cartId': MicroTransition.native,
      });
    });

    test('builders keys match descriptor node ids', () {
      expect(
        federation.builders.keys,
        checkoutDescriptor.nodes.map((node) => node.id),
      );
      expect(
        $CheckoutModuleFederation.nodeIds,
        checkoutDescriptor.nodes.map((node) => node.id).toSet(),
      );
      expect(
        checkoutDescriptor.moduleUri,
        'package:checkout_mfe/checkout_module.dart',
      );
      expect(checkoutDescriptor.intents, {
        StartCheckoutIntent,
        OneClickBuyIntent,
      });
      final page = checkoutDescriptor.nodes.single as PageNodeSpec;
      expect(page.id, 'checkoutPage');
      expect(page.parent, isNull);
      expect(page.segments, [
        const LiteralSegment('checkout'),
        const ParamSegment('cartId'),
      ]);
    });

    test('onRegister owns StartCheckoutIntent and OneClickBuyIntent', () async {
      federation.registerOnBus(bus);
      final payments = <PaymentAuthorized>[];
      bus.on<PaymentAuthorized>().listen(payments.add);

      final started = await bus
          .dispatch<StartCheckoutIntent, CartModifiedResult>(
            StartCheckoutIntent(cartId: 'cart_1'),
          );
      expect(started, isA<MicroCompleted<CartModifiedResult>>());
      expect(
        (started as MicroCompleted<CartModifiedResult>).result.cartId,
        'cart_1',
      );

      final bought = await bus.dispatch<OneClickBuyIntent, CartModifiedResult>(
        OneClickBuyIntent(productId: 'sku-9'),
      );
      expect(
        (bought as MicroCompleted<CartModifiedResult>).result.cartId,
        'cart_instant_sku-9',
      );

      await Future<void>.delayed(Duration.zero);
      expect(payments, hasLength(1));
      expect(payments.single.transactionId, startsWith('oneclick_sku-9_'));
    });

    testWidgets(
      'renders checkout page with semantic design tokens and fires PaymentAuthorized on authorize',
      (tester) async {
        final payments = <PaymentAuthorized>[];
        bus.on<PaymentAuthorized>().listen(payments.add);

        await tester.pumpWidget(host(home: routeWidget('/checkout/cart_999')));

        expect(find.text('Checkout MFE'), findsOneWidget);
        expect(find.text('Cart Identifier: cart_999'), findsOneWidget);
        expect(find.text('Authorize Payment (\$173.42)'), findsOneWidget);

        await tester.tap(find.text('Authorize Payment (\$173.42)'));
        await tester.pumpAndSettle();

        expect(payments, hasLength(1));
        expect(payments.single.transactionId, startsWith('tx_cart_999_'));
      },
    );

    testWidgets('buildPage routes to checkout page inside MicroBoundary', (
      tester,
    ) async {
      await tester.pumpWidget(
        Builder(
          builder: (outerContext) => MaterialApp(
            theme: ThemeData(extensions: [FacetdDesignTokens.baseline()]),
            initialRoute: '/checkout/cart_abc',
            onGenerateRoute: (settings) =>
                federation.buildPage(settings)?.createRoute(outerContext),
          ),
        ),
      );

      expect(find.text('Checkout MFE'), findsOneWidget);
      expect(find.text('Cart Identifier: cart_abc'), findsOneWidget);
      expect(
        find.byType(MicroBoundary<MicroIntent, MicroResult>),
        findsOneWidget,
      );
      expect(
        federation.buildPage(const RouteSettings(name: '/checkout/x')),
        isA<MicroPage<Object?>>(),
      );
    });

    testWidgets(
      '?fault=true throws once and recovers through MicroBoundary retry',
      (tester) async {
        await tester.pumpWidget(
          host(home: routeWidget('/checkout/cart_flaky?fault=true')),
        );
        await tester.pumpAndSettle();

        expect(find.text('This section stopped working'), findsOneWidget);
        expect(
          find.textContaining('Simulated Checkout MFE Subtree Fault'),
          findsOneWidget,
        );
        expect(find.text('Checkout MFE'), findsNothing);

        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(find.text('This section stopped working'), findsNothing);
        expect(find.text('Cart Identifier: cart_flaky'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('the order note survives restartAndRestore', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        restorationScopeId: 'app',
        theme: ThemeData(extensions: [FacetdDesignTokens.baseline()]),
        home: routeWidget('/checkout/cart_42'),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Leave at the door');
    await tester.pump();

    await tester.restartAndRestore();

    expect(find.text('Cart Identifier: cart_42'), findsOneWidget);
    expect(find.text('Leave at the door'), findsOneWidget);
  });
}
