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

  testWidgets(
    'renders FacetdLink, FacetdChip, FacetdImage, FacetdForm, and FacetdWrap',
    (tester) async {
      var linkPressed = 0;
      var chipPressed = 0;

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          FacetdColumn(
            children: <FacetdNode>[
              FacetdLink(
                href: '/devotionals',
                testId: 'test-link',
                semanticsLabel: 'Open devotionals',
                onPressed: () => linkPressed++,
                child: const FacetdText('Read more'),
              ),
              FacetdWrap(
                gap: FacetdSpacingRole.sm,
                runGap: FacetdSpacingRole.md,
                alignment: FacetdMainAxisAlignment.center,
                children: <FacetdNode>[
                  FacetdChip(
                    label: 'Faith',
                    selected: true,
                    testId: 'test-chip',
                    onPressed: () => chipPressed++,
                  ),
                  const FacetdChip(label: 'Disabled', enabled: false),
                ],
              ),
              const FacetdImage(
                src: 'assets/missing.png',
                alt: 'Cover image',
                aspectRatio: 16 / 9,
                fit: FacetdImageFit.contain,
                testId: 'test-image',
              ),
              const FacetdForm(
                action: '/search',
                testId: 'test-form',
                children: <FacetdNode>[
                  FacetdTextField(fieldKey: 'query', label: 'Query'),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('test-link')));
      await tester.pump();
      expect(linkPressed, 1);

      final chip = tester.widget<FilterChip>(
        find.byKey(const Key('test-chip')),
      );
      expect(chip.selected, isTrue);
      await tester.tap(find.byKey(const Key('test-chip')));
      await tester.pump();
      expect(chipPressed, 1);

      final wrap = tester.widget<Wrap>(find.byType(Wrap));
      final tokens = FacetdDesignTokens.baseline();
      expect(wrap.spacing, resolveFlutterSpacing(tokens, FacetdSpacingRole.sm));
      expect(
        wrap.runSpacing,
        resolveFlutterSpacing(tokens, FacetdSpacingRole.md),
      );
      expect(wrap.alignment, WrapAlignment.center);

      final image = tester.widget<Image>(find.byKey(const Key('test-image')));
      expect(image.fit, BoxFit.contain);
      expect(image.semanticLabel, 'Cover image');
      expect(find.byType(AspectRatio), findsOneWidget);
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
      expect(find.text('Cover image'), findsOneWidget);

      expect(find.byKey(const Key('test-form')), findsOneWidget);
      expect(find.byType(Form), findsOneWidget);
    },
  );

  testWidgets(
    'FacetdVideo handles unregistered placeholder, node.fallback, registered delegate, and child-scope override',
    (tester) async {
      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdVideo(
            src: 'https://example.com/a.mp4',
            title: 'Highlight Reel',
            aspectRatio: 16 / 9,
            testId: 'video-placeholder',
          ),
        ),
      );
      expect(find.byIcon(Icons.play_circle_outline), findsOneWidget);
      expect(find.text('Highlight Reel'), findsOneWidget);
      expect(find.byType(AspectRatio), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdVideo(
            src: 'https://example.com/a.mp4',
            fallback: FacetdText('Custom video fallback'),
          ),
        ),
      );
      expect(find.text('Custom video fallback'), findsOneWidget);

      final bus = MicroContractBus();
      final parentScope = DefaultMicroScope(bus: bus);
      final childScope = parentScope.createChildScope();
      addTearDown(() async {
        await childScope.dispose();
        await parentScope.dispose();
        bus.dispose();
      });

      parentScope.registerSingleton<FacetdFlutterVideoDelegate>(
        const _StubVideoDelegate('Parent video'),
      );
      childScope.registerSingleton<FacetdFlutterVideoDelegate>(
        const _StubVideoDelegate('Child video'),
      );

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdVideo(src: 'https://example.com/a.mp4'),
          scope: parentScope,
        ),
      );
      expect(find.text('Parent video'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdVideo(src: 'https://example.com/a.mp4'),
          scope: childScope,
        ),
      );
      expect(find.text('Child video'), findsOneWidget);
    },
  );

  testWidgets(
    'FacetdAudio handles unregistered placeholder, node.fallback, registered delegate, and child-scope override',
    (tester) async {
      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdAudio(
            src: 'https://example.com/a.mp3',
            title: 'Episode 1',
            testId: 'audio-placeholder',
          ),
        ),
      );
      expect(find.byIcon(Icons.audiotrack_outlined), findsOneWidget);
      expect(find.text('Episode 1'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdAudio(
            src: 'https://example.com/a.mp3',
            fallback: FacetdText('Custom audio fallback'),
          ),
        ),
      );
      expect(find.text('Custom audio fallback'), findsOneWidget);

      final bus = MicroContractBus();
      final parentScope = DefaultMicroScope(bus: bus);
      final childScope = parentScope.createChildScope();
      addTearDown(() async {
        await childScope.dispose();
        await parentScope.dispose();
        bus.dispose();
      });

      parentScope.registerSingleton<FacetdFlutterAudioDelegate>(
        const _StubAudioDelegate('Parent audio'),
      );
      childScope.registerSingleton<FacetdFlutterAudioDelegate>(
        const _StubAudioDelegate('Child audio'),
      );

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdAudio(src: 'https://example.com/a.mp3'),
          scope: parentScope,
        ),
      );
      expect(find.text('Parent audio'), findsOneWidget);

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdAudio(src: 'https://example.com/a.mp3'),
          scope: childScope,
        ),
      );
      expect(find.text('Child audio'), findsOneWidget);
    },
  );

  testWidgets(
    'covers network FacetdImage, asset poster FacetdVideo scrim/semantics, FacetdLink semantics, disabled selected FacetdChip, and delegate src',
    (tester) async {
      final tokens = FacetdDesignTokens.baseline();
      final onPrimary = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.onPrimary,
      );
      final textSecondary = resolveFlutterSurface(
        tokens,
        FacetdSurfaceRole.textSecondary,
      );
      final surface = resolveFlutterSurface(tokens, FacetdSurfaceRole.surface);

      String? receivedVideoSrc;
      String? receivedAudioSrc;

      final bus = MicroContractBus();
      final scope = DefaultMicroScope(bus: bus);
      addTearDown(() async {
        await scope.dispose();
        bus.dispose();
      });

      scope.registerSingleton<FacetdFlutterVideoDelegate>(
        _CapturingVideoDelegate((node) => receivedVideoSrc = node.src),
      );
      scope.registerSingleton<FacetdFlutterAudioDelegate>(
        _CapturingAudioDelegate((node) => receivedAudioSrc = node.src),
      );

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdColumn(
            children: <FacetdNode>[
              FacetdLink(
                href: '/devotionals',
                testId: 'sem-link',
                semanticsLabel: 'Open devotionals',
                child: FacetdText('Read more'),
              ),
              FacetdChip(
                label: 'Disabled selected',
                selected: true,
                enabled: false,
                testId: 'disabled-selected-chip',
              ),
              FacetdImage(
                src: 'https://example.com/banner.jpg',
                alt: 'Banner',
                testId: 'net-image',
              ),
              FacetdVideo(
                src: 'https://example.com/clip.mp4',
                posterSrc: 'assets/poster.jpg',
                title: 'Poster clip',
                testId: 'poster-video',
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      final linkSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const Key('sem-link')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(linkSemantics.properties.link, isTrue);
      expect(linkSemantics.properties.label, 'Open devotionals');

      final disabledChip = tester.widget<FilterChip>(
        find.byKey(const Key('disabled-selected-chip')),
      );
      expect(disabledChip.onSelected, isNull);
      final chipLabel = disabledChip.label as Text;
      expect(chipLabel.style?.color, textSecondary);
      expect(chipLabel.style?.color, isNot(onPrimary));

      final netImage = tester.widget<Image>(find.byKey(const Key('net-image')));
      expect(netImage.image, isA<NetworkImage>());

      final posterVideoFinder = find.byKey(const Key('poster-video'));
      final posterImage = tester.widget<Image>(
        find.descendant(of: posterVideoFinder, matching: find.byType(Image)),
      );
      expect(posterImage.image, isA<AssetImage>());
      expect(posterImage.excludeFromSemantics, isTrue);

      final scrimContainers = tester
          .widgetList<Container>(
            find.descendant(
              of: posterVideoFinder,
              matching: find.byType(Container),
            ),
          )
          .where((c) => c.decoration is BoxDecoration);
      expect(scrimContainers, isNotEmpty);
      final scrimDecoration =
          scrimContainers.first.decoration! as BoxDecoration;
      expect(scrimDecoration.color, surface.withValues(alpha: 0.85));

      await tester.pumpWidget(
        _wrapWithBaselineTokens(
          const FacetdColumn(
            children: <FacetdNode>[
              FacetdVideo(src: 'https://example.com/v1.mp4'),
              FacetdAudio(src: 'https://example.com/a1.mp3'),
            ],
          ),
          scope: scope,
        ),
      );
      expect(receivedVideoSrc, 'https://example.com/v1.mp4');
      expect(receivedAudioSrc, 'https://example.com/a1.mp3');
    },
  );

  testWidgets(
    'FacetdVideo and FacetdAudio placeholders expose single non-doubled semantics labels',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrapWithBaselineTokens(
            const FacetdColumn(
              children: <FacetdNode>[
                FacetdVideo(
                  src: 'https://example.com/asset.mp4',
                  posterSrc: 'assets/poster.jpg',
                  title: 'Asset Video',
                  testId: 'sem-video-asset',
                ),
                FacetdVideo(
                  src: 'https://example.com/net.mp4',
                  posterSrc: 'https://example.com/p.jpg',
                  title: 'Net Video',
                  testId: 'sem-video-net',
                ),
                FacetdVideo(
                  src: 'https://example.com/plain.mp4',
                  title: 'Plain Video',
                  testId: 'sem-video-plain',
                ),
                FacetdAudio(
                  src: 'https://example.com/pod.mp3',
                  title: 'Daily Podcast',
                  testId: 'sem-audio-plain',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          tester.getSemantics(find.byKey(const Key('sem-video-asset'))).label,
          'Asset Video',
        );
        expect(
          tester.getSemantics(find.byKey(const Key('sem-video-net'))).label,
          'Net Video',
        );
        expect(
          tester.getSemantics(find.byKey(const Key('sem-video-plain'))).label,
          'Plain Video',
        );
        expect(
          tester.getSemantics(find.byKey(const Key('sem-audio-plain'))).label,
          'Daily Podcast',
        );
      } finally {
        handle.dispose();
      }
    },
  );

  testWidgets(
    'FacetdText wraps headingLg and headingMd in Semantics(header: true) and leaves body/caption non-header',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrapWithBaselineTokens(
            const FacetdColumn(
              children: <FacetdNode>[
                FacetdText(
                  'Large Heading',
                  typography: FacetdTypographyRole.headingLg,
                  testId: 'h-lg',
                ),
                FacetdText(
                  'Medium Heading',
                  typography: FacetdTypographyRole.headingMd,
                  testId: 'h-md',
                ),
                FacetdText(
                  'Body Text',
                  typography: FacetdTypographyRole.bodyMd,
                  testId: 'body',
                ),
                FacetdText(
                  'Caption Text',
                  typography: FacetdTypographyRole.caption,
                  testId: 'caption',
                ),
              ],
            ),
          ),
        );

        expect(
          tester.getSemantics(find.byKey(const Key('h-lg'))),
          matchesSemantics(label: 'Large Heading', isHeader: true),
        );
        expect(
          tester.getSemantics(find.byKey(const Key('h-md'))),
          matchesSemantics(label: 'Medium Heading', isHeader: true),
        );
        expect(
          tester.getSemantics(find.byKey(const Key('body'))),
          matchesSemantics(label: 'Body Text', isHeader: false),
        );
        expect(
          tester.getSemantics(find.byKey(const Key('caption'))),
          matchesSemantics(label: 'Caption Text', isHeader: false),
        );
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'FacetdSegmentedControl, FacetdSelect, and FacetdSwitch support sealed unions, controlled updates, disabled states, and empty options',
    (tester) async {
      _DisplayMode? pickedMode;
      _DisplayMode? pickedSelect;
      bool? pickedSwitch;

      Widget buildControls({
        _DisplayMode? mode = const _CompactMode(),
        _DisplayMode? selected = const _DetailedMode(),
        bool switchValue = false,
        bool enabled = true,
      }) {
        return _wrapWithBaselineTokens(
          FacetdColumn(
            children: <FacetdNode>[
              FacetdSegmentedControl<_DisplayMode>(
                options: const <FacetdOption<_DisplayMode>>[
                  FacetdOption(
                    value: _CompactMode(),
                    label: 'Compact',
                    icon: FacetdIcon.info,
                  ),
                  FacetdOption(value: _DetailedMode(), label: 'Detailed'),
                  FacetdOption(
                    value: _ArchivedMode(),
                    label: 'Archived',
                    enabled: false,
                  ),
                ],
                selected: mode,
                enabled: enabled,
                semanticsLabel: 'Display mode',
                testId: 'seg-ctrl',
                onChanged: (v) => pickedMode = v,
              ),
              const FacetdSegmentedControl<_DisplayMode>(
                options: <FacetdOption<_DisplayMode>>[],
                testId: 'seg-empty',
              ),
              FacetdSelect<_DisplayMode>(
                options: const <FacetdOption<_DisplayMode>>[
                  FacetdOption(
                    value: _CompactMode(),
                    label: 'Compact',
                    icon: FacetdIcon.info,
                  ),
                  FacetdOption(value: _DetailedMode(), label: 'Detailed'),
                  FacetdOption(
                    value: _ArchivedMode(),
                    label: 'Archived',
                    enabled: false,
                  ),
                ],
                selected: selected,
                label: 'Density',
                placeholder: 'Pick density',
                fieldKey: 'density',
                enabled: enabled,
                testId: 'sel-ctrl',
                onChanged: (v) => pickedSelect = v,
              ),
              FacetdSwitch(
                label: 'Notifications',
                value: switchValue,
                enabled: enabled,
                fieldKey: 'notify',
                testId: 'sw-ctrl',
                onChanged: (v) => pickedSwitch = v,
              ),
            ],
          ),
        );
      }

      await tester.pumpWidget(buildControls());

      // Empty options guard renders SizedBox.shrink without throwing.
      expect(find.byKey(const Key('seg-empty')), findsNothing);

      // Segmented control renders with semantics label, showSelectedIcon: false, and responds with sealed union.
      final segWidget = tester.widget<SegmentedButton<int>>(
        find.byKey(const Key('seg-ctrl')),
      );
      expect(segWidget.showSelectedIcon, isFalse);
      expect(segWidget.selected, <int>{0});
      final segSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const Key('seg-ctrl')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(segSemantics.properties.label, 'Display mode');

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('seg-ctrl')),
          matching: find.text('Detailed'),
        ),
      );
      await tester.pump();
      expect(pickedMode, isA<_DetailedMode>());

      // Disabled segment does not trigger onChanged.
      pickedMode = null;
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('seg-ctrl')),
          matching: find.text('Archived'),
        ),
      );
      await tester.pump();
      expect(pickedMode, isNull);

      // Strictly controlled DropdownButton<int> updates when rebuilt with new selected value.
      final selectFinder = find.byKey(const Key('sel-ctrl'));
      var dropdown = tester.widget<DropdownButton<int>>(selectFinder);
      expect(dropdown.value, 1);
      await tester.tap(selectFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compact').last);
      await tester.pumpAndSettle();
      expect(pickedSelect, isA<_CompactMode>());
      // Still reflects parent-controlled value until rebuilt.
      expect(tester.widget<DropdownButton<int>>(selectFinder).value, 1);

      // Switch toggles via callback.
      await tester.tap(find.byKey(const Key('sw-ctrl')));
      await tester.pump();
      expect(pickedSwitch, isTrue);

      // Rebuild with updated controlled state.
      await tester.pumpWidget(
        buildControls(
          mode: const _DetailedMode(),
          selected: null,
          switchValue: true,
        ),
      );
      expect(
        tester
            .widget<SegmentedButton<int>>(find.byKey(const Key('seg-ctrl')))
            .selected,
        <int>{1},
      );
      dropdown = tester.widget<DropdownButton<int>>(selectFinder);
      expect(dropdown.value, isNull);
      expect(find.text('Pick density'), findsOneWidget);
      expect(
        tester.widget<Switch>(find.byKey(const Key('sw-ctrl'))).value,
        isTrue,
      );

      // Disabled state disables all three controls.
      await tester.pumpWidget(buildControls(enabled: false));
      expect(
        tester
            .widget<SegmentedButton<int>>(find.byKey(const Key('seg-ctrl')))
            .onSelectionChanged,
        isNull,
      );
      expect(
        tester.widget<DropdownButton<int>>(selectFinder).onChanged,
        isNull,
      );
      expect(
        tester.widget<Switch>(find.byKey(const Key('sw-ctrl'))).onChanged,
        isNull,
      );
    },
  );
}

sealed class _DisplayMode {
  const _DisplayMode();
}

final class _CompactMode extends _DisplayMode {
  const _CompactMode();
}

final class _DetailedMode extends _DisplayMode {
  const _DetailedMode();
}

final class _ArchivedMode extends _DisplayMode {
  const _ArchivedMode();
}

Widget _wrapWithBaselineTokens(FacetdNode node, {MicroScope? scope}) {
  Widget body = Builder(
    builder: (context) =>
        Scaffold(body: renderFacetdNodeToFlutter(context, node)),
  );
  if (scope != null) {
    body = MicroScopeProvider(scope: scope, child: body);
  }
  return MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      extensions: <ThemeExtension<dynamic>>[FacetdDesignTokens.baseline()],
    ),
    home: body,
  );
}

final class _StubVideoDelegate implements FacetdFlutterVideoDelegate {
  final String label;
  const _StubVideoDelegate(this.label);

  @override
  Widget buildVideo(BuildContext context, FacetdVideo node) => Text(label);
}

final class _StubAudioDelegate implements FacetdFlutterAudioDelegate {
  final String label;
  const _StubAudioDelegate(this.label);

  @override
  Widget buildAudio(BuildContext context, FacetdAudio node) => Text(label);
}

final class _CapturingVideoDelegate implements FacetdFlutterVideoDelegate {
  final void Function(FacetdVideo node) onBuild;
  const _CapturingVideoDelegate(this.onBuild);

  @override
  Widget buildVideo(BuildContext context, FacetdVideo node) {
    onBuild(node);
    return Text(node.src);
  }
}

final class _CapturingAudioDelegate implements FacetdFlutterAudioDelegate {
  final void Function(FacetdAudio node) onBuild;
  const _CapturingAudioDelegate(this.onBuild);

  @override
  Widget buildAudio(BuildContext context, FacetdAudio node) {
    onBuild(node);
    return Text(node.src);
  }
}
