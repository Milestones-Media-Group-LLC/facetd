import 'package:catalog_mfe/catalog_module.dart';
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
    for (final (screen, build) in <(String, Widget Function(BuildContext))>[
      ('catalog', CatalogModule.catalogPage),
      ('product', (context) => CatalogModule.productPage(context, 'p-watch')),
    ]) {
      testWidgets('$screen meets accessibility guidelines ($name)', (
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
              home: Builder(builder: build),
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
}
