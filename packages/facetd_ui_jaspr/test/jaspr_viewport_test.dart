import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';
import 'package:facetd_ui/facetd_ui.dart';
import 'package:facetd_ui_jaspr/facetd_ui_jaspr.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_test/jaspr_test.dart';

void _pumpNode(ComponentTester tester, FacetdNode node) {
  tester.pumpComponent(
    FacetdJasprThemeProvider(
      tokens: FacetdCssDesignTokens.baseline(),
      child: Builder(
        builder: (context) => renderFacetdNodeToJaspr(context, node),
      ),
    ),
  );
}

List<String?> _divClasses() => find
    .tag('div')
    .evaluate()
    .map((element) => (element.component as DomComponent).classes)
    .toList();

void main() {
  test('facetdUiStylesheet pairs viewport media queries with selectors', () {
    final normalized = facetdUiStylesheet().replaceAll(RegExp(r'\s+'), ' ');
    expect(
      normalized,
      contains(
        '.facetd-vp-watch, .facetd-vp-phone, .facetd-vp-tablet, '
        '.facetd-vp-desktop, .facetd-vp-wide { display: none; }',
      ),
    );
    expect(
      normalized,
      contains(
        '@media (max-width: 299.98px) { .facetd-vp-watch { display: contents; } }',
      ),
    );
    expect(
      normalized,
      contains(
        '@media (min-width: 300px) and (max-width: 599.98px) { '
        '.facetd-vp-phone { display: contents; } }',
      ),
    );
    expect(
      normalized,
      contains(
        '@media (min-width: 600px) and (max-width: 1199.98px) { '
        '.facetd-vp-tablet { display: contents; } }',
      ),
    );
    expect(
      normalized,
      contains(
        '@media (min-width: 600px) and (max-width: 1199.98px) and '
        '(max-height: 500px) and (orientation: landscape) { '
        '.facetd-vp-tablet { display: none; } '
        '.facetd-vp-phone { display: contents; } }',
      ),
    );
    expect(
      normalized,
      contains(
        '@media (min-width: 1200px) and (max-width: 1599.98px) { '
        '.facetd-vp-desktop { display: contents; } }',
      ),
    );
    expect(
      normalized,
      contains(
        '@media (min-width: 1600px) { .facetd-vp-wide { display: contents; } }',
      ),
    );
    expect(
      normalized,
      contains(
        '@media (orientation: landscape) { '
        '.facetd-vp--portrait { display: none; } }',
      ),
    );
    expect(
      normalized,
      contains(
        '@media (orientation: portrait) { '
        '.facetd-vp--landscape { display: none; } }',
      ),
    );
  });

  testComponents(
    'renderFacetdNodeToJaspr emits .facetd-vp-* classes including fallback oriented slots',
    (tester) async {
      final node = FacetdViewportNode(
        tabletSlot: FacetdViewportSlot<FacetdNode>.oriented(
          portrait: () => const FacetdText('Tablet Portrait'),
          landscape: () => const FacetdText('Tablet Landscape'),
        ),
        phoneSlot: FacetdViewportSlot<FacetdNode>.all(
          () => const FacetdText('Phone'),
        ),
      );

      _pumpNode(tester, node);

      expect(
        _divClasses(),
        equals(const <String>[
          'facetd-viewport',
          'facetd-vp-watch',
          'facetd-vp-phone',
          'facetd-vp-tablet facetd-vp--portrait',
          'facetd-vp-tablet facetd-vp--landscape',
          'facetd-vp-desktop facetd-vp--portrait',
          'facetd-vp-desktop facetd-vp--landscape',
          'facetd-vp-wide facetd-vp--portrait',
          'facetd-vp-wide facetd-vp--landscape',
        ]),
      );
      expect(find.tag('style'), findsNothing);
      expect(find.text('Tablet Portrait'), findsComponents);
      expect(find.text('Tablet Landscape'), findsComponents);
      expect(find.text('Phone'), findsComponents);
    },
  );

  testComponents('empty FacetdViewportNode renders empty with no wrapper div', (
    tester,
  ) async {
    _pumpNode(tester, const FacetdViewportNode());
    expect(find.tag('div'), findsNothing);
    expect(find.tag('style'), findsNothing);
  });

  testComponents(
    'single-orientation OrientedViewportSlot emits unmodified tier classes',
    (tester) async {
      final node = const FacetdViewportNode().tablet(
        portrait: () => const FacetdText('Portrait Only'),
      );

      _pumpNode(tester, node);

      expect(
        _divClasses(),
        equals(const <String>[
          'facetd-viewport',
          'facetd-vp-watch',
          'facetd-vp-phone',
          'facetd-vp-tablet',
          'facetd-vp-desktop',
          'facetd-vp-wide',
        ]),
      );
      expect(find.text('Portrait Only'), findsComponents);
    },
  );

  testComponents(
    'custom FacetdViewportBreakpoints emits scoped style rules and prefixed classes',
    (tester) async {
      final node = FacetdViewportNode(
        breakpoints: const FacetdViewportBreakpoints(
          phoneMinWidth: 320,
          tabletMinWidth: 768,
          desktopMinWidth: 1024,
          wideMinWidth: 1440,
        ),
        phoneSlot: FacetdViewportSlot<FacetdNode>.all(
          () => const FacetdText('Custom Phone'),
        ),
      );

      _pumpNode(tester, node);

      const prefix = 'facetd-vp-320-768-1024-1440';
      expect(
        _divClasses(),
        equals(const <String>[
          'facetd-viewport',
          '$prefix-watch',
          '$prefix-phone',
          '$prefix-tablet',
          '$prefix-desktop',
          '$prefix-wide',
        ]),
      );
      expect(find.tag('style'), findsOneComponent);
      final rawText =
          find.byType(RawText).evaluate().single.component as RawText;
      final css = rawText.text.replaceAll(RegExp(r'\s+'), ' ');
      expect(
        css,
        contains(
          '.$prefix-watch, .$prefix-phone, .$prefix-tablet, '
          '.$prefix-desktop, .$prefix-wide { display: none; }',
        ),
      );
      expect(
        css,
        contains(
          '@media (max-width: 319.98px) { .$prefix-watch { display: contents; } }',
        ),
      );
      expect(
        css,
        contains(
          '@media (min-width: 320px) and (max-width: 767.98px) { '
          '.$prefix-phone { display: contents; } }',
        ),
      );
      expect(
        css,
        contains(
          '@media (min-width: 768px) and (max-width: 1023.98px) { '
          '.$prefix-tablet { display: contents; } }',
        ),
      );
      expect(
        css,
        contains(
          '@media (min-width: 768px) and (max-width: 1023.98px) and '
          '(max-height: 500px) and (orientation: landscape) { '
          '.$prefix-tablet { display: none; } '
          '.$prefix-phone { display: contents; } }',
        ),
      );
      expect(
        css,
        contains(
          '@media (min-width: 1024px) and (max-width: 1439.98px) { '
          '.$prefix-desktop { display: contents; } }',
        ),
      );
      expect(
        css,
        contains(
          '@media (min-width: 1440px) { .$prefix-wide { display: contents; } }',
        ),
      );
    },
  );

  testComponents(
    'custom phoneLandscapeMaxHeight is appended to breakpoint slug and media query',
    (tester) async {
      final node = FacetdViewportNode(
        breakpoints: const FacetdViewportBreakpoints(
          phoneMinWidth: 320,
          tabletMinWidth: 768,
          desktopMinWidth: 1024,
          wideMinWidth: 1440,
          phoneLandscapeMaxHeight: 420,
        ),
        phoneSlot: FacetdViewportSlot<FacetdNode>.all(
          () => const FacetdText('Custom Phone'),
        ),
      );

      _pumpNode(tester, node);

      const prefix = 'facetd-vp-320-768-1024-1440-420';
      expect(
        _divClasses(),
        equals(const <String>[
          'facetd-viewport',
          '$prefix-watch',
          '$prefix-phone',
          '$prefix-tablet',
          '$prefix-desktop',
          '$prefix-wide',
        ]),
      );
      final rawText =
          find.byType(RawText).evaluate().single.component as RawText;
      final css = rawText.text.replaceAll(RegExp(r'\s+'), ' ');
      expect(
        css,
        contains(
          '@media (min-width: 768px) and (max-width: 1023.98px) and '
          '(max-height: 420px) and (orientation: landscape) { '
          '.$prefix-tablet { display: none; } '
          '.$prefix-phone { display: contents; } }',
        ),
      );
    },
  );
}
