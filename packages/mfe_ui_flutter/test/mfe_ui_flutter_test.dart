import 'package:mfe_tokens_flutter/mfe_tokens_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfe_core/mfe_core.dart';
import 'package:mfe_ui/mfe_ui.dart';
import 'package:mfe_ui_flutter/mfe_ui_flutter.dart';

final class _DemoState {
  final String text;
  final List<String> items;
  final String? error;

  const _DemoState({
    this.text = '',
    this.items = const <String>[],
    this.error,
  });
}

final class _DemoController extends MfeViewController<_DemoState> {
  _DemoController(MfeViewContext context) : super(context, const _DemoState());

  bool disposed = false;

  @override
  void init() {
    onDispose(() {
      disposed = true;
    });
  }

  void setText(String next) =>
      emit(_DemoState(text: next, items: state.items));

  void submit() {
    final trimmed = state.text.trim();
    if (trimmed.isEmpty) {
      emit(_DemoState(text: state.text, items: state.items, error: 'Required'));
      return;
    }
    emit(_DemoState(text: '', items: <String>[...state.items, trimmed]));
  }

  @override
  MfeNode build(_DemoState state) {
    return MfeScaffold(
      title: 'Demo',
      showBackButton: true,
      actions: const <MfeNode>[MfeBadge(label: 'Live')],
      body: MfeCenteredContainer(
        padding: MfeSpacingRole.md,
        child: MfeCard(
          child: MfeColumn(
            gap: MfeSpacingRole.sm,
            scrollable: true,
            children: <MfeNode>[
              MfeTextField(
                fieldKey: 'entry',
                label: 'Entry',
                value: state.text,
                errorText: state.error,
                onChanged: setText,
                onSubmitted: (_) => submit(),
              ),
              MfeRow(
                gap: MfeSpacingRole.sm,
                children: <MfeNode>[
                  MfeButton(
                    label: 'Save',
                    icon: MfeIcon.add,
                    onPressed: submit,
                  ),
                  const MfeButton(
                    label: 'Outline',
                    variant: MfeButtonVariant.outlined,
                  ),
                ],
              ),
              const MfeDivider(),
              const MfeCustomSlot(
                slotId: 'custom-slot',
                fallback: MfeText('Default Slot'),
              ),
              for (final item in state.items)
                MfeListTile(
                  leadingIcon: MfeIcon.checkCircleOutline,
                  title: item,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

void main() {
  testWidgets(
    'MfeFlutterViewHost renders primitives, clears controlled field, and resolves slots',
    (tester) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      addTearDown(() async {
        await scope.dispose();
        bus.dispose();
      });

      late _DemoController created;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            extensions: <ThemeExtension<dynamic>>[MfeDesignTokens.baseline()],
          ),
          home: MicroScopeProvider(
            scope: scope,
            child: MfeFlutterViewHost<_DemoState>(
              controllerFactory: (ctx) {
                created = _DemoController(ctx);
                return created;
              },
              customSlots: <String, MfeFlutterCustomSlotBuilder>{
                'custom-slot': (context, props) => const Text('Custom Override'),
              },
            ),
          ),
        ),
      );

      expect(find.text('Demo'), findsOneWidget);
      expect(find.text('Live'), findsOneWidget);
      expect(find.text('Custom Override'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Required'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('entry')), 'Hello MFE');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(find.text('Hello MFE'), findsWidgets);
      final field = tester.widget<TextField>(find.byKey(const Key('entry')));
      expect(field.controller?.text, isEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(created.disposed, isTrue);
    },
  );

  testWidgets('MfeButton inherits typographyBodyMd fontFamily and fallback from tokens', (
    tester,
  ) async {
    final tokens = MfeDesignTokens.fromRemoteJson(<String, dynamic>{
      r'$extensions': <String, dynamic>{
        'mfe': <String, dynamic>{'fontPackage': 'jf_design'},
      },
      'semantic.typography.bodyMd': <String, dynamic>{
        'fontFamily': <String>['Inter', 'sans-serif'],
        'fontSize': '16px',
      },
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: tokens.toThemeData(),
        home: Builder(
          builder: (context) => Scaffold(
            body: renderMfeNodeToFlutter(
              context,
              const MfeColumn(
                children: <MfeNode>[
                  MfeButton(label: 'Filled'),
                  MfeButton(label: 'Outlined', variant: MfeButtonVariant.outlined),
                  MfeButton(label: 'Text', variant: MfeButtonVariant.text),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final filled = tester.widget<FilledButton>(find.byType(FilledButton));
    final outlined = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
    final textBtn = tester.widget<TextButton>(find.byType(TextButton));

    expect(
      filled.style?.textStyle?.resolve(const <WidgetState>{})?.fontFamily,
      'packages/jf_design/Inter',
    );
    expect(
      filled.style?.textStyle?.resolve(const <WidgetState>{})?.fontFamilyFallback,
      const <String>['sans-serif'],
    );
    expect(
      outlined.style?.textStyle?.resolve(const <WidgetState>{})?.fontFamily,
      'packages/jf_design/Inter',
    );
    expect(
      textBtn.style?.textStyle?.resolve(const <WidgetState>{})?.fontFamily,
      'packages/jf_design/Inter',
    );
  });

  testWidgets(
    'MfeButton and MfeListTile preserve onPressed and onTap in Flutter when href is set',
    (tester) async {
      var buttonPressed = 0;
      var tileTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            extensions: <ThemeExtension<dynamic>>[MfeDesignTokens.baseline()],
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: renderMfeNodeToFlutter(
                context,
                MfeColumn(
                  children: <MfeNode>[
                    MfeButton(
                      label: 'All devotionals',
                      href: '/devotionals',
                      onPressed: () => buttonPressed++,
                    ),
                    MfeListTile(
                      title: 'Steadfast Under Pressure',
                      subtitle: 'Romans 8:28',
                      href: '/devotionals/steadfast-under-pressure',
                      onTap: () => tileTapped++,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('All devotionals'));
      await tester.pump();
      expect(buttonPressed, 1);

      await tester.tap(find.text('Steadfast Under Pressure'));
      await tester.pump();
      expect(tileTapped, 1);
    },
  );
}
