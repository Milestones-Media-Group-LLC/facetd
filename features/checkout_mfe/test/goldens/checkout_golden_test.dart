@Tags(['golden'])
library;

import 'package:checkout_mfe/checkout_module.dart';
import 'package:design_tokens/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';

void main() {
  setUpAll(loadGoldenFonts);

  for (final (theme, tokens, dark) in goldenThemes) {
    testWidgets('checkout ($theme)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      final federation = $CheckoutModuleFederation(scope);

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: tokenTheme(tokens, dark: dark),
          home: Builder(
            builder: (context) =>
                federation.handleRoute('/checkout/cart_42', context)!,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('checkout_$theme.png'),
      );

      await scope.dispose();
      bus.dispose();
    });
  }
}
