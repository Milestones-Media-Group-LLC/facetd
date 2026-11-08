import 'package:design_tokens/tokens/default.tokens.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every MD3 color role, read from a [ColorScheme].
final Map<String, Color Function(ColorScheme)> _roles = {
  'primary': (c) => c.primary,
  'onPrimary': (c) => c.onPrimary,
  'primaryContainer': (c) => c.primaryContainer,
  'onPrimaryContainer': (c) => c.onPrimaryContainer,
  'primaryFixed': (c) => c.primaryFixed,
  'primaryFixedDim': (c) => c.primaryFixedDim,
  'onPrimaryFixed': (c) => c.onPrimaryFixed,
  'onPrimaryFixedVariant': (c) => c.onPrimaryFixedVariant,
  'secondary': (c) => c.secondary,
  'onSecondary': (c) => c.onSecondary,
  'secondaryContainer': (c) => c.secondaryContainer,
  'onSecondaryContainer': (c) => c.onSecondaryContainer,
  'secondaryFixed': (c) => c.secondaryFixed,
  'secondaryFixedDim': (c) => c.secondaryFixedDim,
  'onSecondaryFixed': (c) => c.onSecondaryFixed,
  'onSecondaryFixedVariant': (c) => c.onSecondaryFixedVariant,
  'tertiary': (c) => c.tertiary,
  'onTertiary': (c) => c.onTertiary,
  'tertiaryContainer': (c) => c.tertiaryContainer,
  'onTertiaryContainer': (c) => c.onTertiaryContainer,
  'tertiaryFixed': (c) => c.tertiaryFixed,
  'tertiaryFixedDim': (c) => c.tertiaryFixedDim,
  'onTertiaryFixed': (c) => c.onTertiaryFixed,
  'onTertiaryFixedVariant': (c) => c.onTertiaryFixedVariant,
  'error': (c) => c.error,
  'onError': (c) => c.onError,
  'errorContainer': (c) => c.errorContainer,
  'onErrorContainer': (c) => c.onErrorContainer,
  'surface': (c) => c.surface,
  'onSurface': (c) => c.onSurface,
  'surfaceDim': (c) => c.surfaceDim,
  'surfaceBright': (c) => c.surfaceBright,
  'surfaceContainerLowest': (c) => c.surfaceContainerLowest,
  'surfaceContainerLow': (c) => c.surfaceContainerLow,
  'surfaceContainer': (c) => c.surfaceContainer,
  'surfaceContainerHigh': (c) => c.surfaceContainerHigh,
  'surfaceContainerHighest': (c) => c.surfaceContainerHighest,
  'onSurfaceVariant': (c) => c.onSurfaceVariant,
  'outline': (c) => c.outline,
  'outlineVariant': (c) => c.outlineVariant,
  'shadow': (c) => c.shadow,
  'scrim': (c) => c.scrim,
  'inverseSurface': (c) => c.inverseSurface,
  'onInverseSurface': (c) => c.onInverseSurface,
  'inversePrimary': (c) => c.inversePrimary,
  'surfaceTint': (c) => c.surfaceTint,
};

/// Asserts that [tokens] carry exactly the MD3 scheme Flutter generates.
void _expectMatchesFlutterScheme(MfeDesignTokens tokens, ColorScheme expected) {
  final actual = tokens.toColorScheme();
  expect(actual.brightness, expected.brightness);
  for (final MapEntry(key: role, value: read) in _roles.entries) {
    expect(
      read(actual).toARGB32(),
      read(expected).toARGB32(),
      reason: '$role differs from ColorScheme.fromSeed',
    );
  }
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('MD3 color roles', () {
    test('baseline() and dark() equal ColorScheme.fromSeed for the md3 seed', () {
      for (final (tokens, brightness) in [
        (MfeDesignTokens.baseline(), Brightness.light),
        (MfeDesignTokens.dark(), Brightness.dark),
      ]) {
        _expectMatchesFlutterScheme(
          tokens,
          ColorScheme.fromSeed(
            seedColor: MfeDesignTokens.seedColor,
            brightness: brightness,
            dynamicSchemeVariant: MfeDesignTokens.defaultVariant,
            contrastLevel: MfeDesignTokens.defaultContrastLevel,
          ),
        );
      }
    });

    test('fromSeed equals ColorScheme.fromSeed for every variant and brightness', () {
      const seeds = [Color(0xFFFFD700), Color(0xFFFF007F), Color(0xFF2E7D32)];
      for (final seed in seeds) {
        for (final variant in DynamicSchemeVariant.values) {
          for (final brightness in Brightness.values) {
            _expectMatchesFlutterScheme(
              MfeDesignTokens.fromSeed(seed, brightness: brightness, variant: variant),
              ColorScheme.fromSeed(
                seedColor: seed,
                brightness: brightness,
                dynamicSchemeVariant: variant,
              ),
            );
          }
        }
      }
    });

    test('fromSeed keeps non-color tokens from base', () {
      final base = MfeDesignTokens.baseline().copyWith(spacingMd: const SpacingMd(20));
      final tokens = MfeDesignTokens.fromSeed(const Color(0xFF2E7D32), base: base);

      expect(tokens.spacingMd.value, 20);
      expect(tokens.typographyBodyLarge.style, base.typographyBodyLarge.style);
    });

    test('content roles meet WCAG AA against their containers', () {
      for (final seed in [MfeDesignTokens.seedColor, const Color(0xFFFFD700), const Color(0xFFFF007F)]) {
        for (final brightness in Brightness.values) {
          final t = MfeDesignTokens.fromSeed(seed, brightness: brightness);
          for (final (fg, bg) in [
            (t.colorOnPrimary, t.colorPrimary),
            (t.colorOnPrimaryContainer, t.colorPrimaryContainer),
            (t.colorOnSecondaryContainer, t.colorSecondaryContainer),
            (t.colorOnSurface, t.colorSurface),
            (t.colorOnSurfaceVariant, t.colorSurface),
            (t.colorOnSurfaceVariant, t.colorSurfaceContainerHighest),
            (t.colorOnError, t.colorError),
          ]) {
            expect(
              _contrast(fg.color, bg.color),
              greaterThanOrEqualTo(4.5),
              reason: '${fg.runtimeType} on ${bg.runtimeType} ($seed, $brightness)',
            );
          }
        }
      }
    });

    test('brightness follows the surface role', () {
      expect(MfeDesignTokens.baseline().brightness, Brightness.light);
      expect(MfeDesignTokens.dark().brightness, Brightness.dark);
    });
  });

  group('MD3 type, shape, elevation and motion scales', () {
    test('typography follows the MD3 type scale', () {
      final t = MfeDesignTokens.baseline();
      // (style, fontSize, lineHeight px, weight, letterSpacing)
      for (final (style, size, lineHeight, weight, tracking) in [
        (t.typographyDisplayLarge.style, 57.0, 64.0, FontWeight.w400, -0.25),
        (t.typographyHeadlineMedium.style, 28.0, 36.0, FontWeight.w400, 0.0),
        (t.typographyTitleLarge.style, 22.0, 28.0, FontWeight.w400, 0.0),
        (t.typographyTitleMedium.style, 16.0, 24.0, FontWeight.w500, 0.15),
        (t.typographyBodyLarge.style, 16.0, 24.0, FontWeight.w400, 0.5),
        (t.typographyBodyMedium.style, 14.0, 20.0, FontWeight.w400, 0.25),
        (t.typographyBodySmall.style, 12.0, 16.0, FontWeight.w400, 0.4),
        (t.typographyLabelLarge.style, 14.0, 20.0, FontWeight.w500, 0.1),
        (t.typographyLabelSmall.style, 11.0, 16.0, FontWeight.w500, 0.5),
      ]) {
        expect(style.fontSize, size);
        expect(style.fontSize! * style.height!, closeTo(lineHeight, 0.01));
        expect(style.fontWeight, weight);
        expect(style.letterSpacing, tracking);
      }
    });

    test('toTextTheme maps all 15 MD3 styles', () {
      final t = MfeDesignTokens.baseline();
      final theme = t.toTextTheme();

      expect(theme.displayLarge, t.typographyDisplayLarge.style);
      expect(theme.headlineSmall, t.typographyHeadlineSmall.style);
      expect(theme.titleSmall, t.typographyTitleSmall.style);
      expect(theme.bodyMedium, t.typographyBodyMedium.style);
      expect(theme.labelMedium, t.typographyLabelMedium.style);
    });

    test('shape, elevation, motion and easing follow MD3', () {
      final t = MfeDesignTokens.baseline();

      expect(
        [t.shapeNone, t.shapeExtraSmall, t.shapeSmall, t.shapeMedium, t.shapeLarge, t.shapeExtraLarge]
            .map((s) => s.value),
        [0, 4, 8, 12, 16, 28],
      );
      expect(t.shapeFull.value, greaterThanOrEqualTo(9999));
      expect(
        [t.elevationLevel0, t.elevationLevel1, t.elevationLevel2, t.elevationLevel3, t.elevationLevel4, t.elevationLevel5]
            .map((e) => e.value),
        [0, 1, 3, 6, 8, 12],
      );
      expect(t.motionShort1.duration, const Duration(milliseconds: 50));
      expect(t.motionMedium2.duration, const Duration(milliseconds: 300));
      expect(t.motionLong4.duration, const Duration(milliseconds: 600));
      expect(t.motionExtraLong4.duration, const Duration(milliseconds: 1000));
      expect(t.easingStandard.curve, const Cubic(0.2, 0, 0, 1));
      expect(t.easingEmphasizedDecelerate.curve, const Cubic(0.05, 0.7, 0.1, 1));
      expect(t.spacingXs.value, 4);
    });

    test('toThemeData builds a Material 3 theme from the tokens', () {
      final t = MfeDesignTokens.dark();
      final theme = t.toThemeData(fontFamily: 'Roboto');

      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, t.colorPrimary.color);
      expect(theme.colorScheme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, t.colorSurface.color);
      expect(theme.textTheme.titleLarge?.fontSize, t.typographyTitleLarge.style.fontSize);
      expect(theme.textTheme.titleLarge?.fontFamily, 'Roboto');
      expect(theme.extension<MfeDesignTokens>(), same(t));
    });
  });

  group('sealed hierarchies and resolve*', () {
    test('resolve* returns the token value', () {
      final t = MfeDesignTokens.baseline();

      expect(t.resolveColor(t.colorPrimary), t.colorPrimary.color);
      expect(t.resolveSpacing(t.spacingMd), 16);
      expect(t.resolveShape(t.shapeMedium), 12);
      expect(t.resolveTypography(t.typographyBodyLarge), t.typographyBodyLarge.style);
      expect(t.resolveElevation(t.elevationLevel2), 3);
      expect(t.resolveMotion(t.motionMedium1), const Duration(milliseconds: 250));
      expect(t.resolveEasing(t.easingStandard), const Cubic(0.2, 0, 0, 1));
    });

    test('token hierarchies support exhaustive switches (INV-03)', () {
      String describe(ElevationToken token) => switch (token) {
        ElevationLevel0() => '0',
        ElevationLevel1() => '1',
        ElevationLevel2() => '2',
        ElevationLevel3() => '3',
        ElevationLevel4() => '4',
        ElevationLevel5() => '5',
      };
      final t = MfeDesignTokens.baseline();

      expect(describe(t.elevationLevel3), '3');
      expect(t.colorPrimary, isA<ColorToken>());
      expect(t.easingStandard, isA<EasingToken>());
    });
  });

  group('copyWith and lerp', () {
    test('copyWith replaces only the given tokens', () {
      final t = MfeDesignTokens.baseline().copyWith(
        colorPrimary: const ColorPrimary(Color(0xFF000000)),
        spacingSm: const SpacingSm(10),
      );

      expect(t.colorPrimary.color, const Color(0xFF000000));
      expect(t.spacingSm.value, 10);
      expect(t.colorSurface, MfeDesignTokens.baseline().colorSurface);
    });

    test('lerp interpolates colors, numbers and durations; switches curves at 0.5', () {
      final a = MfeDesignTokens.baseline();
      final b = MfeDesignTokens.dark().copyWith(
        spacingMd: const SpacingMd(32),
        motionShort1: const MotionShort1(Duration(milliseconds: 150)),
        easingStandard: const EasingStandard(Curves.linear),
      );
      final mid = a.lerp(b, 0.5);

      expect(mid.colorSurface.color, Color.lerp(a.colorSurface.color, b.colorSurface.color, 0.5));
      expect(mid.spacingMd.value, 24);
      expect(mid.motionShort1.duration, const Duration(milliseconds: 100));
      expect(a.lerp(b, 0.4).easingStandard.curve, a.easingStandard.curve);
      expect(a.lerp(b, 0.6).easingStandard.curve, Curves.linear);
      expect(a.lerp(null, 0.5), same(a));
    });

    testWidgets('context.tokens resolves the theme extension', (tester) async {
      late MfeDesignTokens resolved;
      await tester.pumpWidget(
        MaterialApp(
          theme: MfeDesignTokens.dark().toThemeData(),
          home: Builder(
            builder: (context) {
              resolved = context.tokens;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(resolved.colorSurface, MfeDesignTokens.dark().colorSurface);
    });
  });

  group('fromRemoteJson', () {
    test('a seed (+ brightness, variant) generates every MD3 role', () {
      final remote = MfeDesignTokens.fromRemoteJson({
        'seed': '#FFD700',
        'brightness': 'dark',
        'variant': 'fidelity',
      });

      _expectMatchesFlutterScheme(
        remote,
        ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFD700),
          brightness: Brightness.dark,
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        ),
      );
    });

    test('md3.* keys and nested DTCG values are accepted', () {
      final remote = MfeDesignTokens.fromRemoteJson({
        'md3': {
          'seed': {r'$value': '#2E7D32'},
          'variant': {r'$value': 'neutral'},
        },
        'semantic': {
          'spacing': {
            'md': {r'$value': '20px'},
          },
        },
        'shapeLarge': 20,
      });

      expect(
        remote.colorPrimary,
        MfeDesignTokens.fromSeed(const Color(0xFF2E7D32), variant: DynamicSchemeVariant.neutral).colorPrimary,
      );
      expect(remote.spacingMd.value, 20);
      expect(remote.shapeLarge.value, 20);
    });

    test('without a seed, brightness selects baseline or dark', () {
      expect(MfeDesignTokens.fromRemoteJson(const {}).colorSurface, MfeDesignTokens.baseline().colorSurface);
      expect(
        MfeDesignTokens.fromRemoteJson(const {'brightness': 'dark'}).colorSurface,
        MfeDesignTokens.dark().colorSurface,
      );
    });

    test('parses typography, motion, easing and elevation overrides', () {
      final remote = MfeDesignTokens.fromRemoteJson({
        'semantic.typography.titleLarge': {'fontSize': '24px', 'fontWeight': 'bold'},
        'semantic.motion.medium1': '0.3s',
        'semantic.easing.standard': [0.4, 0, 0.2, 1],
        'semantic.elevation.level1': 2,
      });

      expect(remote.typographyTitleLarge.style.fontSize, 24);
      expect(remote.typographyTitleLarge.style.fontWeight, FontWeight.w700);
      expect(remote.motionMedium1.duration, const Duration(milliseconds: 300));
      // Cubic has no value equality; compare its control points.
      final curve = remote.easingStandard.curve as Cubic;
      expect([curve.a, curve.b, curve.c, curve.d], [0.4, 0, 0.2, 1]);
      expect(remote.elevationLevel1.value, 2);
    });

    test('ignores malformed values and keeps the base', () {
      final base = MfeDesignTokens.baseline();
      final remote = MfeDesignTokens.fromRemoteJson({
        'semantic.color.primary': 'not-a-color',
        'semantic.spacing.md': 'wide',
        'semantic.easing.standard': [1, 2],
        'semantic.motion.short1': 'soon',
      });

      expect(remote.colorPrimary, base.colorPrimary);
      expect(remote.spacingMd, base.spacingMd);
      expect(remote.easingStandard.curve, base.easingStandard.curve);
      expect(remote.motionShort1, base.motionShort1);
    });

    test('an overridden role without its on-role gets a contrasting on-color', () {
      final remote = MfeDesignTokens.fromRemoteJson({
        'semantic.color.primary': '#1E1E2E',
      });

      expect(remote.colorPrimary.color, const Color(0xFF1E1E2E));
      expect(_contrast(remote.colorOnPrimary.color, remote.colorPrimary.color), greaterThan(4.5));
      expect(remote.colorOnSurface, MfeDesignTokens.baseline().colorOnSurface);
    });

    test('an explicit on-role always wins', () {
      final remote = MfeDesignTokens.fromRemoteJson({
        'semantic.color.primary': '#1E1E2E',
        'semantic.color.onPrimary': '#FFD700',
      });

      expect(remote.colorOnPrimary.color, const Color(0xFFFFD700));
    });
  });
}
