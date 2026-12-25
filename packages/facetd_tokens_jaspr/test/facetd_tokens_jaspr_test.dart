import 'dart:convert';
import 'dart:io';

import 'package:jaspr/server.dart' show Jaspr, renderComponent;
import 'package:jaspr_test/jaspr_test.dart';
import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';

void main() {
  group('FacetdCssDesignTokens', () {
    test(
      'baseline and dark expose light/dark values and error/border roles',
      () {
        final light = FacetdCssDesignTokens.baseline();
        final dark = FacetdCssDesignTokens.dark();

        expect(light.surfaceBackground.color, '#ffffff');
        expect(light.surfacePrimary.color, '#1565c0');
        expect(light.surfaceOnPrimary.color, '#ffffff');
        expect(light.surfaceError.color, '#c62828');
        expect(light.surfaceOnError.color, '#ffffff');
        expect(light.surfaceBorder.color, '#757575');

        expect(dark.surfaceBackground.color, '#121212');
        expect(dark.surfacePrimary.color, '#90caf9');
        expect(dark.surfaceError.color, '#ef9a9a');
        expect(dark.surfaceOnError.color, '#212121');
        expect(dark.surfaceBorder.color, '#757575');

        expect(light.spacingLg.value, 24);
        expect(light.radiusMedium.value, 8);
        expect(light.motionNormal.duration, const Duration(milliseconds: 250));
        expect(light.typographyHeadingLg.style.fontSizePx, 28);
        expect(light.typographyHeadingLg.style.fontWeight, 700);
      },
    );

    test('toCssStylesheet emits :root, dark attribute, and media query', () {
      final css = FacetdCssDesignTokens.baseline().toCssStylesheet();

      expect(css, contains(':root {'));
      expect(css, contains('--facetd-surface-primary: #1565c0;'));
      expect(css, contains('--facetd-surface-on-primary: #ffffff;'));
      expect(css, contains('--facetd-surface-error: #c62828;'));
      expect(css, contains('--facetd-surface-border: #757575;'));
      expect(css, contains('--facetd-spacing-lg: 24px;'));
      expect(css, contains('--facetd-typography-heading-lg-font-size: 28px;'));
      expect(css, contains('--facetd-elevation-none: none;'));
      expect(css, contains('--facetd-elevation-low: 0 1.0px 3.0px'));
      expect(css, contains('[data-facetd-theme="dark"] {'));
      expect(css, contains('--facetd-surface-background: #121212;'));
      expect(css, contains('@media (prefers-color-scheme: dark) {'));
      expect(css, contains(':root:not([data-facetd-theme="light"]) {'));
    });

    test('fromRemoteJson supports parseDark and contrastingOn resolution', () {
      final darkRemote = FacetdCssDesignTokens.fromRemoteJson(<String, dynamic>{
        'semantic.dark.surface.primary': '#FFEB3B',
      }, parseDark: true);

      expect(darkRemote.surfaceBackground.color, '#121212');
      expect(darkRemote.surfacePrimary.color, '#ffeb3b');
      expect(darkRemote.surfaceOnPrimary.color, '#121212');

      final emptyDark = FacetdCssDesignTokens.fromRemoteJson(
        const <String, dynamic>{},
        parseDark: true,
      );
      expect(emptyDark.surfaceOnPrimary.color, '#212121');
    });

    test('default.tokens.json matches packages/facetd_tokens_flutter when in workspace', () {
      final local = File('lib/tokens/default.tokens.json');
      final sibling = File(
        '../facetd_tokens_flutter/lib/tokens/default.tokens.json',
      );
      if (local.existsSync() && sibling.existsSync()) {
        expect(local.readAsStringSync(), sibling.readAsStringSync());
      }
    });

    test(
      'fromRemoteJson supports fontFamily stacks, fontFaces, and quoted CSS',
      () {
        final tokens = FacetdCssDesignTokens.fromRemoteJson(<String, dynamic>{
          r'$extensions': <String, dynamic>{
            'facetd': <String, dynamic>{
              'fontFaces': <Map<String, dynamic>>[
                <String, dynamic>{
                  'family': 'Source Serif 4',
                  'src': '/assets/fonts/source-serif-4.woff2',
                  'format': 'woff2',
                  'weight': '400 700',
                  'style': 'normal',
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

        expect(tokens.fontFaces, hasLength(1));
        expect(
          tokens.typographyHeadingLg.style.toCssDeclarations()['font-family'],
          "'Source Serif 4', 'Georgia', serif",
        );
        final css = tokens.toCssStylesheet();
        expect(css.indexOf('@font-face {'), lessThan(css.indexOf(':root {')));
        expect(
          css,
          contains(
            "--facetd-typography-heading-lg-font-family: 'Source Serif 4', 'Georgia', serif;",
          ),
        );
        expect(
          css,
          contains('--facetd-typography-heading-lg-letter-spacing: -0.5px;'),
        );
      },
    );

    test('emitCssThemeTokensDart emits preset functions and validates semantic fields', () {
      const json = '''
{
  "\$extensions": {
    "facetd": {
      "fontFaces": [
        {
          "family": "Source Serif 4",
          "src": "/assets/fonts/source-serif-4.woff2",
          "format": "woff2",
          "weight": "400 700",
          "style": "normal"
        }
      ]
    }
  },
  "semantic": {
    "surface": {
      "primary": { "\$value": "#1F4D32", "\$type": "color" }
    },
    "typography": {
      "headingLg": {
        "\$value": {
          "fontFamily": ["Source Serif 4", "Georgia", "serif"],
          "fontSize": "36px",
          "fontWeight": "semibold",
          "lineHeight": 1.12
        },
        "\$type": "typography"
      }
    },
    "dark": {
      "surface": {
        "primary": { "\$value": "#8ED3A6", "\$type": "color" }
      }
    }
  }
}
''';
      final doc = DtcgTokenDocument.parse(json);
      final cssCode = emitCssThemeTokensDart(doc, prefix: 'ministry');
      expect(
        cssCode,
        contains(
          "import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';",
        ),
      );
      expect(cssCode, contains('FacetdCssDesignTokens ministryCssTokens()'));
      expect(
        cssCode,
        contains('FacetdCssDesignTokens ministryCssDarkTokens()'),
      );
      expect(cssCode, contains('String ministryCssTokenStylesheet()'));
      expect(cssCode, contains('DtcgFontFace('));
      expect(
        cssCode,
        contains("fontFamilyFallback: <String>['Georgia', 'serif']"),
      );

      final badDoc = DtcgTokenDocument.parse('''
{
  "semantic": {
    "surface": {
      "brandAccent": { "\$value": "#123456", "\$type": "color" }
    }
  }
}
''');
      expect(
        () => emitCssThemeTokensDart(badDoc, prefix: 'brand'),
        throwsA(isA<DtcgParseException>()),
      );
    });
  });

  group('FacetdJasprThemeProvider and stylesheet helpers', () {
    testComponents('exposes custom tokens and emits inline style tag', (
      tester,
    ) async {
      final custom = FacetdCssDesignTokens.fromRemoteJson(<String, dynamic>{
        'semantic.surface.primary': '#123456',
      });
      tester.pumpComponent(
        FacetdJasprThemeProvider(
          tokens: custom,
          darkTokens: FacetdCssDesignTokens.dark(),
          child: facetdUiStyleElement(light: custom),
        ),
      );
      await tester.pump();
      expect(find.tag('style'), findsOneComponent);
    });

    test('fromRemoteJson rejects malicious fontFaces and facetdUiStyleElement prevents </style> breakout', () async {
      Jaspr.initializeApp();
      final tokens = FacetdCssDesignTokens.fromRemoteJson(<String, dynamic>{
        r'$extensions': <String, dynamic>{
          'facetd': <String, dynamic>{
            'fontFaces': <Map<String, dynamic>>[
              <String, dynamic>{
                'family': 'TestFont</style><!--INERT_MARKER--><style>',
                'src': '/fonts/a.woff2</style><!--INERT_MARKER--><style>',
                'display': 'swap; } </style><!--INERT_MARKER--><style>',
              },
              <String, dynamic>{
                'family': 'SafeFont</STYLE><!--INERT_MARKER--><STYLE>',
                'src': '/fonts/safe.woff2',
                'format': 'woff2',
                'weight': '400 700',
                'style': 'normal',
                'display': 'swap',
              },
            ],
          },
        },
        'semantic.typography.bodyMd': <String, dynamic>{
          'fontFamily': <String>[
            'Body</StYlE><!--INERT_MARKER--><style>',
            'sans-serif',
          ],
        },
      });

      // Malformed entry with invalid src/display is ignored; valid entry is kept.
      expect(tokens.fontFaces, hasLength(1));
      expect(tokens.fontFaces.single.src, '/fonts/safe.woff2');

      final html = utf8.decode(
        (await renderComponent(facetdUiStyleElement(light: tokens))).body,
      );
      expect(html, isNot(contains('</style><!--INERT_MARKER-->')));
      expect(
        RegExp(r'</style', caseSensitive: false).allMatches(html),
        hasLength(1),
      );
    });

    test('stylesheet underlines .facetd-link at rest', () {
      final css = facetdUiStylesheet();

      expect(
        css,
        contains(
          '.facetd-link {\n'
          '  color: var(--facetd-surface-primary);\n'
          '  text-decoration: underline;\n'
          '  text-underline-offset: 2px;\n'
          '  cursor: pointer;\n'
          '}',
        ),
      );
    });

    test('baseline() and dark() satisfy WCAG 2.2 SC 1.4.3 and SC 1.4.11', () {
      DtcgColorValue parseHex(String hex, String path) =>
          DtcgColorValue.parse(hex, path);

      for (final (mode, tokens) in [
        ('light', FacetdCssDesignTokens.baseline()),
        ('dark', FacetdCssDesignTokens.dark()),
      ]) {
        final violations = validateSurfacePaletteContrast(
          mode: mode,
          background: parseHex(tokens.surfaceBackground.color, '$mode.bg'),
          surface: parseHex(tokens.surfaceSurface.color, '$mode.surface'),
          primary: parseHex(tokens.surfacePrimary.color, '$mode.primary'),
          onPrimary: parseHex(tokens.surfaceOnPrimary.color, '$mode.onPrimary'),
          textPrimary: parseHex(
            tokens.surfaceTextPrimary.color,
            '$mode.textPrimary',
          ),
          textSecondary: parseHex(
            tokens.surfaceTextSecondary.color,
            '$mode.textSecondary',
          ),
          error: parseHex(tokens.surfaceError.color, '$mode.error'),
          onError: parseHex(tokens.surfaceOnError.color, '$mode.onError'),
          border: parseHex(tokens.surfaceBorder.color, '$mode.border'),
        );
        expect(
          violations,
          isEmpty,
          reason:
              'WCAG contrast violations in $mode:\n${violations.join('\n')}',
        );
      }
    });

    test('facetdUiStylesheet resets button.facetd-list-tile and emits :focus-visible and forced-colors rules', () {
      final css = facetdUiStylesheet();

      // .facetd-field-input must not unconditionally suppress outline.
      final fieldInputMatch = RegExp(r'\.facetd-field-input\s*\{[^}]*\}')
          .firstMatch(css);
      expect(fieldInputMatch, isNotNull);
      expect(fieldInputMatch!.group(0), isNot(contains('outline: none')));

      // Native button list tile reset rules.
      expect(css, contains('button.facetd-list-tile {'));
      expect(css, contains('width: 100%;'));
      expect(css, contains('text-align: left;'));
      expect(css, contains('font: inherit;'));

      // Shared :focus-visible rules across all interactive selectors.
      for (final selector in const <String>[
        '.facetd-btn:focus-visible',
        '.facetd-link:focus-visible',
        '.facetd-chip:focus-visible',
        '.facetd-segmented-item:focus-visible',
        '.facetd-select:focus-visible',
        '.facetd-switch-input:focus-visible + .facetd-switch-track',
        '.facetd-list-tile-clickable:focus-visible',
        '.facetd-app-bar-back:focus-visible',
        '.facetd-field-input:focus-visible',
      ]) {
        expect(css, contains(selector));
      }
      expect(
        css,
        contains('outline: 2px solid var(--facetd-surface-primary);'),
      );
      expect(css, contains('outline-offset: 2px;'));

      // New compact control rules.
      for (final selector in const <String>[
        '.facetd-segmented {',
        '.facetd-segmented-item {',
        '.facetd-segmented-item--selected {',
        '.facetd-select-field {',
        '.facetd-select {',
        '.facetd-switch {',
        '.facetd-switch--disabled {',
        '.facetd-switch-input {',
        '.facetd-switch-track {',
        '.facetd-switch-label {',
      ]) {
        expect(css, contains(selector));
      }

      // Windows High Contrast forced-colors focus ring.
      expect(css, contains('@media (forced-colors: active)'));
      expect(css, contains('outline: 2px solid Highlight;'));

      // Phone-landscape override within the tablet width band.
      final normalized = css.replaceAll(RegExp(r'\s+'), ' ');
      expect(
        normalized,
        contains(
          '@media (min-width: 600px) and (max-width: 1199.98px) and '
          '(max-height: 500px) and (orientation: landscape) { '
          '.facetd-vp-tablet { display: none; } '
          '.facetd-vp-phone { display: contents; } }',
        ),
      );
    });
  });
}
