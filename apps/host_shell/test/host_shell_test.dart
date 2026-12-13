import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:host_shell/main.dart';

void main() {
  testWidgets('Showcase dashboard renders and toggles theme presets', (
    tester,
  ) async {
    final bus = MicroContractBus();
    final registry = buildHostRegistry(bus);

    await tester.pumpWidget(ShowcaseHostApp(registry: registry));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Microfrontend Showcase'), findsOneWidget);
    expect(find.text('W3C Design Token Hot-Swapper'), findsOneWidget);
    expect(find.text('Browse Product Catalog MFE'), findsOneWidget);
    expect(find.text('Verified Isolate Receipts'), findsOneWidget);
    expect(find.text('Cyberpunk Neon'), findsOneWidget);
    expect(find.text('Dark Baseline'), findsOneWidget);

    // Switch theme to Cyberpunk Neon (ThemeData changes animate for 200ms).
    await tester.tap(find.text('Cyberpunk Neon'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify theme changed successfully
    final choiceChip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Cyberpunk Neon'),
    );
    expect(choiceChip.selected, isTrue);

    // Dark Baseline preset uses the generated FacetdDesignTokens.dark() palette.
    await tester.tap(find.text('Dark Baseline'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final darkChip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Dark Baseline'),
    );
    expect(darkChip.selected, isTrue);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFF121212));

    // Test zero-copy isolate task execution
    final isolateButton = find.widgetWithText(
      ElevatedButton,
      'Run Isolate Task',
    );
    expect(isolateButton, findsOneWidget);
    await tester.ensureVisible(isolateButton);
    await tester.tap(isolateButton);
    await tester.pump();

    // Allow real isolate compute task to finish
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();

    expect(find.textContaining('Zero-Copy Checksum:'), findsOneWidget);
    expect(
      find.textContaining('Isolate Task Completed: Checksum'),
      findsOneWidget,
    );

    await registry.dispose();
    bus.dispose();
  });

  testWidgets(
    'Showcase dashboard renders MFE bundles panel and Mermaid graph',
    (tester) async {
      final bus = MicroContractBus();
      final registry = buildHostRegistry(bus);

      await tester.pumpWidget(ShowcaseHostApp(registry: registry));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(FacetdBundlesPanel), findsOneWidget);
      expect(find.text('MFE Bundles Status'), findsOneWidget);
      expect(find.text('catalog: FacetdIdle'), findsOneWidget);
      expect(find.text('checkout: FacetdIdle'), findsOneWidget);

      expect(find.text('Navigation Graph (Mermaid)'), findsOneWidget);
      expect(find.textContaining('flowchart TD'), findsOneWidget);
      expect(find.textContaining('mount_0_catalog_page'), findsOneWidget);

      await registry.dispose();
      bus.dispose();
    },
  );
}
