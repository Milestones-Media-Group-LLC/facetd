import 'package:design_tokens_core/design_tokens_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';
import 'package:mfe_jaspr/mfe_jaspr.dart';
import 'package:mfe_runtime/mfe_runtime.dart';
import 'package:mfe_ui/mfe_ui.dart';
import 'package:mfe_ui_jaspr/mfe_ui_jaspr.dart';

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
                  subtitle: 'Completed',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

void main() {
  test('mfeUiStylesheet emits DTCG variables and Material 3 CSS classes', () {
    final css = mfeUiStylesheet();
    expect(css, contains('--mfe-surface-primary:'));
    expect(css, contains('[data-mfe-theme="dark"]'));
    expect(css, contains('.mfe-scaffold'));
    expect(css, contains('.mfe-app-bar'));
    expect(css, contains('.mfe-card'));
    expect(css, contains('.mfe-btn-filled'));
    expect(css, contains('.mfe-field-input'));
  });

  testComponents(
    'MfeJasprViewHost renders primitives, handles input/click/submit, custom slots, and theme provider',
    (tester) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      addTearDown(() async {
        await scope.dispose();
        bus.dispose();
      });

      late _DemoController created;

      tester.pumpComponent(
        MfeJasprThemeProvider(
          tokens: MfeCssDesignTokens.baseline(),
          darkTokens: MfeCssDesignTokens.dark(),
          child: JasprMicroScopeProvider(
            scope: scope,
            child: div(<Component>[
              mfeUiStyleElement(),
              MfeJasprViewHost<_DemoState>(
                controllerFactory: (ctx) {
                  created = _DemoController(ctx);
                  return created;
                },
                customSlots: <String, MfeJasprCustomSlotBuilder>{
                  'custom-slot': (ctx, props) =>
                      const span(<Component>[Component.text('Injected Slot')]),
                },
              ),
            ]),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Demo'), findsOneComponent);
      expect(find.text('Live'), findsOneComponent);
      expect(find.text('Injected Slot'), findsOneComponent);
      expect(find.text('Default Slot'), findsNothing);
      expect(find.tag('svg'), findsComponents);
      expect(find.tag('button'), findsComponents);

      await tester.click(
        find.ancestor(of: find.text('Save'), matching: find.tag('button')),
      );
      await tester.pump();
      expect(find.text('Required'), findsOneComponent);

      final fieldElement =
          find.byKey(const ValueKey<String>('field:entry')).evaluate().single;
      (fieldElement.component as input<String>).onInput?.call('Write tests');
      await tester.pump();

      await tester.click(
        find.ancestor(of: find.text('Save'), matching: find.tag('button')),
      );
      await tester.pump();

      expect(find.text('Required'), findsNothing);
      expect(find.text('Write tests'), findsOneComponent);
      expect(find.text('Completed'), findsOneComponent);
      expect(created.state.text, '');
    },
  );

  test('mfeUiStylesheet includes @font-face, quoted font stacks, and letter-spacing', () {
    final light = MfeCssDesignTokens.fromRemoteJson(<String, dynamic>{
      r'$extensions': <String, dynamic>{
        'mfe': <String, dynamic>{
          'fontFaces': <Map<String, dynamic>>[
            <String, dynamic>{
              'family': 'Source Serif 4',
              'src': '/assets/fonts/source-serif-4.woff2',
              'format': 'woff2',
              'weight': '400 700',
            },
          ],
        },
      },
      'semantic.typography.headingLg': <String, dynamic>{
        'fontFamily': <String>['Source Serif 4', 'Georgia', 'serif'],
        'fontSize': '36px',
        'fontWeight': 'semibold',
        'lineHeight': 1.12,
        'letterSpacing': -0.5,
      },
    });
    final dark = MfeCssDesignTokens.fromRemoteJson(
      <String, dynamic>{},
      base: MfeCssDesignTokens.dark(),
      parseDark: true,
    ).copyWith(
      typographyHeadingLg: light.typographyHeadingLg,
      fontFaces: light.fontFaces,
    );

    final css = mfeUiStylesheet(light: light, dark: dark);
    expect(css, contains('@font-face {'));
    expect(
      css,
      contains("--mfe-typography-heading-lg-font-family: 'Source Serif 4', 'Georgia', serif;"),
    );
    expect(css, contains('font-weight: var(--mfe-typography-body-md-font-weight);'));
    expect(
      css,
      contains('letter-spacing: var(--mfe-typography-heading-lg-letter-spacing, normal);'),
    );
  });

  testComponents(
    'MfeButton and MfeListTile render <a> tags with href when set and fall back when unset or disabled',
    (tester) async {
      var buttonClicks = 0;
      var tileTaps = 0;

      tester.pumpComponent(
        Builder(
          builder: (context) => renderMfeNodeToJaspr(
            context,
            MfeColumn(
              children: <MfeNode>[
                MfeButton(
                  label: 'All devotionals',
                  variant: MfeButtonVariant.filled,
                  icon: MfeIcon.arrowBack,
                  testId: 'all-devotionals-link',
                  href: '/devotionals',
                  onPressed: () => buttonClicks++,
                ),
                const MfeButton(
                  label: 'Disabled link',
                  href: '/devotionals',
                  enabled: false,
                  testId: 'disabled-link',
                ),
                const MfeButton(
                  label: 'Loading link',
                  href: '/devotionals',
                  loading: true,
                  testId: 'loading-link',
                ),
                const MfeButton(
                  label: 'Plain button',
                  testId: 'plain-btn',
                ),
                MfeListTile(
                  title: 'Steadfast Under Pressure',
                  subtitle: 'Romans 8:28',
                  testId: 'devotional-row',
                  href: '/devotionals/steadfast-under-pressure',
                  onTap: () => tileTaps++,
                ),
                const MfeListTile(
                  title: 'Static row',
                  testId: 'static-row',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final linkButtonFinder = find.byKey(
        const ValueKey<String>('all-devotionals-link'),
      );
      expect(linkButtonFinder, findsOneComponent);
      final linkButton = linkButtonFinder.evaluate().single.component as a;
      expect(linkButton.href, '/devotionals');
      expect(linkButton.classes, 'mfe-btn mfe-btn-filled');
      expect(linkButton.attributes?['data-testid'], 'all-devotionals-link');

      await tester.click(linkButtonFinder);
      await tester.pump();
      expect(buttonClicks, 1);

      final disabledButton =
          find
              .byKey(const ValueKey<String>('disabled-link'))
              .evaluate()
              .single
              .component;
      expect(disabledButton, isA<button>());
      expect((disabledButton as button).disabled, isTrue);

      final loadingButton =
          find
              .byKey(const ValueKey<String>('loading-link'))
              .evaluate()
              .single
              .component;
      expect(loadingButton, isA<button>());
      expect((loadingButton as button).disabled, isTrue);

      final plainButton =
          find
              .byKey(const ValueKey<String>('plain-btn'))
              .evaluate()
              .single
              .component;
      expect(plainButton, isA<button>());

      final linkTileFinder = find.byKey(
        const ValueKey<String>('devotional-row'),
      );
      expect(linkTileFinder, findsOneComponent);
      final linkTile = linkTileFinder.evaluate().single.component as a;
      expect(linkTile.href, '/devotionals/steadfast-under-pressure');
      expect(linkTile.classes, 'mfe-list-tile mfe-list-tile-clickable');
      expect(linkTile.attributes?['data-testid'], 'devotional-row');

      await tester.click(linkTileFinder);
      await tester.pump();
      expect(tileTaps, 1);

      final staticTile =
          find
              .byKey(const ValueKey<String>('static-row'))
              .evaluate()
              .single
              .component;
      expect(staticTile, isA<div>());
    },
  );
}
