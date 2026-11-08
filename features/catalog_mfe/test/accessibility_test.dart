import 'package:catalog_contract/catalog_contract.dart';
import 'package:catalog_mfe/catalog_module.dart';
import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';

/// Mirrors the host theme: Material defaults derive from the token palette.
ThemeData _themeFor(MfeDesignTokens tokens, {required bool dark}) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: tokens.resolveSurface(tokens.surfacePrimary),
    brightness: dark ? Brightness.dark : Brightness.light,
    surface: tokens.resolveSurface(tokens.surfaceSurface),
  ),
  scaffoldBackgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
  extensions: [tokens],
);

Future<void> _expectAccessible(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

void main() {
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

  for (final (name, tokens, dark) in [
    ('baseline', MfeDesignTokens.baseline(), false),
    ('dark', MfeDesignTokens.dark(), true),
  ]) {
    for (final route in [CatalogRoutes.catalog, CatalogRoutes.product('p-watch')]) {
      testWidgets('$route meets accessibility guidelines ($name)', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            theme: _themeFor(tokens, dark: dark),
            home: Builder(builder: (context) => federation.handleRoute(route, context)!),
          ),
        );
        await tester.pumpAndSettle();

        await _expectAccessible(tester);
        semantics.dispose();
      });
    }
  }
}
