@Tags(['golden'])
library;

import 'package:checkout_mfe/checkout_module.dart';
import 'package:facetd_tokens_flutter/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(loadGoldenFonts);

  for (final (theme, tokens, dark) in goldenThemes) {
    testWidgets('checkout ($theme)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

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

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('checkout_$theme.png'),
      );
    });
  }
}
