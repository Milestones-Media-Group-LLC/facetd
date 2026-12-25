import 'package:facetd_ui/facetd_ui.dart';
import 'package:test/test.dart';

String _describeViewport(FacetdViewportClass viewport) => switch (viewport) {
  WideViewport(orientation: PortraitViewport()) => 'wide-portrait',
  WideViewport(orientation: LandscapeViewport()) => 'wide-landscape',
  DesktopViewport(orientation: PortraitViewport()) => 'desktop-portrait',
  DesktopViewport(orientation: LandscapeViewport()) => 'desktop-landscape',
  TabletViewport(orientation: PortraitViewport()) => 'tablet-portrait',
  TabletViewport(orientation: LandscapeViewport()) => 'tablet-landscape',
  PhoneViewport(orientation: PortraitViewport()) => 'phone-portrait',
  PhoneViewport(orientation: LandscapeViewport()) => 'phone-landscape',
  WatchViewport(orientation: PortraitViewport()) => 'watch-portrait',
  WatchViewport(orientation: LandscapeViewport()) => 'watch-landscape',
};

void main() {
  const breakpoints = FacetdViewportBreakpoints();

  group('FacetdViewportBreakpoints.classify', () {
    test('classifies exact boundary widths', () {
      expect(
        breakpoints.classify(width: 299, height: 400),
        isA<WatchViewport>(),
      );
      expect(
        breakpoints.classify(width: 300, height: 800),
        isA<PhoneViewport>(),
      );
      expect(
        breakpoints.classify(width: 599, height: 800),
        isA<PhoneViewport>(),
      );
      expect(
        breakpoints.classify(width: 600, height: 800),
        isA<TabletViewport>(),
      );
      expect(
        breakpoints.classify(width: 1199, height: 800),
        isA<TabletViewport>(),
      );
      expect(
        breakpoints.classify(width: 1200, height: 800),
        isA<DesktopViewport>(),
      );
      expect(
        breakpoints.classify(width: 1599, height: 900),
        isA<DesktopViewport>(),
      );
      expect(
        breakpoints.classify(width: 1600, height: 900),
        isA<WideViewport>(),
      );
    });

    test('classifies orientation with square defaulting to portrait', () {
      final portrait = breakpoints.classify(width: 400, height: 800);
      final square = breakpoints.classify(width: 800, height: 800);
      final landscape = breakpoints.classify(width: 900, height: 600);

      expect(portrait.isPortrait, isTrue);
      expect(portrait.isLandscape, isFalse);
      expect(square.isPortrait, isTrue);
      expect(landscape.isLandscape, isTrue);
      expect(_describeViewport(landscape), 'tablet-landscape');
    });

    test('classifies short landscape phones as phone-landscape while keeping tablets and desktops', () {
      expect(
        _describeViewport(breakpoints.classify(width: 844, height: 390)),
        'phone-landscape',
      );
      expect(
        _describeViewport(breakpoints.classify(width: 932, height: 430)),
        'phone-landscape',
      );
      expect(
        _describeViewport(breakpoints.classify(width: 844, height: 500)),
        'phone-landscape',
      );
      expect(
        _describeViewport(breakpoints.classify(width: 844, height: 501)),
        'tablet-landscape',
      );
      expect(
        _describeViewport(breakpoints.classify(width: 1024, height: 768)),
        'tablet-landscape',
      );
      expect(
        _describeViewport(breakpoints.classify(width: 1133, height: 744)),
        'tablet-landscape',
      );
      expect(
        _describeViewport(breakpoints.classify(width: 1440, height: 450)),
        'desktop-landscape',
      );
    });

    test('supports custom breakpoint thresholds', () {
      const custom = FacetdViewportBreakpoints(
        phoneMinWidth: 320,
        tabletMinWidth: 768,
        desktopMinWidth: 1024,
        wideMinWidth: 1440,
        phoneLandscapeMaxHeight: 600,
      );
      expect(custom.classify(width: 319, height: 320), isA<WatchViewport>());
      expect(custom.classify(width: 320, height: 640), isA<PhoneViewport>());
      expect(custom.classify(width: 767, height: 640), isA<PhoneViewport>());
      expect(custom.classify(width: 768, height: 1024), isA<TabletViewport>());
      expect(
        _describeViewport(custom.classify(width: 900, height: 600)),
        'phone-landscape',
      );
      expect(
        _describeViewport(custom.classify(width: 900, height: 601)),
        'tablet-landscape',
      );
      expect(custom.classify(width: 1023, height: 768), isA<TabletViewport>());
      expect(custom.classify(width: 1024, height: 768), isA<DesktopViewport>());
      expect(custom.classify(width: 1439, height: 900), isA<DesktopViewport>());
      expect(custom.classify(width: 1440, height: 900), isA<WideViewport>());
    });

    test('validates breakpoint ordering invariants via assert', () {
      expect(
        () => FacetdViewportBreakpoints(phoneMinWidth: 0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () =>
            FacetdViewportBreakpoints(phoneMinWidth: 600, tabletMinWidth: 600),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => FacetdViewportBreakpoints(
          tabletMinWidth: 1200,
          desktopMinWidth: 1200,
        ),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => FacetdViewportBreakpoints(
          desktopMinWidth: 1600,
          wideMinWidth: 1600,
        ),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => FacetdViewportBreakpoints(phoneLandscapeMaxHeight: 0),
        throwsA(isA<AssertionError>()),
      );
    });

    test('implements value equality and hashCode', () {
      const a = FacetdViewportBreakpoints(
        phoneMinWidth: 320,
        tabletMinWidth: 768,
        desktopMinWidth: 1024,
        wideMinWidth: 1440,
      );
      const b = FacetdViewportBreakpoints(
        phoneMinWidth: 320,
        tabletMinWidth: 768,
        desktopMinWidth: 1024,
        wideMinWidth: 1440,
      );
      const c = FacetdViewportBreakpoints();
      const d = FacetdViewportBreakpoints(
        phoneMinWidth: 320,
        tabletMinWidth: 768,
        desktopMinWidth: 1024,
        wideMinWidth: 1440,
        phoneLandscapeMaxHeight: 420,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
      expect(a, isNot(equals(d)));
      expect(a.hashCode, isNot(equals(d.hashCode)));
    });
  });

  group('FacetdViewportSlot', () {
    test('reports isEmpty accurately', () {
      expect(const OrientedViewportSlot<String>().isEmpty, isTrue);
      expect(
        OrientedViewportSlot<String>(portrait: () => 'p').isEmpty,
        isFalse,
      );
      expect(UnifiedViewportSlot<String>(() => 'all').isEmpty, isFalse);
    });
  });

  group('FacetdViewportBuilder', () {
    test('resolves exact tiers and orientation specializations', () {
      final builder = const FacetdViewportBuilder<String>()
          .wide(landscape: () => 'wide-land', portrait: () => 'wide-port')
          .desktop(all: () => 'desktop')
          .tablet(portrait: () => 'tablet-port', landscape: () => 'tablet-land')
          .phone(all: () => 'phone')
          .watch(all: () => 'watch');

      expect(
        builder.resolve(
          const WideViewport(LandscapeViewport()),
          orElse: () => 'x',
        ),
        'wide-land',
      );
      expect(
        builder.resolve(
          const WideViewport(PortraitViewport()),
          orElse: () => 'x',
        ),
        'wide-port',
      );
      expect(
        builder.resolve(
          const DesktopViewport(PortraitViewport()),
          orElse: () => 'x',
        ),
        'desktop',
      );
      expect(
        builder.resolve(
          const TabletViewport(PortraitViewport()),
          orElse: () => 'x',
        ),
        'tablet-port',
      );
      expect(
        builder.resolve(
          const TabletViewport(LandscapeViewport()),
          orElse: () => 'x',
        ),
        'tablet-land',
      );
      expect(
        builder.resolve(const PhoneViewport(), orElse: () => 'x'),
        'phone',
      );
      expect(
        builder.resolve(const WatchViewport(), orElse: () => 'x'),
        'watch',
      );
    });

    test('falls back to other orientation, upward tiers, downward tiers, then orElse', () {
      final onlyPortraitTablet = const FacetdViewportBuilder<String>().tablet(
        portrait: () => 'tablet-port',
      );
      expect(
        onlyPortraitTablet.resolve(
          const TabletViewport(LandscapeViewport()),
          orElse: () => 'fallback',
        ),
        'tablet-port',
      );

      final upwardThenDownward = const FacetdViewportBuilder<String>()
          .wide(all: () => 'wide')
          .phone(all: () => 'phone');
      expect(
        upwardThenDownward.resolve(
          const TabletViewport(),
          orElse: () => 'fallback',
        ),
        'wide',
      );

      final onlyWatch = const FacetdViewportBuilder<String>().watch(
        all: () => 'watch',
      );
      expect(
        onlyWatch.resolve(const DesktopViewport(), orElse: () => 'fallback'),
        'watch',
      );

      expect(
        const FacetdViewportBuilder<String>().resolve(
          const PhoneViewport(),
          orElse: () => 'fallback',
        ),
        'fallback',
      );
    });

    test(
      'resolveOrNull returns null when empty and skips empty oriented slots',
      () {
        expect(
          const FacetdViewportBuilder<String>().resolveOrNull(
            const PhoneViewport(),
          ),
          isNull,
        );
        const withEmptySlot = FacetdViewportBuilder<String>(
          tabletSlot: OrientedViewportSlot<String>(),
        );
        expect(withEmptySlot.resolveSlot(const TabletViewport()), isNull);
        expect(withEmptySlot.resolveOrNull(const TabletViewport()), isNull);

        final withFallback = FacetdViewportBuilder<String>(
          tabletSlot: const OrientedViewportSlot<String>(),
          desktopSlot: FacetdViewportSlot<String>.all(() => 'desktop'),
        );
        expect(withFallback.resolveOrNull(const TabletViewport()), 'desktop');
      },
    );

    test('rejects conflicting all and orientation arguments via assert', () {
      expect(
        () => const FacetdViewportBuilder<String>().wide(
          all: () => 'a',
          portrait: () => 'p',
        ),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => const FacetdViewportBuilder<String>().phone(),
        throwsA(isA<AssertionError>()),
      );
    });
  });

  group('FacetdViewportNode', () {
    test(
      'resolves matching slot or fallback and is traversed by findFacetdNodes',
      () {
        final node = FacetdViewportNode(
          wideSlot: FacetdViewportSlot<FacetdNode>.oriented(
            portrait: () => const FacetdText('Wide P', testId: 'wp'),
            landscape: () => const FacetdText('Wide L', testId: 'wl'),
          ),
          phoneSlot: FacetdViewportSlot<FacetdNode>.all(
            () => const FacetdText('Phone', testId: 'p'),
          ),
          fallback: () => const FacetdText('Fallback', testId: 'fb'),
        );

        final found = findFacetdNodes<FacetdText>(node)
            .map((item) => item.testId)
            .toList();
        expect(found, <String?>['wp', 'wl', 'p', 'fb']);

        final wideLandscape = node.resolve(
          const WideViewport(LandscapeViewport()),
        );
        expect((wideLandscape as FacetdText).text, 'Wide L');

        const withFallbackOnly = FacetdViewportNode(fallback: _fallbackNode);
        expect(
          (withFallbackOnly.resolve(const WatchViewport()) as FacetdText).text,
          'Fallback',
        );
      },
    );

    test('truly empty node resolves null and yields no descendants', () {
      const empty = FacetdViewportNode();
      expect(empty.resolveSlot(const PhoneViewport()), isNull);
      expect(empty.resolve(const PhoneViewport()), isNull);
      expect(findFacetdNodes<FacetdText>(empty), isEmpty);
    });

    test('fluent tier methods return new nodes preserving fallback, breakpoints, and siblings', () {
      const custom = FacetdViewportBreakpoints(
        phoneMinWidth: 320,
        tabletMinWidth: 768,
        desktopMinWidth: 1024,
        wideMinWidth: 1440,
      );
      const base = FacetdViewportNode(
        fallback: _fallbackNode,
        breakpoints: custom,
      );

      final built = base
          .wide(landscape: () => const FacetdText('Wide L'))
          .desktop(all: () => const FacetdText('Desktop'))
          .tablet(
            portrait: () => const FacetdText('Tablet P'),
            landscape: () => const FacetdText('Tablet L'),
          )
          .phone(all: () => const FacetdText('Phone'))
          .watch(all: () => const FacetdText('Watch'));

      expect(base.resolveSlot(const WideViewport()), isNull);
      expect(built.breakpoints, equals(custom));
      expect(built.fallback, same(_fallbackNode));
      expect(
        (built.resolve(
          const WideViewport(LandscapeViewport()),
        ) as FacetdText).text,
        'Wide L',
      );
      expect(
        (built.resolve(const DesktopViewport()) as FacetdText).text,
        'Desktop',
      );
      expect(
        (built.resolve(
          const TabletViewport(PortraitViewport()),
        ) as FacetdText).text,
        'Tablet P',
      );
      expect(
        (built.resolve(
          const TabletViewport(LandscapeViewport()),
        ) as FacetdText).text,
        'Tablet L',
      );
      expect(
        (built.resolve(const PhoneViewport()) as FacetdText).text,
        'Phone',
      );
      expect(
        (built.resolve(const WatchViewport()) as FacetdText).text,
        'Watch',
      );
      expect(
        built.resolveSlot(const TabletViewport()),
        isA<OrientedViewportSlot<FacetdNode>>(),
      );
    });
  });
}

FacetdNode _fallbackNode() => const FacetdText('Fallback');
