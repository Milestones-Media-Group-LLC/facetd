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
}
