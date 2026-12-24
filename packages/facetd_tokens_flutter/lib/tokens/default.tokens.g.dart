// GENERATED CODE - DO NOT MODIFY BY HAND

import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';

sealed class SurfaceToken {
  final Color color;
  const SurfaceToken(this.color);
}

sealed class SpacingToken {
  final double value;
  const SpacingToken(this.value);
}

sealed class RadiusToken {
  final double value;
  const RadiusToken(this.value);
}

sealed class TypographyToken {
  final TextStyle style;
  const TypographyToken(this.style);
}

sealed class ElevationToken {
  final double value;
  const ElevationToken(this.value);
}

sealed class MotionToken {
  final Duration duration;
  const MotionToken(this.duration);
}

final class SurfaceBackground extends SurfaceToken {
  const SurfaceBackground(super.color);
}

final class SurfaceSurface extends SurfaceToken {
  const SurfaceSurface(super.color);
}

final class SurfacePrimary extends SurfaceToken {
  const SurfacePrimary(super.color);
}

final class SurfaceOnPrimary extends SurfaceToken {
  const SurfaceOnPrimary(super.color);
}

final class SurfaceTextPrimary extends SurfaceToken {
  const SurfaceTextPrimary(super.color);
}

final class SurfaceTextSecondary extends SurfaceToken {
  const SurfaceTextSecondary(super.color);
}

final class SurfaceError extends SurfaceToken {
  const SurfaceError(super.color);
}

final class SurfaceOnError extends SurfaceToken {
  const SurfaceOnError(super.color);
}

final class SurfaceBorder extends SurfaceToken {
  const SurfaceBorder(super.color);
}

final class SpacingNone extends SpacingToken {
  const SpacingNone(super.value);
}

final class SpacingSm extends SpacingToken {
  const SpacingSm(super.value);
}

final class SpacingMd extends SpacingToken {
  const SpacingMd(super.value);
}

final class SpacingLg extends SpacingToken {
  const SpacingLg(super.value);
}

final class SpacingXl extends SpacingToken {
  const SpacingXl(super.value);
}

final class RadiusSmall extends RadiusToken {
  const RadiusSmall(super.value);
}

final class RadiusMedium extends RadiusToken {
  const RadiusMedium(super.value);
}

final class RadiusLarge extends RadiusToken {
  const RadiusLarge(super.value);
}

final class TypographyHeadingLg extends TypographyToken {
  const TypographyHeadingLg(super.style);
}

final class TypographyHeadingMd extends TypographyToken {
  const TypographyHeadingMd(super.style);
}

final class TypographyBodyMd extends TypographyToken {
  const TypographyBodyMd(super.style);
}

final class TypographyCaption extends TypographyToken {
  const TypographyCaption(super.style);
}

final class ElevationNone extends ElevationToken {
  const ElevationNone(super.value);
}

final class ElevationLow extends ElevationToken {
  const ElevationLow(super.value);
}

final class ElevationMedium extends ElevationToken {
  const ElevationMedium(super.value);
}

final class ElevationHigh extends ElevationToken {
  const ElevationHigh(super.value);
}

final class MotionFast extends MotionToken {
  const MotionFast(super.duration);
}

final class MotionNormal extends MotionToken {
  const MotionNormal(super.duration);
}

final class MotionSlow extends MotionToken {
  const MotionSlow(super.duration);
}

class FacetdDesignTokens extends ThemeExtension<FacetdDesignTokens> {
  final SurfaceBackground surfaceBackground;
  final SurfaceSurface surfaceSurface;
  final SurfacePrimary surfacePrimary;
  final SurfaceOnPrimary surfaceOnPrimary;
  final SurfaceTextPrimary surfaceTextPrimary;
  final SurfaceTextSecondary surfaceTextSecondary;
  final SurfaceError surfaceError;
  final SurfaceOnError surfaceOnError;
  final SurfaceBorder surfaceBorder;
  final SpacingNone spacingNone;
  final SpacingSm spacingSm;
  final SpacingMd spacingMd;
  final SpacingLg spacingLg;
  final SpacingXl spacingXl;
  final RadiusSmall radiusSmall;
  final RadiusMedium radiusMedium;
  final RadiusLarge radiusLarge;
  final TypographyHeadingLg typographyHeadingLg;
  final TypographyHeadingMd typographyHeadingMd;
  final TypographyBodyMd typographyBodyMd;
  final TypographyCaption typographyCaption;
  final ElevationNone elevationNone;
  final ElevationLow elevationLow;
  final ElevationMedium elevationMedium;
  final ElevationHigh elevationHigh;
  final MotionFast motionFast;
  final MotionNormal motionNormal;
  final MotionSlow motionSlow;

  const FacetdDesignTokens({
    required this.surfaceBackground,
    required this.surfaceSurface,
    required this.surfacePrimary,
    required this.surfaceOnPrimary,
    required this.surfaceTextPrimary,
    required this.surfaceTextSecondary,
    required this.surfaceError,
    required this.surfaceOnError,
    required this.surfaceBorder,
    required this.spacingNone,
    required this.spacingSm,
    required this.spacingMd,
    required this.spacingLg,
    required this.spacingXl,
    required this.radiusSmall,
    required this.radiusMedium,
    required this.radiusLarge,
    required this.typographyHeadingLg,
    required this.typographyHeadingMd,
    required this.typographyBodyMd,
    required this.typographyCaption,
    required this.elevationNone,
    required this.elevationLow,
    required this.elevationMedium,
    required this.elevationHigh,
    required this.motionFast,
    required this.motionNormal,
    required this.motionSlow,
  });

  factory FacetdDesignTokens.baseline() {
    return const FacetdDesignTokens(
      surfaceBackground: SurfaceBackground(Color(0xFFFFFFFF)),
      surfaceSurface: SurfaceSurface(Color(0xFFFFFFFF)),
      surfacePrimary: SurfacePrimary(Color(0xFF1565C0)),
      surfaceOnPrimary: SurfaceOnPrimary(Color(0xFFFFFFFF)),
      surfaceTextPrimary: SurfaceTextPrimary(Color(0xFF212121)),
      surfaceTextSecondary: SurfaceTextSecondary(Color(0xFF616161)),
      surfaceError: SurfaceError(Color(0xFFC62828)),
      surfaceOnError: SurfaceOnError(Color(0xFFFFFFFF)),
      surfaceBorder: SurfaceBorder(Color(0xFF757575)),
      spacingNone: SpacingNone(0),
      spacingSm: SpacingSm(8),
      spacingMd: SpacingMd(16),
      spacingLg: SpacingLg(24),
      spacingXl: SpacingXl(32),
      radiusSmall: RadiusSmall(4),
      radiusMedium: RadiusMedium(8),
      radiusLarge: RadiusLarge(16),
      typographyHeadingLg: TypographyHeadingLg(TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.2)),
      typographyHeadingMd: TypographyHeadingMd(TextStyle(fontSize: 20, fontWeight: FontWeight.w500, height: 1.25)),
      typographyBodyMd: TypographyBodyMd(TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.5)),
      typographyCaption: TypographyCaption(TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.4)),
      elevationNone: ElevationNone(0),
      elevationLow: ElevationLow(2),
      elevationMedium: ElevationMedium(6),
      elevationHigh: ElevationHigh(12),
      motionFast: MotionFast(Duration(milliseconds: 100)),
      motionNormal: MotionNormal(Duration(milliseconds: 250)),
      motionSlow: MotionSlow(Duration(milliseconds: 400)),
    );
  }

  /// Baseline tokens with every `semantic.dark.*` override applied.
  factory FacetdDesignTokens.dark() {
    return const FacetdDesignTokens(
      surfaceBackground: SurfaceBackground(Color(0xFF121212)),
      surfaceSurface: SurfaceSurface(Color(0xFF212121)),
      surfacePrimary: SurfacePrimary(Color(0xFF90CAF9)),
      surfaceOnPrimary: SurfaceOnPrimary(Color(0xFF212121)),
      surfaceTextPrimary: SurfaceTextPrimary(Color(0xFFFFFFFF)),
      surfaceTextSecondary: SurfaceTextSecondary(Color(0xFF9E9E9E)),
      surfaceError: SurfaceError(Color(0xFFEF9A9A)),
      surfaceOnError: SurfaceOnError(Color(0xFF212121)),
      surfaceBorder: SurfaceBorder(Color(0xFF757575)),
      spacingNone: SpacingNone(0),
      spacingSm: SpacingSm(8),
      spacingMd: SpacingMd(16),
      spacingLg: SpacingLg(24),
      spacingXl: SpacingXl(32),
      radiusSmall: RadiusSmall(4),
      radiusMedium: RadiusMedium(8),
      radiusLarge: RadiusLarge(16),
      typographyHeadingLg: TypographyHeadingLg(TextStyle(fontSize: 28, fontWeight: FontWeight.w700, height: 1.2)),
      typographyHeadingMd: TypographyHeadingMd(TextStyle(fontSize: 20, fontWeight: FontWeight.w500, height: 1.25)),
      typographyBodyMd: TypographyBodyMd(TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.5)),
      typographyCaption: TypographyCaption(TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.4)),
      elevationNone: ElevationNone(0),
      elevationLow: ElevationLow(2),
      elevationMedium: ElevationMedium(6),
      elevationHigh: ElevationHigh(12),
      motionFast: MotionFast(Duration(milliseconds: 100)),
      motionNormal: MotionNormal(Duration(milliseconds: 250)),
      motionSlow: MotionSlow(Duration(milliseconds: 400)),
    );
  }

  factory FacetdDesignTokens.fromRemoteJson(
    Map<String, dynamic> json, {
    FacetdDesignTokens? base,
    bool parseDark = false,
    String? fontPackage,
  }) {
    final effectiveBase = base ?? (parseDark ? FacetdDesignTokens.dark() : FacetdDesignTokens.baseline());
    String? resolvedDocFontPackage = fontPackage;
    if (resolvedDocFontPackage == null) {
      final rootExt = json[r'$extensions'];
      if (rootExt is Map<Object?, Object?>) {
        final extMap = rootExt['facetd'] ?? rootExt['mfe'];
        if (extMap is Map<Object?, Object?>) {
          final rawPkg = extMap['fontPackage'];
          if (rawPkg is String && rawPkg.trim().isNotEmpty) {
            resolvedDocFontPackage = rawPkg.trim();
          }
        }
      }
    } else if (resolvedDocFontPackage.trim().isEmpty) {
      resolvedDocFontPackage = null;
    } else {
      resolvedDocFontPackage = resolvedDocFontPackage.trim();
    }
    Color parseColor(dynamic v, Color fallback) {
      if (v == null) return fallback;
      if (v is int) return Color(v);
      if (v is String && v.startsWith('#')) {
        var hex = v.substring(1);
        if (hex.length == 6) hex = 'FF$hex';
        final val = int.tryParse(hex, radix: 16);
        if (val != null) return Color(val);
      }
      return fallback;
    }

    double parseDouble(dynamic v, double fallback) {
      if (v == null) return fallback;
      if (v is num) return v.toDouble();
      if (v is String) {
        final s = v.endsWith('px') ? v.substring(0, v.length - 2) : v;
        final d = double.tryParse(s);
        if (d != null) return d;
      }
      return fallback;
    }

    Duration parseDuration(dynamic v, Duration fallback) {
      if (v == null) return fallback;
      if (v is num) return Duration(microseconds: (v * 1000).round());
      if (v is String) {
        final s = v.trim().toLowerCase();
        if (s.endsWith('ms')) {
          final d = double.tryParse(s.substring(0, s.length - 2));
          if (d != null) return Duration(microseconds: (d * 1000).round());
        } else if (s.endsWith('s')) {
          final d = double.tryParse(s.substring(0, s.length - 1));
          if (d != null) return Duration(microseconds: (d * 1000000).round());
        } else {
          final d = double.tryParse(s);
          if (d != null) return Duration(microseconds: (d * 1000).round());
        }
      }
      return fallback;
    }

    FontWeight? parseFontWeight(dynamic w) {
      if (w is num) {
        final index = (w / 100).round() - 1;
        if (index >= 0 && index < FontWeight.values.length) return FontWeight.values[index];
        return null;
      }
      if (w is String) {
        final s = w.trim().toLowerCase();
        const names = <String, int>{
          'thin': 100,
          'hairline': 100,
          'extralight': 200,
          'ultralight': 200,
          'light': 300,
          'normal': 400,
          'regular': 400,
          'book': 400,
          'medium': 500,
          'semibold': 600,
          'demibold': 600,
          'bold': 700,
          'extrabold': 800,
          'ultrabold': 800,
          'black': 900,
          'heavy': 900,
        };
        final named = names[s];
        if (named != null) return parseFontWeight(named);
        final n = num.tryParse(s.startsWith('w') ? s.substring(1) : s);
        if (n != null) return parseFontWeight(n);
      }
      return null;
    }

    TextStyle parseTextStyle(dynamic v, TextStyle fallback) {
      if (v is! Map<Object?, Object?>) return fallback;
      final map = <String, dynamic>{for (final e in v.entries) e.key.toString(): e.value};
      final heightRaw = map.containsKey('lineHeight') ? map['lineHeight'] : map['height'];
      final familyRaw = map['fontFamily'];
      String? parsedFamily;
      List<String>? parsedFallback;
      if (familyRaw is String && familyRaw.trim().isNotEmpty) {
        parsedFamily = familyRaw.trim();
      } else if (familyRaw is List<dynamic> && familyRaw.isNotEmpty) {
        final stack = <String>[
          for (final item in familyRaw)
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ];
        if (stack.isNotEmpty) {
          parsedFamily = stack.first;
          parsedFallback = stack.skip(1).toList();
        }
      }
      final extraFallbackRaw = map['fontFamilyFallback'];
      if (extraFallbackRaw is List<dynamic>) {
        final extra = <String>[
          for (final item in extraFallbackRaw)
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ];
        parsedFallback = <String>[...(parsedFallback ?? const <String>[]), ...extra];
      }
      var hasExplicitPkg = false;
      String? tokenPkg;
      final extRaw = map[r'$extensions'];
      if (extRaw is Map<Object?, Object?>) {
        final extMap = extRaw['facetd'] ?? extRaw['mfe'];
        if (extMap is Map<Object?, Object?> && extMap.containsKey('fontPackage')) {
          hasExplicitPkg = true;
          final p = extMap['fontPackage'];
          tokenPkg = (p is String && p.trim().isNotEmpty) ? p.trim() : null;
        }
      }
      if (map.containsKey('fontPackage')) {
        hasExplicitPkg = true;
        final p = map['fontPackage'];
        tokenPkg = (p is String && p.trim().isNotEmpty) ? p.trim() : null;
      }
      final resolvedPkg = hasExplicitPkg ? tokenPkg : resolvedDocFontPackage;
      final rawFamily = parsedFamily ?? fallback.fontFamily;
      final qualifiedFamily = (resolvedPkg != null && rawFamily != null && !rawFamily.startsWith('packages/'))
          ? 'packages/$resolvedPkg/$rawFamily'
          : parsedFamily;
      final effectiveSize = map.containsKey('fontSize') ? parseDouble(map['fontSize'], fallback.fontSize ?? 14) : fallback.fontSize;
      final effectiveWeight = parseFontWeight(map['fontWeight']) ?? fallback.fontWeight;
      final effectiveHeight = heightRaw == null ? fallback.height : parseDouble(heightRaw, fallback.height ?? 1);
      final effectiveLetterSpacing = map.containsKey('letterSpacing') ? parseDouble(map['letterSpacing'], fallback.letterSpacing ?? 0) : fallback.letterSpacing;
      final effectiveFallback = parsedFallback == null ? fallback.fontFamilyFallback : List<String>.unmodifiable(parsedFallback);
      return fallback.copyWith(
        fontSize: effectiveSize,
        fontWeight: effectiveWeight,
        height: effectiveHeight,
        letterSpacing: effectiveLetterSpacing,
        fontFamily: qualifiedFamily,
        fontFamilyFallback: effectiveFallback,
      );
    }

    dynamic findVal(String path) {
      if (json.containsKey(path)) return json[path];
      final parts = path.split('.');
      dynamic cur = json;
      for (final p in parts) {
        if (cur is Map<String, dynamic> && cur.containsKey(p)) {
          cur = cur[p];
        } else {
          return null;
        }
      }
      if (cur is Map<String, dynamic> && cur.containsKey(r'$value')) {
        return cur[r'$value'];
      }
      return cur;
    }

    dynamic lookupVal(String semanticKey, String fieldName) {
      if (parseDark && semanticKey.startsWith('semantic.')) {
        final darkKey = 'semantic.dark.${semanticKey.substring('semantic.'.length)}';
        final darkVal = findVal(darkKey);
        if (darkVal != null) return darkVal;
      }
      return findVal(semanticKey) ?? findVal(fieldName);
    }

    final resolvedTextPrimary = parseColor(
      lookupVal('semantic.surface.text.primary', 'surfaceTextPrimary'),
      effectiveBase.surfaceTextPrimary.color,
    );
    final resolvedBackground = parseColor(
      lookupVal('semantic.surface.background', 'surfaceBackground'),
      effectiveBase.surfaceBackground.color,
    );

    /// Whichever resolved palette text/surface color contrasts more with [background].
    Color contrastingOn(Color background) {
      double ratio(Color a, Color b) {
        final la = a.computeLuminance(), lb = b.computeLuminance();
        return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
      }
      return ratio(resolvedTextPrimary, background) >= ratio(resolvedBackground, background)
          ? resolvedTextPrimary
          : resolvedBackground;
    }

    final surfacePrimaryOverride = lookupVal('semantic.surface.primary', 'surfacePrimary');
    final surfacePrimaryRemote = parseColor(surfacePrimaryOverride, effectiveBase.surfacePrimary.color);
    final surfaceErrorOverride = lookupVal('semantic.surface.error', 'surfaceError');
    final surfaceErrorRemote = parseColor(surfaceErrorOverride, effectiveBase.surfaceError.color);

    return FacetdDesignTokens(
      surfaceBackground: SurfaceBackground(parseColor(lookupVal('semantic.surface.background', 'surfaceBackground'), effectiveBase.surfaceBackground.color)),
      surfaceSurface: SurfaceSurface(parseColor(lookupVal('semantic.surface.surface', 'surfaceSurface'), effectiveBase.surfaceSurface.color)),
      surfacePrimary: SurfacePrimary(parseColor(lookupVal('semantic.surface.primary', 'surfacePrimary'), effectiveBase.surfacePrimary.color)),
      surfaceOnPrimary: SurfaceOnPrimary(parseColor(lookupVal('semantic.surface.onPrimary', 'surfaceOnPrimary'), (surfacePrimaryOverride != null ? contrastingOn(surfacePrimaryRemote) : effectiveBase.surfaceOnPrimary.color))),
      surfaceTextPrimary: SurfaceTextPrimary(parseColor(lookupVal('semantic.surface.text.primary', 'surfaceTextPrimary'), effectiveBase.surfaceTextPrimary.color)),
      surfaceTextSecondary: SurfaceTextSecondary(parseColor(lookupVal('semantic.surface.text.secondary', 'surfaceTextSecondary'), effectiveBase.surfaceTextSecondary.color)),
      surfaceError: SurfaceError(parseColor(lookupVal('semantic.surface.error', 'surfaceError'), effectiveBase.surfaceError.color)),
      surfaceOnError: SurfaceOnError(parseColor(lookupVal('semantic.surface.onError', 'surfaceOnError'), (surfaceErrorOverride != null ? contrastingOn(surfaceErrorRemote) : effectiveBase.surfaceOnError.color))),
      surfaceBorder: SurfaceBorder(parseColor(lookupVal('semantic.surface.border', 'surfaceBorder'), effectiveBase.surfaceBorder.color)),
      spacingNone: SpacingNone(parseDouble(lookupVal('semantic.spacing.none', 'spacingNone'), effectiveBase.spacingNone.value)),
      spacingSm: SpacingSm(parseDouble(lookupVal('semantic.spacing.sm', 'spacingSm'), effectiveBase.spacingSm.value)),
      spacingMd: SpacingMd(parseDouble(lookupVal('semantic.spacing.md', 'spacingMd'), effectiveBase.spacingMd.value)),
      spacingLg: SpacingLg(parseDouble(lookupVal('semantic.spacing.lg', 'spacingLg'), effectiveBase.spacingLg.value)),
      spacingXl: SpacingXl(parseDouble(lookupVal('semantic.spacing.xl', 'spacingXl'), effectiveBase.spacingXl.value)),
      radiusSmall: RadiusSmall(parseDouble(lookupVal('semantic.radius.small', 'radiusSmall'), effectiveBase.radiusSmall.value)),
      radiusMedium: RadiusMedium(parseDouble(lookupVal('semantic.radius.medium', 'radiusMedium'), effectiveBase.radiusMedium.value)),
      radiusLarge: RadiusLarge(parseDouble(lookupVal('semantic.radius.large', 'radiusLarge'), effectiveBase.radiusLarge.value)),
      typographyHeadingLg: TypographyHeadingLg(parseTextStyle(lookupVal('semantic.typography.headingLg', 'typographyHeadingLg'), effectiveBase.typographyHeadingLg.style)),
      typographyHeadingMd: TypographyHeadingMd(parseTextStyle(lookupVal('semantic.typography.headingMd', 'typographyHeadingMd'), effectiveBase.typographyHeadingMd.style)),
      typographyBodyMd: TypographyBodyMd(parseTextStyle(lookupVal('semantic.typography.bodyMd', 'typographyBodyMd'), effectiveBase.typographyBodyMd.style)),
      typographyCaption: TypographyCaption(parseTextStyle(lookupVal('semantic.typography.caption', 'typographyCaption'), effectiveBase.typographyCaption.style)),
      elevationNone: ElevationNone(parseDouble(lookupVal('semantic.elevation.none', 'elevationNone'), effectiveBase.elevationNone.value)),
      elevationLow: ElevationLow(parseDouble(lookupVal('semantic.elevation.low', 'elevationLow'), effectiveBase.elevationLow.value)),
      elevationMedium: ElevationMedium(parseDouble(lookupVal('semantic.elevation.medium', 'elevationMedium'), effectiveBase.elevationMedium.value)),
      elevationHigh: ElevationHigh(parseDouble(lookupVal('semantic.elevation.high', 'elevationHigh'), effectiveBase.elevationHigh.value)),
      motionFast: MotionFast(parseDuration(lookupVal('semantic.motion.fast', 'motionFast'), effectiveBase.motionFast.duration)),
      motionNormal: MotionNormal(parseDuration(lookupVal('semantic.motion.normal', 'motionNormal'), effectiveBase.motionNormal.duration)),
      motionSlow: MotionSlow(parseDuration(lookupVal('semantic.motion.slow', 'motionSlow'), effectiveBase.motionSlow.duration)),
    );
  }

  Color resolveSurface(SurfaceToken token) {
    return switch (token) {
      SurfaceBackground() => surfaceBackground.color,
      SurfaceSurface() => surfaceSurface.color,
      SurfacePrimary() => surfacePrimary.color,
      SurfaceOnPrimary() => surfaceOnPrimary.color,
      SurfaceTextPrimary() => surfaceTextPrimary.color,
      SurfaceTextSecondary() => surfaceTextSecondary.color,
      SurfaceError() => surfaceError.color,
      SurfaceOnError() => surfaceOnError.color,
      SurfaceBorder() => surfaceBorder.color,
    };
  }

  double resolveSpacing(SpacingToken token) {
    return switch (token) {
      SpacingNone() => spacingNone.value,
      SpacingSm() => spacingSm.value,
      SpacingMd() => spacingMd.value,
      SpacingLg() => spacingLg.value,
      SpacingXl() => spacingXl.value,
    };
  }

  double resolveRadius(RadiusToken token) {
    return switch (token) {
      RadiusSmall() => radiusSmall.value,
      RadiusMedium() => radiusMedium.value,
      RadiusLarge() => radiusLarge.value,
    };
  }

  TextStyle resolveTypography(TypographyToken token) {
    return switch (token) {
      TypographyHeadingLg() => typographyHeadingLg.style,
      TypographyHeadingMd() => typographyHeadingMd.style,
      TypographyBodyMd() => typographyBodyMd.style,
      TypographyCaption() => typographyCaption.style,
    };
  }

  double resolveElevation(ElevationToken token) {
    return switch (token) {
      ElevationNone() => elevationNone.value,
      ElevationLow() => elevationLow.value,
      ElevationMedium() => elevationMedium.value,
      ElevationHigh() => elevationHigh.value,
    };
  }

  Duration resolveMotion(MotionToken token) {
    return switch (token) {
      MotionFast() => motionFast.duration,
      MotionNormal() => motionNormal.duration,
      MotionSlow() => motionSlow.duration,
    };
  }

  @override
  FacetdDesignTokens copyWith({
    SurfaceBackground? surfaceBackground,
    SurfaceSurface? surfaceSurface,
    SurfacePrimary? surfacePrimary,
    SurfaceOnPrimary? surfaceOnPrimary,
    SurfaceTextPrimary? surfaceTextPrimary,
    SurfaceTextSecondary? surfaceTextSecondary,
    SurfaceError? surfaceError,
    SurfaceOnError? surfaceOnError,
    SurfaceBorder? surfaceBorder,
    SpacingNone? spacingNone,
    SpacingSm? spacingSm,
    SpacingMd? spacingMd,
    SpacingLg? spacingLg,
    SpacingXl? spacingXl,
    RadiusSmall? radiusSmall,
    RadiusMedium? radiusMedium,
    RadiusLarge? radiusLarge,
    TypographyHeadingLg? typographyHeadingLg,
    TypographyHeadingMd? typographyHeadingMd,
    TypographyBodyMd? typographyBodyMd,
    TypographyCaption? typographyCaption,
    ElevationNone? elevationNone,
    ElevationLow? elevationLow,
    ElevationMedium? elevationMedium,
    ElevationHigh? elevationHigh,
    MotionFast? motionFast,
    MotionNormal? motionNormal,
    MotionSlow? motionSlow,
  }) {
    return FacetdDesignTokens(
      surfaceBackground: surfaceBackground ?? this.surfaceBackground,
      surfaceSurface: surfaceSurface ?? this.surfaceSurface,
      surfacePrimary: surfacePrimary ?? this.surfacePrimary,
      surfaceOnPrimary: surfaceOnPrimary ?? this.surfaceOnPrimary,
      surfaceTextPrimary: surfaceTextPrimary ?? this.surfaceTextPrimary,
      surfaceTextSecondary: surfaceTextSecondary ?? this.surfaceTextSecondary,
      surfaceError: surfaceError ?? this.surfaceError,
      surfaceOnError: surfaceOnError ?? this.surfaceOnError,
      surfaceBorder: surfaceBorder ?? this.surfaceBorder,
      spacingNone: spacingNone ?? this.spacingNone,
      spacingSm: spacingSm ?? this.spacingSm,
      spacingMd: spacingMd ?? this.spacingMd,
      spacingLg: spacingLg ?? this.spacingLg,
      spacingXl: spacingXl ?? this.spacingXl,
      radiusSmall: radiusSmall ?? this.radiusSmall,
      radiusMedium: radiusMedium ?? this.radiusMedium,
      radiusLarge: radiusLarge ?? this.radiusLarge,
      typographyHeadingLg: typographyHeadingLg ?? this.typographyHeadingLg,
      typographyHeadingMd: typographyHeadingMd ?? this.typographyHeadingMd,
      typographyBodyMd: typographyBodyMd ?? this.typographyBodyMd,
      typographyCaption: typographyCaption ?? this.typographyCaption,
      elevationNone: elevationNone ?? this.elevationNone,
      elevationLow: elevationLow ?? this.elevationLow,
      elevationMedium: elevationMedium ?? this.elevationMedium,
      elevationHigh: elevationHigh ?? this.elevationHigh,
      motionFast: motionFast ?? this.motionFast,
      motionNormal: motionNormal ?? this.motionNormal,
      motionSlow: motionSlow ?? this.motionSlow,
    );
  }

  @override
  FacetdDesignTokens lerp(ThemeExtension<FacetdDesignTokens>? other, double t) {
    if (other is! FacetdDesignTokens) {
      return this;
    }
    return FacetdDesignTokens(
      surfaceBackground: SurfaceBackground(Color.lerp(this.surfaceBackground.color, other.surfaceBackground.color, t)!),
      surfaceSurface: SurfaceSurface(Color.lerp(this.surfaceSurface.color, other.surfaceSurface.color, t)!),
      surfacePrimary: SurfacePrimary(Color.lerp(this.surfacePrimary.color, other.surfacePrimary.color, t)!),
      surfaceOnPrimary: SurfaceOnPrimary(Color.lerp(this.surfaceOnPrimary.color, other.surfaceOnPrimary.color, t)!),
      surfaceTextPrimary: SurfaceTextPrimary(Color.lerp(this.surfaceTextPrimary.color, other.surfaceTextPrimary.color, t)!),
      surfaceTextSecondary: SurfaceTextSecondary(Color.lerp(this.surfaceTextSecondary.color, other.surfaceTextSecondary.color, t)!),
      surfaceError: SurfaceError(Color.lerp(this.surfaceError.color, other.surfaceError.color, t)!),
      surfaceOnError: SurfaceOnError(Color.lerp(this.surfaceOnError.color, other.surfaceOnError.color, t)!),
      surfaceBorder: SurfaceBorder(Color.lerp(this.surfaceBorder.color, other.surfaceBorder.color, t)!),
      spacingNone: SpacingNone(ui.lerpDouble(this.spacingNone.value, other.spacingNone.value, t)!),
      spacingSm: SpacingSm(ui.lerpDouble(this.spacingSm.value, other.spacingSm.value, t)!),
      spacingMd: SpacingMd(ui.lerpDouble(this.spacingMd.value, other.spacingMd.value, t)!),
      spacingLg: SpacingLg(ui.lerpDouble(this.spacingLg.value, other.spacingLg.value, t)!),
      spacingXl: SpacingXl(ui.lerpDouble(this.spacingXl.value, other.spacingXl.value, t)!),
      radiusSmall: RadiusSmall(ui.lerpDouble(this.radiusSmall.value, other.radiusSmall.value, t)!),
      radiusMedium: RadiusMedium(ui.lerpDouble(this.radiusMedium.value, other.radiusMedium.value, t)!),
      radiusLarge: RadiusLarge(ui.lerpDouble(this.radiusLarge.value, other.radiusLarge.value, t)!),
      typographyHeadingLg: TypographyHeadingLg(TextStyle.lerp(this.typographyHeadingLg.style, other.typographyHeadingLg.style, t)!),
      typographyHeadingMd: TypographyHeadingMd(TextStyle.lerp(this.typographyHeadingMd.style, other.typographyHeadingMd.style, t)!),
      typographyBodyMd: TypographyBodyMd(TextStyle.lerp(this.typographyBodyMd.style, other.typographyBodyMd.style, t)!),
      typographyCaption: TypographyCaption(TextStyle.lerp(this.typographyCaption.style, other.typographyCaption.style, t)!),
      elevationNone: ElevationNone(ui.lerpDouble(this.elevationNone.value, other.elevationNone.value, t)!),
      elevationLow: ElevationLow(ui.lerpDouble(this.elevationLow.value, other.elevationLow.value, t)!),
      elevationMedium: ElevationMedium(ui.lerpDouble(this.elevationMedium.value, other.elevationMedium.value, t)!),
      elevationHigh: ElevationHigh(ui.lerpDouble(this.elevationHigh.value, other.elevationHigh.value, t)!),
      motionFast: MotionFast(Duration(microseconds: ui.lerpDouble(this.motionFast.duration.inMicroseconds, other.motionFast.duration.inMicroseconds, t)!.round())),
      motionNormal: MotionNormal(Duration(microseconds: ui.lerpDouble(this.motionNormal.duration.inMicroseconds, other.motionNormal.duration.inMicroseconds, t)!.round())),
      motionSlow: MotionSlow(Duration(microseconds: ui.lerpDouble(this.motionSlow.duration.inMicroseconds, other.motionSlow.duration.inMicroseconds, t)!.round())),
    );
  }

  /// Builds a Material 3 [ThemeData] derived strictly from these semantic tokens.
  ThemeData toThemeData({Brightness brightness = Brightness.light}) {
    final primary = resolveSurface(surfacePrimary);
    final onPrimary = resolveSurface(surfaceOnPrimary);
    final background = resolveSurface(surfaceBackground);
    final surface = resolveSurface(surfaceSurface);
    final ink = resolveSurface(surfaceTextPrimary);
    final muted = resolveSurface(surfaceTextSecondary);
    final error = resolveSurface(surfaceError);
    final onError = resolveSurface(surfaceOnError);
    final border = resolveSurface(surfaceBorder);
    final radius = resolveRadius(radiusMedium);
    final display = resolveTypography(typographyHeadingLg);
    final title = resolveTypography(typographyHeadingMd);
    final body = resolveTypography(typographyBodyMd);
    final caption = resolveTypography(typographyCaption);
    final buttonText = body.copyWith(fontWeight: FontWeight.w500);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: onPrimary,
        secondary: primary,
        onSecondary: onPrimary,
        error: error,
        onError: onError,
        surface: background,
        surfaceContainerHighest: surface,
        onSurface: ink,
        onSurfaceVariant: muted,
        outline: border,
      ),
      scaffoldBackgroundColor: background,
      dividerColor: border,
      textTheme: TextTheme(
        displayLarge: display.copyWith(color: ink),
        displayMedium: title.copyWith(color: ink),
        displaySmall: title.copyWith(color: ink),
        headlineLarge: display.copyWith(color: ink),
        headlineMedium: title.copyWith(color: ink),
        headlineSmall: title.copyWith(color: ink),
        titleLarge: title.copyWith(color: ink),
        titleMedium: body.copyWith(fontWeight: FontWeight.w600, color: ink),
        titleSmall: caption.copyWith(fontWeight: FontWeight.w600, color: ink),
        bodyLarge: body.copyWith(color: ink),
        bodyMedium: body.copyWith(color: ink),
        bodySmall: caption.copyWith(color: muted),
        labelLarge: buttonText.copyWith(color: ink),
        labelMedium: caption.copyWith(color: ink),
        labelSmall: caption.copyWith(color: muted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: ink,
        titleTextStyle: title.copyWith(color: ink),
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(64, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: border),
          minimumSize: const Size(64, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(64, 48),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStatePropertyAll<TextStyle>(
          caption.copyWith(color: ink),
        ),
      ),
      extensions: <ThemeExtension<dynamic>>[this],
    );
  }
}

extension FacetdDesignTokensBuildContext on BuildContext {
  FacetdDesignTokens get tokens =>
      Theme.of(this).extension<FacetdDesignTokens>() ?? FacetdDesignTokens.baseline();
}
