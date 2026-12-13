import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_flutter/facetd_flutter.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:facetd_ui_flutter/facetd_ui_flutter.dart';

final class _DemoState {
  final String text;
  final List<String> items;
  final String? error;

  const _DemoState({this.text = '', this.items = const <String>[], this.error});
}

final class _DemoController extends FacetdViewController<_DemoState> {
  _DemoController(FacetdViewContext context)
    : super(context, const _DemoState());

  bool disposed = false;

  @override
  void init() {
    onDispose(() {
      disposed = true;
    });
  }

  void setText(String next) => emit(_DemoState(text: next, items: state.items));

  void submit() {
    final trimmed = state.text.trim();
    if (trimmed.isEmpty) {
      emit(_DemoState(text: state.text, items: state.items, error: 'Required'));
      return;
    }
    emit(_DemoState(text: '', items: <String>[...state.items, trimmed]));
  }

  @override
  FacetdNode build(_DemoState state) {
    return FacetdScaffold(
      title: 'Demo',
      showBackButton: true,
      actions: const <FacetdNode>[FacetdBadge(label: 'Live')],
      body: FacetdCenteredContainer(
        padding: FacetdSpacingRole.md,
        child: FacetdCard(
          child: FacetdColumn(
            gap: FacetdSpacingRole.sm,
            scrollable: true,
            children: <FacetdNode>[
              FacetdTextField(
                fieldKey: 'entry',
                label: 'Entry',
                value: state.text,
                errorText: state.error,
                onChanged: setText,
                onSubmitted: (_) => submit(),
              ),
              FacetdRow(
                gap: FacetdSpacingRole.sm,
                children: <FacetdNode>[
                  FacetdButton(
                    label: 'Save',
                    icon: FacetdIcon.add,
                    onPressed: submit,
                  ),
                  const FacetdButton(
                    label: 'Outline',
                    variant: FacetdButtonVariant.outlined,
                  ),
                ],
              ),
              const FacetdDivider(),
              const FacetdCustomSlot(
                slotId: 'custom-slot',
                fallback: FacetdText('Default Slot'),
              ),
              for (final item in state.items)
                FacetdListTile(
                  leadingIcon: FacetdIcon.checkCircleOutline,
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
    'FacetdFlutterViewHost renders primitives, clears controlled field, and resolves slots',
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
            extensions: <ThemeExtension<dynamic>>[
              FacetdDesignTokens.baseline(),
            ],
          ),
          home: MicroScopeProvider(
            scope: scope,
            child: FacetdFlutterViewHost<_DemoState>(
              controllerFactory: (ctx) {
                created = _DemoController(ctx);
                return created;
              },
              customSlots: <String, FacetdFlutterCustomSlotBuilder>{
                'custom-slot': (context, props) =>
                    const Text('Custom Override'),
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

  testWidgets(
    'FacetdButton inherits typographyBodyMd fontFamily and fallback from tokens',
    (tester) async {
      final tokens = FacetdDesignTokens.fromRemoteJson(<String, dynamic>{
        r'$extensions': <String, dynamic>{
          'facetd': <String, dynamic>{'fontPackage': 'jf_design'},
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
              body: renderFacetdNodeToFlutter(
                context,
                const FacetdColumn(
                  children: <FacetdNode>[
                    FacetdButton(label: 'Filled'),
                    FacetdButton(
                      label: 'Outlined',
                      variant: FacetdButtonVariant.outlined,
                    ),
                    FacetdButton(
                      label: 'Text',
                      variant: FacetdButtonVariant.text,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final filled = tester.widget<FilledButton>(find.byType(FilledButton));
      final outlined = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      final textBtn = tester.widget<TextButton>(find.byType(TextButton));

      expect(
        filled.style?.textStyle?.resolve(const <WidgetState>{})?.fontFamily,
        'packages/jf_design/Inter',
      );
      expect(
        filled.style?.textStyle
            ?.resolve(const <WidgetState>{})
            ?.fontFamilyFallback,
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
    },
  );

  testWidgets(
    'FacetdButton and FacetdListTile preserve onPressed and onTap in Flutter when href is set',
    (tester) async {
      var buttonPressed = 0;
      var tileTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            extensions: <ThemeExtension<dynamic>>[
              FacetdDesignTokens.baseline(),
            ],
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: renderFacetdNodeToFlutter(
                context,
                FacetdColumn(
                  children: <FacetdNode>[
                    FacetdButton(
                      label: 'All devotionals',
                      href: '/devotionals',
                      onPressed: () => buttonPressed++,
                    ),
                    FacetdListTile(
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
