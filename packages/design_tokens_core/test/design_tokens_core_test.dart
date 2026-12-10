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
  });
}
