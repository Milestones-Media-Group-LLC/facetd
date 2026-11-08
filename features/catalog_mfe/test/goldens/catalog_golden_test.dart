@Tags(['golden'])
library;

import 'package:catalog_contract/catalog_contract.dart';
import 'package:catalog_mfe/catalog_module.dart';
import 'package:design_tokens/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';

void main() {
  setUpAll(loadGoldenFonts);

  late MicroContractBus bus;
  late DefaultMicroScope scope;
  late $CatalogModuleFederation federation;

  setUp(() {
    bus = MicroContractBus();
    scope = DefaultMicroScope(bus: bus);
    federation = $CatalogModuleFederation(scope)..registerOnBus(bus);
  });

  tearDown(() async {
    await scope.dispose();
    bus.dispose();
  });

  for (final (theme, tokens, dark) in goldenThemes) {
    for (final (screen, route) in [
      ('catalog_list', CatalogRoutes.catalog),
      ('product_modal', CatalogRoutes.product('p-watch')),
    ]) {
      testWidgets('$screen ($theme)', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: tokenTheme(tokens, dark: dark),
            home: Builder(
              builder: (context) => federation.handleRoute(route, context)!,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('${screen}_$theme.png'),
        );
      });
    }
  }
}
