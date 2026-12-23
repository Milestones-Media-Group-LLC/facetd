import 'dart:io';

import 'package:facetd_tokens_core/facetd_tokens_core.dart';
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

  group('Token typography, font stacks, and identifier derivation', () {
    test('formatCssFontFamily quotes custom names and leaves CSS generic keywords unquoted', () {
      expect(
        formatCssFontFamily('Source Serif 4', const <String>[
          'Georgia',
          'serif',
        ]),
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
    "facetd": {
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

      final heading =
          doc.tokens
                  .firstWhere((t) => t.fieldName == 'typographyHeadingLg')
                  .value
              as DtcgTypographyValue;
      expect(heading.fontFamily, 'Source Serif 4');
      expect(heading.fontFamilyFallback, const <String>['Georgia', 'serif']);
      expect(heading.fontPackage, 'jf_design');

      final caption =
          doc.tokens.firstWhere((t) => t.fieldName == 'typographyCaption').value
              as DtcgTypographyValue;
      expect(caption.fontFamily, 'Roboto');
      expect(caption.fontPackage, isNull);
    });

    test('still accepts legacy \$extensions.mfe fallback', () {
      final doc = DtcgTokenDocument.parse(
        '{"\$extensions":{"mfe":{"fontPackage":"legacy_pkg"}}}',
      );
      expect(doc.fontPackage, 'legacy_pkg');
    });

    test('throws DtcgParseException on invalid facetd extensions', () {
      expect(
        () => DtcgTokenDocument.parse(
          '{"\$extensions":{"facetd":{"fontFaces":"bad"}}}',
        ),
        throwsA(isA<DtcgParseException>()),
      );
    });
  });

  group('WCAG 2.2 contrast validation', () {
    test('computes expected WCAG 2.2 relative luminance contrast ratios', () {
      const white = DtcgColorValue(0xFFFFFFFF);
      const blue800 = DtcgColorValue(0xFF1565C0);
      const gray600 = DtcgColorValue(0xFF757575);
      const gray900 = DtcgColorValue(0xFF212121);
      const gray950 = DtcgColorValue(0xFF121212);

      expect(wcagContrastRatio(blue800, white), closeTo(5.75, 0.05));
      expect(wcagContrastRatio(gray600, white), closeTo(4.61, 0.05));
      expect(wcagContrastRatio(gray600, gray900), closeTo(3.49, 0.05));
      expect(wcagContrastRatio(gray600, gray950), closeTo(4.07, 0.05));
    });

    test('flags SC 1.4.3 text and SC 1.4.11 non-text border contrast violations', () {
      final violations = validateSurfacePaletteContrast(
        mode: 'light',
        background: const DtcgColorValue(0xFFFFFFFF),
        surface: const DtcgColorValue(0xFFFFFFFF),
        primary: const DtcgColorValue(0xFF2196F3),
        onPrimary: const DtcgColorValue(0xFFFFFFFF),
        textPrimary: const DtcgColorValue(0xFF212121),
        textSecondary: const DtcgColorValue(0xFF616161),
        error: const DtcgColorValue(0xFFC62828),
        onError: const DtcgColorValue(0xFFFFFFFF),
        border: const DtcgColorValue(0xFFE0E0E0),
      );

      final pairs = violations.map((v) => v.pairName).toSet();
      expect(pairs, contains('primary on background'));
      expect(pairs, contains('primary on surface'));
      expect(pairs, contains('onPrimary on primary'));
      expect(pairs, contains('border on background'));
      expect(pairs, contains('border on surface'));
      expect(
        violations
            .firstWhere((v) => v.pairName == 'border on background')
            .criterion,
        'WCAG 2.2 SC 1.4.11',
      );
      expect(
        violations
            .firstWhere((v) => v.pairName == 'primary on background')
            .criterion,
        'WCAG 2.2 SC 1.4.3',
      );
    });

    test('default Flutter and Jaspr default.tokens.json pass WCAG 2.2 SC 1.4.3 and SC 1.4.11', () {
      for (final relativePath in const <String>[
        '../facetd_tokens_flutter/lib/tokens/default.tokens.json',
        '../facetd_tokens_jaspr/lib/tokens/default.tokens.json',
      ]) {
        final file = File(relativePath);
        if (!file.existsSync()) continue;
        final doc = DtcgTokenDocument.parse(file.readAsStringSync());
        final violations = validateDtcgDocumentContrast(doc);
        expect(
          violations,
          isEmpty,
          reason: 'Contrast violations in $relativePath:\n'
              '${violations.join('\n')}',
        );
      }
    });
  });
}
