import 'package:checkout_mfe/checkout_module.dart';
import 'package:facetd_tokens_flutter/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _expectAccessible(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

void main() {
  for (final (name, tokens, dark) in goldenThemes) {
    testWidgets('checkout meets accessibility guidelines ($name)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      try {
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: tokenTheme(tokens, dark: dark),
            home: Builder(
              builder: (context) =>
                  CheckoutModule.checkoutPage(context, 'cart_42'),
            ),
          ),
        );
        await tester.pump();
        await _expectAccessible(tester);
      } finally {
        semantics.dispose();
      }
    });
  }
}
