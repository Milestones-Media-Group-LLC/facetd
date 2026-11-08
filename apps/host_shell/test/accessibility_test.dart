import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:host_shell/main.dart';
import 'package:mfe_core/mfe_core.dart';

void main() {
  for (final preset in [ThemePreset.baseline, ThemePreset.dark]) {
    testWidgets('dashboard meets accessibility guidelines (${preset.label})', (tester) async {
      // Tall enough to lay out (and so contrast-check) every dashboard section.
      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final semantics = tester.ensureSemantics();
      final bus = MicroContractBus();
      final registry = buildHostRegistry(bus);

      await tester.pumpWidget(ShowcaseHostApp(registry: registry));
      await tester.pump(const Duration(milliseconds: 200));
      if (preset != ThemePreset.baseline) {
        await tester.tap(find.text(preset.label));
        // App theme animates first; each button's own AnimatedTheme only
        // starts once it sees the final theme, so pump several frames.
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
      }

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      semantics.dispose();
      await registry.dispose();
      bus.dispose();
    });
  }
}
