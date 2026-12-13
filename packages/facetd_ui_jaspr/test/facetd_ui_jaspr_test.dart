import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
import 'package:facetd/facetd.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:facetd_ui_jaspr/facetd_ui_jaspr.dart';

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
  test(
    'facetdUiStylesheet emits DTCG variables and Material 3 CSS classes',
    () {
      final css = facetdUiStylesheet();
      expect(css, contains('--facetd-surface-primary:'));
      expect(css, contains('[data-facetd-theme="dark"]'));
      expect(css, contains('.facetd-scaffold'));
      expect(css, contains('.facetd-app-bar'));
      expect(css, contains('.facetd-card'));
      expect(css, contains('.facetd-btn-filled'));
      expect(css, contains('.facetd-field-input'));
    },
  );

  testComponents(
    'FacetdJasprViewHost renders primitives, handles input/click/submit, custom slots, and theme provider',
    (tester) async {
      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      addTearDown(() async {
        await scope.dispose();
        bus.dispose();
      });

      late _DemoController created;

      tester.pumpComponent(
        FacetdJasprThemeProvider(
          tokens: FacetdCssDesignTokens.baseline(),
          darkTokens: FacetdCssDesignTokens.dark(),
          child: JasprMicroScopeProvider(
            scope: scope,
            child: div(<Component>[
              facetdUiStyleElement(),
              FacetdJasprViewHost<_DemoState>(
                controllerFactory: (ctx) {
                  created = _DemoController(ctx);
                  return created;
                },
                customSlots: <String, FacetdJasprCustomSlotBuilder>{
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

      final fieldElement = find
          .byKey(const ValueKey<String>('field:entry'))
          .evaluate()
          .single;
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

  test('facetdUiStylesheet includes @font-face, quoted font stacks, and letter-spacing', () {
    final light = FacetdCssDesignTokens.fromRemoteJson(<String, dynamic>{
      r'$extensions': <String, dynamic>{
        'facetd': <String, dynamic>{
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
    final dark =
        FacetdCssDesignTokens.fromRemoteJson(
          <String, dynamic>{},
          base: FacetdCssDesignTokens.dark(),
          parseDark: true,
        ).copyWith(
          typographyHeadingLg: light.typographyHeadingLg,
          fontFaces: light.fontFaces,
        );

    final css = facetdUiStylesheet(light: light, dark: dark);
    expect(css, contains('@font-face {'));
    expect(
      css,
      contains(
        "--facetd-typography-heading-lg-font-family: 'Source Serif 4', 'Georgia', serif;",
      ),
    );
    expect(
      css,
      contains('font-weight: var(--facetd-typography-body-md-font-weight);'),
    );
    expect(
      css,
      contains(
        'letter-spacing: var(--facetd-typography-heading-lg-letter-spacing, normal);',
      ),
    );
  });

  testComponents(
    'FacetdButton and FacetdListTile render <a> tags with href when set and fall back when unset or disabled',
    (tester) async {
      var buttonClicks = 0;
      var tileTaps = 0;

      tester.pumpComponent(
        Builder(
          builder: (context) => renderFacetdNodeToJaspr(
            context,
            FacetdColumn(
              children: <FacetdNode>[
                FacetdButton(
                  label: 'All devotionals',
                  variant: FacetdButtonVariant.filled,
                  icon: FacetdIcon.arrowBack,
                  testId: 'all-devotionals-link',
                  href: '/devotionals',
                  onPressed: () => buttonClicks++,
                ),
                const FacetdButton(
                  label: 'Disabled link',
                  href: '/devotionals',
                  enabled: false,
                  testId: 'disabled-link',
                ),
                const FacetdButton(
                  label: 'Loading link',
                  href: '/devotionals',
                  loading: true,
                  testId: 'loading-link',
                ),
                const FacetdButton(label: 'Plain button', testId: 'plain-btn'),
                FacetdListTile(
                  title: 'Steadfast Under Pressure',
                  subtitle: 'Romans 8:28',
                  testId: 'devotional-row',
                  href: '/devotionals/steadfast-under-pressure',
                  onTap: () => tileTaps++,
                ),
                const FacetdListTile(title: 'Static row', testId: 'static-row'),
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
      expect(linkButton.classes, 'facetd-btn facetd-btn-filled');
      expect(linkButton.attributes?['data-testid'], 'all-devotionals-link');

      await tester.click(linkButtonFinder);
      await tester.pump();
      expect(buttonClicks, 1);

      final disabledButton = find
          .byKey(const ValueKey<String>('disabled-link'))
          .evaluate()
          .single
          .component;
      expect(disabledButton, isA<button>());
      expect((disabledButton as button).disabled, isTrue);

      final loadingButton = find
          .byKey(const ValueKey<String>('loading-link'))
          .evaluate()
          .single
          .component;
      expect(loadingButton, isA<button>());
      expect((loadingButton as button).disabled, isTrue);

      final plainButton = find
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
      expect(linkTile.classes, 'facetd-list-tile facetd-list-tile-clickable');
      expect(linkTile.attributes?['data-testid'], 'devotional-row');

      await tester.click(linkTileFinder);
      await tester.pump();
      expect(tileTaps, 1);

      final staticTile = find
          .byKey(const ValueKey<String>('static-row'))
          .evaluate()
          .single
          .component;
      expect(staticTile, isA<div>());
    },
  );
}
