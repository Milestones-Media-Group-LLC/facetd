import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:checkout_mfe/checkout_module.dart';

void main() {
  group('CheckoutModule', () {
    testWidgets('renders checkout page with semantic design tokens and cartId', (tester) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      final federation = $CheckoutModuleFederation(scope);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: [MfeDesignTokens.baseline()],
          ),
          home: Builder(
            builder: (context) {
              return federation.handleRoute('/checkout/cart_999', context)!;
            },
          ),
        ),
      );

      expect(find.text('Checkout MFE'), findsOneWidget);
      expect(find.text('Cart Identifier: cart_999'), findsOneWidget);
      expect(find.text('Authorize Payment (\$173.42)'), findsOneWidget);

      await tester.tap(find.text('Authorize Payment (\$173.42)'));
      await tester.pumpAndSettle();

      await scope.dispose();
      bus.dispose();
    });

    testWidgets('onGenerateRoute routes to checkout page inside MicroBoundary', (tester) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      final federation = $CheckoutModuleFederation(scope);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: [MfeDesignTokens.baseline()],
          ),
          initialRoute: '/checkout/cart_abc',
          onGenerateRoute: federation.onGenerateRoute,
        ),
      );

      expect(find.text('Checkout MFE'), findsOneWidget);
      expect(find.text('Cart Identifier: cart_abc'), findsOneWidget);

      await scope.dispose();
      bus.dispose();
    });
  });
}
