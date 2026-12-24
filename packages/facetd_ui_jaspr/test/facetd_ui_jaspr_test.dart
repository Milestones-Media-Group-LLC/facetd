import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';
import 'package:facetd_jaspr/facetd_jaspr.dart';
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

  testComponents(
    'renders FacetdLink, FacetdChip, FacetdImage, FacetdForm, FacetdWrap, FacetdVideo, and FacetdAudio in Jaspr',
    (tester) async {
      var linkClicks = 0;
      var chipClicks = 0;

      tester.pumpComponent(
        Builder(
          builder: (context) => renderFacetdNodeToJaspr(
            context,
            FacetdColumn(
              children: <FacetdNode>[
                FacetdLink(
                  href: '/devotionals',
                  testId: 'ssr-link',
                  semanticsLabel: 'All devotionals',
                  onPressed: () => linkClicks++,
                  child: const FacetdText('Browse all'),
                ),
                FacetdChip(
                  label: 'Grace',
                  selected: true,
                  testId: 'ssr-chip-btn',
                  onPressed: () => chipClicks++,
                ),
                const FacetdChip(
                  label: 'Hope',
                  selected: true,
                  href: '/tags/hope',
                  testId: 'ssr-chip-link',
                ),
                const FacetdChip(
                  label: 'Muted',
                  enabled: false,
                  testId: 'ssr-chip-disabled',
                ),
                const FacetdImage(
                  src: 'https://example.com/photo.jpg',
                  alt: 'Stadium lights',
                  aspectRatio: 1.5,
                  fit: FacetdImageFit.contain,
                  testId: 'ssr-img',
                ),
                FacetdForm(
                  action: '/search',
                  method: FacetdFormMethod.post,
                  testId: 'ssr-form',
                  onSubmit: () {},
                  children: const <FacetdNode>[
                    FacetdTextField(fieldKey: 'q', label: 'Search'),
                  ],
                ),
                const FacetdWrap(
                  gap: FacetdSpacingRole.sm,
                  runGap: FacetdSpacingRole.md,
                  alignment: FacetdMainAxisAlignment.spaceBetween,
                  children: <FacetdNode>[FacetdBadge(label: 'One')],
                ),
                const FacetdVideo(
                  src: 'https://example.com/clip.mp4',
                  posterSrc: 'https://example.com/poster.jpg',
                  title: 'Game film',
                  aspectRatio: 1.75,
                  controls: true,
                  muted: true,
                  testId: 'ssr-video',
                  fallback: FacetdText('No video'),
                ),
                const FacetdAudio(
                  src: 'https://example.com/talk.mp3',
                  title: 'Team huddle',
                  controls: true,
                  loop: true,
                  testId: 'ssr-audio',
                  fallback: FacetdText('No audio'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final linkFinder = find.byKey(const ValueKey<String>('ssr-link'));
      final linkComp = linkFinder.evaluate().single.component as a;
      expect(linkComp.href, '/devotionals');
      expect(linkComp.classes, 'facetd-link');
      expect(linkComp.attributes?['aria-label'], 'All devotionals');
      expect(linkComp.attributes?['data-testid'], 'ssr-link');
      await tester.click(linkFinder);
      await tester.pump();
      expect(linkClicks, 1);

      final chipBtnFinder = find.byKey(const ValueKey<String>('ssr-chip-btn'));
      final chipBtn = chipBtnFinder.evaluate().single.component as button;
      expect(chipBtn.classes, 'facetd-chip facetd-chip--selected');
      expect(chipBtn.attributes?['aria-pressed'], 'true');
      await tester.click(chipBtnFinder);
      await tester.pump();
      expect(chipClicks, 1);

      final chipLink = find
          .byKey(const ValueKey<String>('ssr-chip-link'))
          .evaluate()
          .single
          .component as a;
      expect(chipLink.href, '/tags/hope');
      expect(chipLink.attributes?['aria-current'], 'true');

      final chipDisabled = find
          .byKey(const ValueKey<String>('ssr-chip-disabled'))
          .evaluate()
          .single
          .component as button;
      expect(chipDisabled.disabled, isTrue);

      final imageComp = find
          .byKey(const ValueKey<String>('ssr-img'))
          .evaluate()
          .single
          .component as img;
      expect(imageComp.src, 'https://example.com/photo.jpg');
      expect(imageComp.alt, 'Stadium lights');
      expect(imageComp.classes, 'facetd-image');
      expect(imageComp.styles?.properties['object-fit'], 'contain');
      expect(imageComp.styles?.properties['aspect-ratio'], '1.5');
      expect(imageComp.attributes?['data-testid'], 'ssr-img');

      final formComp = find
          .byKey(const ValueKey<String>('ssr-form'))
          .evaluate()
          .single
          .component as form;
      expect(formComp.action, '/search');
      expect(formComp.method, FormMethod.post);
      expect(formComp.classes, 'facetd-form');
      expect(formComp.attributes?['data-testid'], 'ssr-form');
      expect(formComp.events?['submit'], isNotNull);

      final wrapEl = find.byType(div).evaluate().firstWhere(
        (el) => (el.component as div).classes == 'facetd-wrap',
      );
      final wrapComp = wrapEl.component as div;
      expect(
        wrapComp.styles?.properties['column-gap'],
        FacetdSpacingRole.sm.cssVar,
      );
      expect(
        wrapComp.styles?.properties['row-gap'],
        FacetdSpacingRole.md.cssVar,
      );
      expect(wrapComp.styles?.properties['justify-content'], 'space-between');

      final videoComp = find
          .byKey(const ValueKey<String>('ssr-video'))
          .evaluate()
          .single
          .component as video;
      expect(videoComp.src, 'https://example.com/clip.mp4');
      expect(videoComp.poster, 'https://example.com/poster.jpg');
      expect(videoComp.controls, isTrue);
      expect(videoComp.muted, isTrue);
      expect(videoComp.classes, 'facetd-video');
      expect(videoComp.attributes?['playsinline'], '');
      expect(videoComp.attributes?['aria-label'], 'Game film');
      expect(videoComp.attributes?['data-testid'], 'ssr-video');
      expect(find.text('No video'), findsOneComponent);

      final audioComp = find
          .byKey(const ValueKey<String>('ssr-audio'))
          .evaluate()
          .single
          .component as audio;
      expect(audioComp.src, 'https://example.com/talk.mp3');
      expect(audioComp.controls, isTrue);
      expect(audioComp.loop, isTrue);
      expect(audioComp.classes, 'facetd-audio');
      expect(audioComp.attributes?['aria-label'], 'Team huddle');
      expect(audioComp.attributes?['data-testid'], 'ssr-audio');
      expect(find.text('No audio'), findsOneComponent);

      final css = facetdUiStylesheet();
      expect(css, contains('.facetd-link'));
      expect(css, contains('.facetd-chip--selected'));
      expect(css, contains('.facetd-image'));
      expect(css, contains('.facetd-form'));
      expect(css, contains('.facetd-wrap'));
      expect(css, contains('.facetd-video'));
      expect(css, contains('.facetd-audio'));
    },
  );

  testComponents(
    'FacetdForm sets input name, defaults to GET, avoids nested forms, and supports chip link clicks and autoplay',
    (tester) async {
      var chipLinkClicks = 0;

      tester.pumpComponent(
        Builder(
          builder: (context) => renderFacetdNodeToJaspr(
            context,
            FacetdColumn(
              children: <FacetdNode>[
                FacetdForm(
                  action: '/search',
                  testId: 'search-form',
                  children: <FacetdNode>[
                    FacetdTextField(
                      fieldKey: 'q',
                      label: 'Search',
                      onSubmitted: (_) {},
                    ),
                  ],
                ),
                FacetdChip(
                  label: 'Faith',
                  href: '/tags/faith',
                  testId: 'chip-link-click',
                  onPressed: () => chipLinkClicks++,
                ),
                const FacetdVideo(
                  src: 'https://example.com/auto.mp4',
                  autoplay: true,
                  testId: 'video-auto',
                ),
                const FacetdAudio(
                  src: 'https://example.com/auto.mp3',
                  autoplay: true,
                  testId: 'audio-auto',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final forms = find.byType(form).evaluate().toList();
      expect(forms.length, 1);
      final searchForm = forms.single.component as form;
      expect(searchForm.method, FormMethod.get);
      expect(searchForm.action, '/search');

      final searchInput = find
          .byKey(const ValueKey<String>('field:q'))
          .evaluate()
          .single
          .component as input<String>;
      expect(searchInput.name, 'q');

      final chipLinkFinder = find.byKey(
        const ValueKey<String>('chip-link-click'),
      );
      await tester.click(chipLinkFinder);
      await tester.pump();
      expect(chipLinkClicks, 1);

      final autoVideo = find
          .byKey(const ValueKey<String>('video-auto'))
          .evaluate()
          .single
          .component as video;
      expect(autoVideo.autoplay, isTrue);

      final autoAudio = find
          .byKey(const ValueKey<String>('audio-auto'))
          .evaluate()
          .single
          .component as audio;
      expect(autoAudio.autoplay, isTrue);
    },
  );

  testComponents(
    'WCAG 2.2 semantics: headings, skip link, aria-describedby, aria-busy, and stylesheet resets',
    (tester) async {
      tester.pumpComponent(
        Builder(
          builder: (context) => renderFacetdNodeToJaspr(
            context,
            const FacetdScaffold(
              title: 'Storefront',
              body: FacetdColumn(
                children: <FacetdNode>[
                  FacetdText(
                    'Section Title',
                    typography: FacetdTypographyRole.headingLg,
                    testId: 'heading-lg',
                  ),
                  FacetdText(
                    'Subsection Title',
                    typography: FacetdTypographyRole.headingMd,
                    testId: 'heading-md',
                  ),
                  FacetdText(
                    'Body copy',
                    typography: FacetdTypographyRole.bodyMd,
                    testId: 'body-md',
                  ),
                  FacetdText(
                    'Caption copy',
                    typography: FacetdTypographyRole.caption,
                    testId: 'caption',
                  ),
                  FacetdTextField(
                    fieldKey: 'email',
                    label: 'Email',
                    errorText: 'Invalid email address',
                  ),
                  FacetdTextField(fieldKey: 'notes', label: 'Notes'),
                  FacetdButton(
                    label: 'Submitting',
                    loading: true,
                    testId: 'busy-btn',
                  ),
                  FacetdButton(label: 'Idle', testId: 'idle-btn'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Skip link and main landmark target.
      final skipLink = find
          .byElementPredicate(
            (el) =>
                el.component is a &&
                (el.component as a).classes == 'facetd-skip-link',
          )
          .evaluate()
          .single
          .component as a;
      expect(skipLink.href, '#main-content');

      final mainLandmark = find.byType(main_).evaluate().single.component as main_;
      expect(mainLandmark.id, 'main-content');
      expect(mainLandmark.attributes?['tabindex'], '-1');

      // Semantic headings: h1 for scaffold title, h2 for headingLg, h3 for headingMd, span for body/caption.
      expect(
        find.ancestor(of: find.text('Storefront'), matching: find.tag('h1')),
        findsOneComponent,
      );
      expect(
        find.byKey(const ValueKey<String>('heading-lg')).evaluate().single.component,
        isA<h2>(),
      );
      expect(
        find.byKey(const ValueKey<String>('heading-md')).evaluate().single.component,
        isA<h3>(),
      );
      expect(
        find.byKey(const ValueKey<String>('body-md')).evaluate().single.component,
        isA<span>(),
      );
      expect(
        find.byKey(const ValueKey<String>('caption')).evaluate().single.component,
        isA<span>(),
      );

      // FacetdTextField links error message via id and aria-describedby.
      final emailInput = find
          .byKey(const ValueKey<String>('field:email'))
          .evaluate()
          .single
          .component as input<String>;
      expect(emailInput.attributes?['aria-invalid'], 'true');
      expect(emailInput.attributes?['aria-describedby'], 'email-error');

      final errorSpan = find
          .ancestor(
            of: find.text('Invalid email address'),
            matching: find.byType(span),
          )
          .evaluate()
          .single
          .component as span;
      expect(errorSpan.id, 'email-error');
      expect(errorSpan.attributes?['role'], 'alert');

      final notesInput = find
          .byKey(const ValueKey<String>('field:notes'))
          .evaluate()
          .single
          .component as input<String>;
      expect(notesInput.attributes?['aria-invalid'], isNull);
      expect(notesInput.attributes?['aria-describedby'], isNull);

      // Loading FacetdButton exposes aria-busy="true".
      final busyBtn = find
          .byKey(const ValueKey<String>('busy-btn'))
          .evaluate()
          .single
          .component as button;
      expect(busyBtn.disabled, isTrue);
      expect(busyBtn.attributes?['aria-busy'], 'true');

      final idleBtn = find
          .byKey(const ValueKey<String>('idle-btn'))
          .evaluate()
          .single
          .component as button;
      expect(idleBtn.attributes?['aria-busy'], isNull);

      // Stylesheet includes skip-link rules and heading margin resets.
      final css = facetdUiStylesheet();
      expect(css, contains('.facetd-skip-link'));
      expect(css, contains('.facetd-skip-link:focus'));
      expect(css, contains('.facetd-type-heading-lg {\n  margin: 0;'));
      expect(css, contains('.facetd-type-heading-md {\n  margin: 0;'));
    },
  );

  testComponents(
    'clickable FacetdListTile without href renders native button[type=button] with no div descendants',
    (tester) async {
      var taps = 0;

      tester.pumpComponent(
        Builder(
          builder: (context) => renderFacetdNodeToJaspr(
            context,
            FacetdListTile(
              title: 'Account settings',
              subtitle: 'Manage profile and notifications',
              leadingIcon: FacetdIcon.info,
              trailing: const FacetdBadge(label: 'New'),
              testId: 'clickable-tile',
              onTap: () => taps++,
            ),
          ),
        ),
      );
      await tester.pump();

      final tileFinder = find.byKey(const ValueKey<String>('clickable-tile'));
      expect(tileFinder, findsOneComponent);
      final tileComponent = tileFinder.evaluate().single.component;
      expect(tileComponent, isA<button>());
      final tileButton = tileComponent as button;
      expect(tileButton.type, ButtonType.button);
      expect(
        tileButton.classes,
        'facetd-list-tile facetd-list-tile-clickable',
      );
      expect(tileButton.attributes?['data-testid'], 'clickable-tile');
      expect(tileButton.attributes?['role'], isNull);
      expect(tileButton.attributes?['tabindex'], isNull);

      // No <div> descendants inside the native <button>.
      expect(
        find.descendant(of: tileFinder, matching: find.tag('div')),
        findsNothing,
      );
      expect(
        find.descendant(of: tileFinder, matching: find.tag('span')),
        findsComponents,
      );

      await tester.click(tileFinder);
      await tester.pump();
      expect(taps, 1);
    },
  );
}
