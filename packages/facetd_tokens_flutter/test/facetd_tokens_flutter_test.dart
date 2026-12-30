import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:facetd_tokens_flutter/cupertino.dart';
import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';

void main() {
  group('FacetdDesignTokens', () {
    test('baseline factory creates tokens with expected defaults', () {
      final tokens = FacetdDesignTokens.baseline();

      expect(tokens.surfaceBackground.color, const Color(0xFFFFFFFF));
      expect(tokens.surfacePrimary.color, const Color(0xFF1565C0));
      expect(tokens.surfaceOnPrimary.color, const Color(0xFFFFFFFF));
      expect(tokens.surfaceTextPrimary.color, const Color(0xFF212121));

      expect(tokens.spacingNone.value, 0.0);
      expect(tokens.spacingMd.value, 16.0);

      expect(tokens.radiusSmall.value, 4.0);
      expect(tokens.radiusLarge.value, 16.0);
    });

    test('resolve* methods correctly resolve sealed token subclasses', () {
      final tokens = FacetdDesignTokens.baseline();

      expect(
        tokens.resolveSurface(const SurfaceBackground(Color(0xFFFFFFFF))),
        const Color(0xFFFFFFFF),
      );
      expect(
        tokens.resolveSurface(const SurfacePrimary(Color(0xFF1565C0))),
        const Color(0xFF1565C0),
      );
      expect(tokens.resolveSpacing(const SpacingMd(16.0)), 16.0);
      expect(tokens.resolveRadius(const RadiusLarge(16.0)), 16.0);
    });

    test(
      'fromRemoteJson correctly parses JSON overrides and respects defaults',
      () {
        final json = <String, dynamic>{
          'semantic.surface.primary': '#FF0055',
          'semantic.spacing.md': '20px',
          'semantic.radius.small': '6px',
        };
        final tokens = FacetdDesignTokens.fromRemoteJson(json);

        expect(tokens.surfacePrimary.color, const Color(0xFFFF0055));
        expect(tokens.spacingMd.value, 20.0);
        expect(tokens.radiusSmall.value, 6.0);
        expect(tokens.surfaceBackground.color, const Color(0xFFFFFFFF));
      },
    );

    test('omitted onPrimary contrasts with a remote primary', () {
      final darkPrimary = FacetdDesignTokens.fromRemoteJson({
        'semantic.surface.primary': '#1E1E2E',
      });
      expect(darkPrimary.surfaceOnPrimary.color, const Color(0xFFFFFFFF));

      final explicit = FacetdDesignTokens.fromRemoteJson({
        'semantic.surface.primary': '#1E1E2E',
        'semantic.surface.onPrimary': '#FFD700',
      });
      expect(explicit.surfaceOnPrimary.color, const Color(0xFFFFD700));
    });

    test('copyWith updates specified fields', () {
      final tokens = FacetdDesignTokens.baseline();
      final updated = tokens.copyWith(
        surfaceBackground: const SurfaceBackground(Color(0xFF000000)),
        spacingMd: const SpacingMd(20.0),
      );

      expect(updated.surfaceBackground.color, const Color(0xFF000000));
      expect(updated.spacingMd.value, 20.0);
      // Other fields should remain the same
      expect(updated.surfacePrimary.color, const Color(0xFF1565C0));
    });

    test('lerp interpolates values', () {
      final tokens1 = FacetdDesignTokens.baseline();
      final tokens2 = FacetdDesignTokens.baseline().copyWith(
        surfaceBackground: const SurfaceBackground(Color(0xFF000000)),
        spacingMd: const SpacingMd(32.0),
      );

      final lerped = tokens1.lerp(tokens2, 0.5);

      final expectedColor = Color.lerp(
        const Color(0xFFFFFFFF),
        const Color(0xFF000000),
        0.5,
      )!;
      expect(lerped.surfaceBackground.color, expectedColor);

      expect(lerped.spacingMd.value, 24.0);
    });
  });

  group('M9: typography, elevation, motion', () {
    test('baseline exposes compiled typography tokens', () {
      final tokens = FacetdDesignTokens.baseline();

      expect(tokens.typographyHeadingLg.style.fontSize, 28);
      expect(tokens.typographyHeadingLg.style.fontWeight, FontWeight.w700);
      expect(tokens.typographyHeadingLg.style.height, 1.2);

      expect(tokens.typographyHeadingMd.style.fontSize, 20);
      expect(tokens.typographyHeadingMd.style.fontWeight, FontWeight.w500);
      expect(tokens.typographyHeadingMd.style.height, 1.25);

      expect(tokens.typographyBodyMd.style.fontSize, 16);
      expect(tokens.typographyBodyMd.style.fontWeight, FontWeight.w400);
      expect(tokens.typographyBodyMd.style.height, 1.5);

      expect(tokens.typographyCaption.style.fontSize, 12);
      expect(tokens.typographyCaption.style.fontWeight, FontWeight.w400);
      expect(tokens.typographyCaption.style.height, 1.4);
    });

    test('baseline exposes elevation and motion tokens', () {
      final tokens = FacetdDesignTokens.baseline();

      expect(tokens.elevationNone.value, 0);
      expect(tokens.elevationLow.value, 2);
      expect(tokens.elevationMedium.value, 6);
      expect(tokens.elevationHigh.value, 12);

      expect(tokens.motionFast.duration, const Duration(milliseconds: 100));
      expect(tokens.motionNormal.duration, const Duration(milliseconds: 250));
      expect(tokens.motionSlow.duration, const Duration(milliseconds: 400));
    });

    test('resolveTypography/Elevation/Motion resolve sealed subclasses exhaustively', () {
      final tokens = FacetdDesignTokens.baseline();

      expect(
        tokens.resolveTypography(const TypographyHeadingLg(TextStyle())),
        tokens.typographyHeadingLg.style,
      );
      expect(
        tokens.resolveTypography(const TypographyCaption(TextStyle())).fontSize,
        12,
      );
      expect(tokens.resolveElevation(const ElevationMedium(0)), 6);
      expect(tokens.resolveElevation(const ElevationHigh(0)), 12);
      expect(
        tokens.resolveMotion(const MotionSlow(Duration.zero)),
        const Duration(milliseconds: 400),
      );
      expect(
        tokens.resolveMotion(const MotionFast(Duration.zero)),
        const Duration(milliseconds: 100),
      );
    });

    test('sealed token hierarchies support exhaustive switches', () {
      String describe(TypographyToken t) => switch (t) {
        TypographyHeadingLg() => 'headingLg',
        TypographyHeadingMd() => 'headingMd',
        TypographyBodyMd() => 'bodyMd',
        TypographyCaption() => 'caption',
      };
      String level(ElevationToken e) => switch (e) {
        ElevationNone() => 'none',
        ElevationLow() => 'low',
        ElevationMedium() => 'medium',
        ElevationHigh() => 'high',
      };
      String speed(MotionToken m) => switch (m) {
        MotionFast() => 'fast',
        MotionNormal() => 'normal',
        MotionSlow() => 'slow',
      };

      final tokens = FacetdDesignTokens.baseline();
      expect(describe(tokens.typographyBodyMd), 'bodyMd');
      expect(level(tokens.elevationHigh), 'high');
      expect(speed(tokens.motionNormal), 'normal');
    });

    test('copyWith updates new token fields', () {
      final updated = FacetdDesignTokens.baseline().copyWith(
        typographyBodyMd: const TypographyBodyMd(TextStyle(fontSize: 18)),
        elevationHigh: const ElevationHigh(24),
        motionFast: const MotionFast(Duration(milliseconds: 50)),
      );

      expect(updated.typographyBodyMd.style.fontSize, 18);
      expect(updated.elevationHigh.value, 24);
      expect(updated.motionFast.duration, const Duration(milliseconds: 50));
      // Untouched fields keep baseline values.
      expect(updated.typographyHeadingLg.style.fontSize, 28);
      expect(updated.elevationLow.value, 2);
      expect(updated.motionSlow.duration, const Duration(milliseconds: 400));
    });

    test('lerp interpolates typography, elevation and motion', () {
      final a = FacetdDesignTokens.baseline();
      final b = a.copyWith(
        typographyHeadingLg: const TypographyHeadingLg(
          TextStyle(fontSize: 36, fontWeight: FontWeight.w700, height: 1.2),
        ),
        elevationMedium: const ElevationMedium(10),
        motionNormal: const MotionNormal(Duration(milliseconds: 750)),
      );

      final lerped = a.lerp(b, 0.5);

      expect(lerped.typographyHeadingLg.style.fontSize, 32);
      expect(lerped.typographyHeadingLg.style.fontWeight, FontWeight.w700);
      expect(lerped.elevationMedium.value, 8);
      expect(lerped.motionNormal.duration, const Duration(milliseconds: 500));
      // Unchanged fields lerp to themselves.
      expect(lerped.elevationHigh.value, 12);
      expect(lerped.motionFast.duration, const Duration(milliseconds: 100));
    });

    test('lerp returns this when other is not FacetdDesignTokens', () {
      final a = FacetdDesignTokens.baseline();
      expect(identical(a.lerp(null, 0.5), a), isTrue);
    });
  });

  group('M9: dark mode', () {
    test('dark() applies semantic.dark.* surface overrides only', () {
      final dark = FacetdDesignTokens.dark();
      final base = FacetdDesignTokens.baseline();

      expect(dark.surfaceBackground.color, const Color(0xFF121212));
      expect(dark.surfaceSurface.color, const Color(0xFF212121));
      expect(dark.surfacePrimary.color, const Color(0xFF90CAF9));
      expect(dark.surfaceTextPrimary.color, const Color(0xFFFFFFFF));
      expect(dark.surfaceTextSecondary.color, const Color(0xFF9E9E9E));
      expect(dark.surfaceOnPrimary.color, const Color(0xFF212121));

      // Non-overridden categories stay at baseline.
      expect(dark.spacingMd.value, 16);
      expect(dark.radiusLarge.value, base.radiusLarge.value);
      expect(dark.typographyHeadingLg.style, base.typographyHeadingLg.style);
      expect(dark.elevationMedium.value, base.elevationMedium.value);
      expect(dark.motionNormal.duration, base.motionNormal.duration);
    });

    test('baseline().lerp(dark(), 0.5) interpolates surfaces and keeps shared values', () {
      final base = FacetdDesignTokens.baseline();
      final dark = FacetdDesignTokens.dark();

      final mid = base.lerp(dark, 0.5);

      expect(
        mid.surfaceBackground.color,
        Color.lerp(const Color(0xFFFFFFFF), const Color(0xFF121212), 0.5)!,
      );
      expect(
        mid.surfacePrimary.color,
        Color.lerp(const Color(0xFF1565C0), const Color(0xFF90CAF9), 0.5)!,
      );
      // Values identical in both presets are unchanged by lerp.
      expect(mid.typographyHeadingLg.style.fontSize, 28);
      expect(mid.typographyBodyMd.style.height, 1.5);
      expect(mid.elevationHigh.value, 12);
      expect(mid.motionSlow.duration, const Duration(milliseconds: 400));
      expect(mid.spacingMd.value, 16);
    });

    test('dark() is usable as a ThemeExtension via context.tokens', () {
      final theme = ThemeData(extensions: [FacetdDesignTokens.dark()]);
      final ext = theme.extension<FacetdDesignTokens>();
      expect(ext, isNotNull);
      expect(ext!.surfaceBackground.color, const Color(0xFF121212));
    });
  });

  group('M9: fromRemoteJson', () {
    test('parses motion, elevation and typography overrides', () {
      final tokens = FacetdDesignTokens.fromRemoteJson(<String, dynamic>{
        'semantic.motion.fast': '80ms',
        'semantic.elevation.high': 20,
        'semantic.typography.bodyMd': {'fontSize': 18, 'fontWeight': 500},
      });

      expect(tokens.motionFast.duration, const Duration(milliseconds: 80));
      expect(tokens.elevationHigh.value, 20);
      expect(tokens.typographyBodyMd.style.fontSize, 18);
      expect(tokens.typographyBodyMd.style.fontWeight, FontWeight.w500);
      // Unspecified typography properties fall back to baseline.
      expect(tokens.typographyBodyMd.style.height, 1.5);

      // Everything else remains baseline.
      expect(tokens.motionNormal.duration, const Duration(milliseconds: 250));
      expect(tokens.elevationMedium.value, 6);
      expect(tokens.typographyHeadingLg.style.fontSize, 28);
      expect(tokens.surfacePrimary.color, const Color(0xFF1565C0));
    });

    test('accepts alternate motion, weight and size encodings', () {
      final tokens = FacetdDesignTokens.fromRemoteJson(<String, dynamic>{
        'semantic.motion.slow': '1.5s',
        'semantic.motion.normal': 300,
        'semantic.typography.headingLg': {
          'fontSize': '32px',
          'fontWeight': 'bold',
          'lineHeight': 1.1,
        },
        'semantic.typography.headingMd': {'fontWeight': 'w600'},
        'semantic.typography.caption': {
          'height': 2,
          'letterSpacing': 0.5,
          'fontFamily': 'Inter',
        },
      });

      expect(tokens.motionSlow.duration, const Duration(milliseconds: 1500));
      expect(tokens.motionNormal.duration, const Duration(milliseconds: 300));

      expect(tokens.typographyHeadingLg.style.fontSize, 32);
      expect(tokens.typographyHeadingLg.style.fontWeight, FontWeight.w700);
      expect(tokens.typographyHeadingLg.style.height, 1.1);

      expect(tokens.typographyHeadingMd.style.fontWeight, FontWeight.w600);
      expect(tokens.typographyHeadingMd.style.fontSize, 20);

      expect(tokens.typographyCaption.style.height, 2);
      expect(tokens.typographyCaption.style.letterSpacing, 0.5);
      expect(tokens.typographyCaption.style.fontFamily, 'Inter');
      expect(tokens.typographyCaption.style.fontSize, 12);
    });

    test('supports nested DTCG shape and camelCase field keys', () {
      final tokens = FacetdDesignTokens.fromRemoteJson(<String, dynamic>{
        'semantic': <String, dynamic>{
          'elevation': <String, dynamic>{
            'low': <String, dynamic>{r'$value': 4, r'$type': 'number'},
          },
          'motion': <String, dynamic>{
            'fast': <String, dynamic>{r'$value': '120ms', r'$type': 'duration'},
          },
        },
        'elevationMedium': 7,
      });

      expect(tokens.elevationLow.value, 4);
      expect(tokens.motionFast.duration, const Duration(milliseconds: 120));
      expect(tokens.elevationMedium.value, 7);
    });

    test('ignores malformed values and keeps baseline', () {
      final tokens = FacetdDesignTokens.fromRemoteJson(<String, dynamic>{
        'semantic.motion.fast': 'soon',
        'semantic.elevation.high': 'tall',
        'semantic.typography.bodyMd': 'not-a-map',
        'semantic.typography.caption': {'fontWeight': 'unknown-weight'},
      });

      expect(tokens.motionFast.duration, const Duration(milliseconds: 100));
      expect(tokens.elevationHigh.value, 12);
      expect(tokens.typographyBodyMd.style.fontSize, 16);
      expect(tokens.typographyCaption.style.fontWeight, FontWeight.w400);
    });
  });

  group('M22.4: error/border tokens and remote dark themes', () {
    test('baseline and dark expose error, onError, and border tokens', () {
      final light = FacetdDesignTokens.baseline();
      final dark = FacetdDesignTokens.dark();

      expect(light.surfaceError.color, const Color(0xFFC62828));
      expect(light.surfaceOnError.color, const Color(0xFFFFFFFF));
      expect(light.surfaceBorder.color, const Color(0xFF757575));

      expect(dark.surfaceError.color, const Color(0xFFEF9A9A));
      expect(dark.surfaceOnError.color, const Color(0xFF212121));
      expect(dark.surfaceBorder.color, const Color(0xFF757575));

      expect(
        light.resolveSurface(const SurfaceError(Color(0x00000000))),
        light.surfaceError.color,
      );
      expect(
        light.resolveSurface(const SurfaceOnError(Color(0x00000000))),
        light.surfaceOnError.color,
      );
      expect(
        light.resolveSurface(const SurfaceBorder(Color(0x00000000))),
        light.surfaceBorder.color,
      );
    });

    test('fromRemoteJson honors parseDark, custom base, and resolved contrastingOn', () {
      final dark = FacetdDesignTokens.fromRemoteJson(<String, dynamic>{
        'semantic.dark.surface.primary': '#FFEB3B',
      }, parseDark: true);
      expect(dark.surfaceBackground.color, const Color(0xFF121212));
      expect(dark.surfacePrimary.color, const Color(0xFFFFEB3B));
      expect(dark.surfaceOnPrimary.color, const Color(0xFF121212));

      final emptyDark = FacetdDesignTokens.fromRemoteJson(
        const <String, dynamic>{},
        parseDark: true,
      );
      expect(emptyDark.surfaceOnPrimary.color, const Color(0xFF212121));

      final withCustomBase = FacetdDesignTokens.fromRemoteJson(
        const <String, dynamic>{'semantic.spacing.md': 22},
        base: FacetdDesignTokens.dark(),
      );
      expect(withCustomBase.surfaceBackground.color, const Color(0xFF121212));
      expect(withCustomBase.spacingMd.value, 22);
    });
  });

  group('Token typography, fontPackage, ThemeData and Cupertino inheritance', () {
    test('fromRemoteJson binds doc/token fontPackage and fontFamilyFallback stacks', () {
      final tokens = FacetdDesignTokens.fromRemoteJson(<String, dynamic>{
        r'$extensions': <String, dynamic>{
          'facetd': <String, dynamic>{'fontPackage': 'jf_design'},
        },
        'semantic.typography.headingLg': <String, dynamic>{
          'fontFamily': <String>['Source Serif 4', 'Georgia', 'serif'],
          'fontSize': '36px',
          'fontWeight': 'semibold',
          'lineHeight': 1.12,
        },
        'semantic.typography.caption': <String, dynamic>{
          'fontFamily': 'Roboto',
          'fontPackage': null,
        },
      });

      expect(
        tokens.typographyHeadingLg.style.fontFamily,
        'packages/jf_design/Source Serif 4',
      );
      expect(
        tokens.typographyHeadingLg.style.fontFamilyFallback,
        const <String>['Georgia', 'serif'],
      );
      expect(tokens.typographyCaption.style.fontFamily, 'Roboto');
    });

    test('toThemeData derives ColorScheme, TextTheme, buttons, AppBar and NavigationBar from tokens', () {
      final tokens = FacetdDesignTokens.fromRemoteJson(<String, dynamic>{
        r'$extensions': <String, dynamic>{
          'facetd': <String, dynamic>{'fontPackage': 'jf_design'},
        },
        'semantic.surface.background': '#F3EFE6',
        'semantic.surface.surface': '#E7E0D2',
        'semantic.surface.primary': '#1F4D32',
        'semantic.surface.onPrimary': '#FFFFFF',
        'semantic.surface.text.primary': '#14181F',
        'semantic.surface.text.secondary': '#4B5563',
        'semantic.typography.headingLg': <String, dynamic>{
          'fontFamily': <String>['Source Serif 4', 'Georgia', 'serif'],
          'fontSize': '36px',
          'fontWeight': 'semibold',
          'lineHeight': 1.12,
        },
        'semantic.typography.headingMd': <String, dynamic>{
          'fontFamily': <String>['Source Serif 4', 'Georgia', 'serif'],
          'fontSize': '26px',
          'fontWeight': 'semibold',
          'lineHeight': 1.2,
        },
        'semantic.typography.bodyMd': <String, dynamic>{
          'fontFamily': <String>['Inter', 'sans-serif'],
          'fontSize': '16px',
          'fontWeight': 'regular',
          'lineHeight': 1.6,
        },
        'semantic.typography.caption': <String, dynamic>{
          'fontFamily': <String>['Inter', 'sans-serif'],
          'fontSize': '13px',
          'fontWeight': 'medium',
          'lineHeight': 1.4,
        },
      });

      final theme = tokens.toThemeData();
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, const Color(0xFF1F4D32));
      expect(theme.colorScheme.onPrimary, const Color(0xFFFFFFFF));
      expect(theme.scaffoldBackgroundColor, const Color(0xFFF3EFE6));
      expect(
        theme.textTheme.displayLarge?.fontFamily,
        'packages/jf_design/Source Serif 4',
      );
      expect(
        theme.textTheme.headlineLarge?.fontFamily,
        'packages/jf_design/Source Serif 4',
      );
      expect(
        theme.textTheme.headlineMedium?.fontFamily,
        'packages/jf_design/Source Serif 4',
      );
      expect(theme.textTheme.bodyLarge?.fontFamily, 'packages/jf_design/Inter');
      expect(
        theme.textTheme.labelLarge?.fontFamily,
        'packages/jf_design/Inter',
      );
      expect(
        theme.appBarTheme.titleTextStyle?.fontFamily,
        'packages/jf_design/Source Serif 4',
      );
      expect(
        theme.filledButtonTheme.style?.textStyle
            ?.resolve(const <WidgetState>{})
            ?.fontFamily,
        'packages/jf_design/Inter',
      );
      expect(
        theme.outlinedButtonTheme.style?.textStyle
            ?.resolve(const <WidgetState>{})
            ?.fontFamily,
        'packages/jf_design/Inter',
      );
      expect(
        theme.textButtonTheme.style?.textStyle
            ?.resolve(const <WidgetState>{})
            ?.fontFamily,
        'packages/jf_design/Inter',
      );
      expect(theme.navigationBarTheme.backgroundColor, const Color(0xFFE7E0D2));
      expect(
        theme.navigationBarTheme.labelTextStyle
            ?.resolve(const <WidgetState>{})
            ?.fontFamily,
        'packages/jf_design/Inter',
      );
      expect(theme.extension<FacetdDesignTokens>(), same(tokens));

      final cupertino = tokens.toCupertinoThemeData();
      expect(cupertino.primaryColor, const Color(0xFF1F4D32));
      expect(cupertino.scaffoldBackgroundColor, const Color(0xFFF3EFE6));
      expect(cupertino.barBackgroundColor, const Color(0xFFE7E0D2));
      expect(
        cupertino.textTheme.textStyle.fontFamily,
        'packages/jf_design/Inter',
      );
      expect(
        cupertino.textTheme.navTitleTextStyle.fontFamily,
        'packages/jf_design/Source Serif 4',
      );
    });

    test('emitFlutterThemeTokensDart binds fontPackage, fontFamilyFallback, and dark overrides', () {
      const json = '''
{
  "\$extensions": {
    "facetd": {
      "fontPackage": "jf_design"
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
      final flutterCode = emitFlutterThemeTokensDart(doc, prefix: 'ministry');
      expect(
        flutterCode,
        contains(
          "import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';",
        ),
      );
      expect(flutterCode, contains('FacetdDesignTokens ministryTokens()'));
      expect(flutterCode, contains('FacetdDesignTokens ministryDarkTokens()'));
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
        () => emitFlutterThemeTokensDart(badDoc, prefix: 'brand'),
        throwsA(isA<DtcgParseException>()),
      );
    });
  });

  group('WCAG 2.2 default token contrast', () {
    test('baseline() and dark() satisfy WCAG 2.2 SC 1.4.3 and SC 1.4.11', () {
      DtcgColorValue toDtcg(Color c) => DtcgColorValue(c.toARGB32());

      for (final (mode, tokens) in [
        ('light', FacetdDesignTokens.baseline()),
        ('dark', FacetdDesignTokens.dark()),
      ]) {
        final violations = validateSurfacePaletteContrast(
          mode: mode,
          background: toDtcg(tokens.surfaceBackground.color),
          surface: toDtcg(tokens.surfaceSurface.color),
          primary: toDtcg(tokens.surfacePrimary.color),
          onPrimary: toDtcg(tokens.surfaceOnPrimary.color),
          textPrimary: toDtcg(tokens.surfaceTextPrimary.color),
          textSecondary: toDtcg(tokens.surfaceTextSecondary.color),
          error: toDtcg(tokens.surfaceError.color),
          onError: toDtcg(tokens.surfaceOnError.color),
          border: toDtcg(tokens.surfaceBorder.color),
        );
        expect(
          violations,
          isEmpty,
          reason:
              'WCAG contrast violations in $mode:\n${violations.join('\n')}',
        );
      }
    });
  });
}
