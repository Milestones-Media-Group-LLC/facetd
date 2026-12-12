import 'dart:io';

import 'package:design_tokens_core/design_tokens_core.dart';
import 'package:test/test.dart';

void main() {
  group('DtcgTokenDocument', () {
    test('throws DtcgParseException on circular aliases with path', () {
      const json = '''
{
  "a": { "\$value": "{b}" },
  "b": { "\$value": "{a}" }
}
''';
      expect(
        () => DtcgTokenDocument.parse(json),
        throwsA(
          isA<DtcgParseException>().having(
            (e) => e.message,
            'message',
            contains('Circular dependency'),
          ),
        ),
      );
    });

    test('throws DtcgParseException on missing alias with path', () {
      const json = '''
{
  "semantic": {
    "surface": {
      "primary": { "\$value": "{primitive.missing}" }
    }
  }
}
''';
      expect(
        () => DtcgTokenDocument.parse(json),
        throwsA(
          isA<DtcgParseException>()
              .having((e) => e.jsonPath, 'jsonPath', 'semantic.surface.primary')
              .having((e) => e.message, 'message', contains('Alias target')),
        ),
      );
    });

    test('throws DtcgParseException on dark override without baseline', () {
      const json = '''
{
  "semantic": {
    "dark": {
      "surface": {
        "orphan": { "\$value": "#000000" }
      }
    }
  }
}
''';
      expect(
        () => DtcgTokenDocument.parse(json),
        throwsA(isA<DtcgParseException>()),
      );
    });
  });

  group('MfeCssDesignTokens', () {
    test('baseline and dark expose light/dark values and error/border roles', () {
      final light = MfeCssDesignTokens.baseline();
      final dark = MfeCssDesignTokens.dark();

      expect(light.surfaceBackground.color, '#ffffff');
      expect(light.surfacePrimary.color, '#2196f3');
      expect(light.surfaceError.color, '#c62828');
      expect(light.surfaceOnError.color, '#ffffff');
      expect(light.surfaceBorder.color, '#e0e0e0');

      expect(dark.surfaceBackground.color, '#121212');
      expect(dark.surfacePrimary.color, '#90caf9');
      expect(dark.surfaceError.color, '#ef9a9a');
      expect(dark.surfaceOnError.color, '#212121');
      expect(dark.surfaceBorder.color, '#616161');

      expect(light.spacingLg.value, 24);
      expect(light.radiusMedium.value, 8);
      expect(light.motionNormal.duration, const Duration(milliseconds: 250));
      expect(light.typographyHeadingLg.style.fontSizePx, 28);
      expect(light.typographyHeadingLg.style.fontWeight, 700);
    });

    test('toCssStylesheet emits :root, dark attribute, and media query', () {
      final css = MfeCssDesignTokens.baseline().toCssStylesheet();

      expect(css, contains(':root {'));
      expect(css, contains('--mfe-surface-primary: #2196f3;'));
      expect(css, contains('--mfe-surface-error: #c62828;'));
      expect(css, contains('--mfe-surface-border: #e0e0e0;'));
      expect(css, contains('--mfe-spacing-lg: 24px;'));
      expect(css, contains('--mfe-typography-heading-lg-font-size: 28px;'));
      expect(css, contains('--mfe-elevation-none: none;'));
      expect(css, contains('--mfe-elevation-low: 0 1.0px 3.0px'));
      expect(css, contains('[data-mfe-theme="dark"] {'));
      expect(css, contains('--mfe-surface-background: #121212;'));
      expect(css, contains('@media (prefers-color-scheme: dark) {'));
      expect(css, contains(':root:not([data-mfe-theme="light"]) {'));
    });

    test('fromRemoteJson supports parseDark and contrastingOn resolution', () {
      final darkRemote = MfeCssDesignTokens.fromRemoteJson(
        <String, dynamic>{
          'semantic.dark.surface.primary': '#FFEB3B',
        },
        parseDark: true,
      );

      expect(darkRemote.surfaceBackground.color, '#121212');
      expect(darkRemote.surfacePrimary.color, '#ffeb3b');
      expect(darkRemote.surfaceOnPrimary.color, '#121212');

      final emptyDark = MfeCssDesignTokens.fromRemoteJson(
        const <String, dynamic>{},
        parseDark: true,
      );
      expect(emptyDark.surfaceOnPrimary.color, '#212121');
    });

    test('default.tokens.json matches packages/design_tokens_flutter when in workspace', () {
      final local = File('lib/tokens/default.tokens.json');
      final sibling = File('../design_tokens_flutter/lib/tokens/default.tokens.json');
      if (local.existsSync() && sibling.existsSync()) {
        expect(local.readAsStringSync(), sibling.readAsStringSync());
      }
    });

    test('fromRemoteJson supports fontFamily stacks, fontFaces, and quoted CSS', () {
      final tokens = MfeCssDesignTokens.fromRemoteJson(<String, dynamic>{
        r'$extensions': <String, dynamic>{
          'mfe': <String, dynamic>{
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
          "--mfe-typography-heading-lg-font-family: 'Source Serif 4', 'Georgia', serif;",
        ),
      );
      expect(css, contains('--mfe-typography-heading-lg-letter-spacing: -0.5px;'));
    });
  });

  group('Token typography, font stacks, and theme preset codegen', () {
    test('formatCssFontFamily quotes custom names and leaves CSS generic keywords unquoted', () {
      expect(
        formatCssFontFamily('Source Serif 4', const <String>['Georgia', 'serif']),
        "'Source Serif 4', 'Georgia', serif",
      );
      expect(
        formatCssFontFamily('Inter', const <String>['sans-serif']),
        "'Inter', sans-serif",
      );
      expect(
        formatCssFontFamily("'Inter', System-UI, sans-serif"),
        "'Inter', system-ui, sans-serif",
      );
    });

    test('dartIdentifierFromTokenFile derives valid camelCase names and rejects invalid stems', () {
      expect(
        dartIdentifierFromTokenFile('lib/tokens/ministry.theme.tokens.json'),
        'ministry',
      );
      expect(
        dartIdentifierFromTokenFile('brand_acme-dark.theme.tokens.json'),
        'brandAcmeDark',
      );
      expect(
        () => dartIdentifierFromTokenFile('123.theme.tokens.json'),
        throwsArgumentError,
      );
    });

    test('DtcgTokenDocument parses fontPackage, per-token overrides, font stacks, and fontFaces', () {
      const json = '''
{
  "\$extensions": {
    "mfe": {
      "fontPackage": "jf_design",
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
      },
      "caption": {
        "\$value": {
          "fontFamily": "Roboto",
          "fontPackage": null,
          "fontSize": "13px"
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
      expect(doc.fontPackage, 'jf_design');
      expect(doc.fontFaces, hasLength(1));

      final heading = doc.tokens
          .firstWhere((t) => t.fieldName == 'typographyHeadingLg')
          .value as DtcgTypographyValue;
      expect(heading.fontFamily, 'Source Serif 4');
      expect(heading.fontFamilyFallback, const <String>['Georgia', 'serif']);
      expect(heading.fontPackage, 'jf_design');

      final caption = doc.tokens
          .firstWhere((t) => t.fieldName == 'typographyCaption')
          .value as DtcgTypographyValue;
      expect(caption.fontFamily, 'Roboto');
      expect(caption.fontPackage, isNull);

      final cssCode = emitCssThemeTokensDart(doc, prefix: 'ministry');
      expect(cssCode, contains('MfeCssDesignTokens ministryCssTokens()'));
      expect(cssCode, contains('MfeCssDesignTokens ministryCssDarkTokens()'));
      expect(cssCode, contains('String ministryCssTokenStylesheet()'));
      expect(cssCode, contains('DtcgFontFace('));
      expect(
        cssCode,
        contains("fontFamilyFallback: <String>['Georgia', 'serif']"),
      );

      final flutterCode = emitFlutterThemeTokensDart(doc, prefix: 'ministry');
      expect(flutterCode, contains('MfeDesignTokens ministryTokens()'));
      expect(flutterCode, contains('MfeDesignTokens ministryDarkTokens()'));
      expect(flutterCode, contains('ThemeData ministryThemeData('));
      expect(
        flutterCode,
        contains("fontFamily: 'packages/jf_design/Source Serif 4'"),
      );
      expect(
        flutterCode,
        contains("fontFamilyFallback: <String>['Georgia', 'serif']"),
      );
      expect(flutterCode, contains('const SurfacePrimary(Color(0xFF8ED3A6))'));
    });

    test('theme emitters throw DtcgParseException on unknown semantic fields and invalid extensions', () {
      const unknownFieldJson = '''
{
  "semantic": {
    "surface": {
      "brandAccent": { "\$value": "#123456", "\$type": "color" }
    }
  }
}
''';
      final doc = DtcgTokenDocument.parse(unknownFieldJson);
      expect(
        () => emitCssThemeTokensDart(doc, prefix: 'brand'),
        throwsA(isA<DtcgParseException>()),
      );
      expect(
        () => emitFlutterThemeTokensDart(doc, prefix: 'brand'),
        throwsA(isA<DtcgParseException>()),
      );

      expect(
        () => DtcgTokenDocument.parse('{"\$extensions":{"mfe":{"fontFaces":"bad"}}}'),
        throwsA(isA<DtcgParseException>()),
      );
    });
  });
}
