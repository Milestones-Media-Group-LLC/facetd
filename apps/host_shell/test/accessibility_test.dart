import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:host_shell/main.dart';
import 'package:facetd_flutter/facetd_flutter.dart';

void main() {
  for (final preset in [ThemePreset.baseline, ThemePreset.dark]) {
    testWidgets('dashboard meets accessibility guidelines (${preset.label})', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      final bus = MicroContractBus();
      final registry = buildHostRegistry(bus);
      addTearDown(() async {
        await registry.dispose();
        bus.dispose();
      });

      try {
        await tester.pumpWidget(ShowcaseHostApp(registry: registry));
        await tester.pump(const Duration(milliseconds: 200));
        if (preset != ThemePreset.baseline) {
          await tester.tap(find.text(preset.label));
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
        }

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
    });
  }
}
