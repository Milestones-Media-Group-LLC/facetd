@Tags(['golden'])
library;

import 'package:catalog_mfe/catalog_module.dart';
import 'package:facetd_tokens_flutter/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(loadGoldenFonts);

  for (final (theme, tokens, dark) in goldenThemes) {
    for (final (screen, build) in <(String, Widget Function(BuildContext))>[
      ('catalog_list', CatalogModule.catalogPage),
      (
        'product_modal',
        (context) => CatalogModule.productPage(context, 'p-watch'),
      ),
    ]) {
      testWidgets('$screen ($theme)', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            restorationScopeId: 'golden',
            theme: tokenTheme(tokens, dark: dark),
            home: Builder(builder: build),
          ),
        );
        await tester.pump();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${screen}_$theme.png'),
        );
      });
    }
  }
}
