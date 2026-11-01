import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_annotations/mfe_annotations.dart';
import 'package:checkout_contract/checkout_contract.dart';
import 'package:host_shell/main.dart';

void main() {
  testWidgets('Showcase dashboard renders and toggles theme presets', (tester) async {
    final bus = MicroContractBus();

    bus.registerIntentHandler<StartCheckoutIntent, CartModifiedResult>((
      intent,
    ) async {
      return MicroCompleted(CartModifiedResult(cartId: intent.cartId));
    });

    await tester.pumpWidget(ShowcaseHostApp(bus: bus));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Microfrontend Showcase'), findsOneWidget);
    expect(find.text('W3C Design Token Hot-Swapper'), findsOneWidget);
    expect(find.text('Cyberpunk Neon'), findsOneWidget);

    // Switch theme to Cyberpunk Neon
    await tester.tap(find.text('Cyberpunk Neon'));
    await tester.pump(const Duration(milliseconds: 200));

    // Verify theme changed successfully
    final choiceChip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Cyberpunk Neon'));
    expect(choiceChip.selected, isTrue);

    // Test zero-copy isolate task execution
    final isolateButton = find.widgetWithText(ElevatedButton, 'Run Isolate Task');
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
    expect(find.textContaining('Isolate Task Completed: Checksum'), findsOneWidget);

    bus.dispose();
  });
}
