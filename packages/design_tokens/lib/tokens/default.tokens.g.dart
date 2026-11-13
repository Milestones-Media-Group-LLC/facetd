// GENERATED CODE - DO NOT MODIFY BY HAND

import 'dart:ui' as ui;
import 'package:flutter/material.dart';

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

class MfeDesignTokens extends ThemeExtension<MfeDesignTokens> {
  final SurfaceBackground surfaceBackground;
  final SurfaceSurface surfaceSurface;
  final SurfacePrimary surfacePrimary;
  final SurfaceOnPrimary surfaceOnPrimary;
  final SurfaceTextPrimary surfaceTextPrimary;
  final SurfaceTextSecondary surfaceTextSecondary;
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

  const MfeDesignTokens({
    required this.surfaceBackground,
    required this.surfaceSurface,
    required this.surfacePrimary,
    required this.surfaceOnPrimary,
    required this.surfaceTextPrimary,
    required this.surfaceTextSecondary,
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

  factory MfeDesignTokens.baseline() {
    return const MfeDesignTokens(
      surfaceBackground: SurfaceBackground(Color(0xFFFFFFFF)),
      surfaceSurface: SurfaceSurface(Color(0xFFFFFFFF)),
      surfacePrimary: SurfacePrimary(Color(0xFF2196F3)),
      surfaceOnPrimary: SurfaceOnPrimary(Color(0xFF212121)),
      surfaceTextPrimary: SurfaceTextPrimary(Color(0xFF212121)),
      surfaceTextSecondary: SurfaceTextSecondary(Color(0xFF616161)),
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
  factory MfeDesignTokens.dark() {
    return const MfeDesignTokens(
      surfaceBackground: SurfaceBackground(Color(0xFF121212)),
      surfaceSurface: SurfaceSurface(Color(0xFF212121)),
      surfacePrimary: SurfacePrimary(Color(0xFF90CAF9)),
      surfaceOnPrimary: SurfaceOnPrimary(Color(0xFF212121)),
      surfaceTextPrimary: SurfaceTextPrimary(Color(0xFFFFFFFF)),
      surfaceTextSecondary: SurfaceTextSecondary(Color(0xFF9E9E9E)),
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

  factory MfeDesignTokens.fromRemoteJson(Map<String, dynamic> json) {
    final base = MfeDesignTokens.baseline();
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
      final family = map['fontFamily'];
      return fallback.copyWith(
        fontSize: map.containsKey('fontSize') ? parseDouble(map['fontSize'], fallback.fontSize ?? 14) : null,
        fontWeight: parseFontWeight(map['fontWeight']),
        height: heightRaw == null ? null : parseDouble(heightRaw, fallback.height ?? 1),
        letterSpacing: map.containsKey('letterSpacing') ? parseDouble(map['letterSpacing'], fallback.letterSpacing ?? 0) : null,
        fontFamily: family is String ? family : null,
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

    /// Whichever palette text color contrasts more with [background].
    Color contrastingOn(Color background) {
      final dark = base.surfaceTextPrimary.color;
      final light = base.surfaceBackground.color;
      double ratio(Color a, Color b) {
        final la = a.computeLuminance(), lb = b.computeLuminance();
        return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
      }
      return ratio(dark, background) >= ratio(light, background) ? dark : light;
    }

    final surfacePrimaryRemote = parseColor(findVal('semantic.surface.primary') ?? findVal('surfacePrimary'), base.surfacePrimary.color);

    return MfeDesignTokens(
      surfaceBackground: SurfaceBackground(parseColor(findVal('semantic.surface.background') ?? findVal('surfaceBackground'), base.surfaceBackground.color)),
      surfaceSurface: SurfaceSurface(parseColor(findVal('semantic.surface.surface') ?? findVal('surfaceSurface'), base.surfaceSurface.color)),
      surfacePrimary: SurfacePrimary(parseColor(findVal('semantic.surface.primary') ?? findVal('surfacePrimary'), base.surfacePrimary.color)),
      surfaceOnPrimary: SurfaceOnPrimary(parseColor(findVal('semantic.surface.onPrimary') ?? findVal('surfaceOnPrimary'), contrastingOn(surfacePrimaryRemote))),
      surfaceTextPrimary: SurfaceTextPrimary(parseColor(findVal('semantic.surface.text.primary') ?? findVal('surfaceTextPrimary'), base.surfaceTextPrimary.color)),
      surfaceTextSecondary: SurfaceTextSecondary(parseColor(findVal('semantic.surface.text.secondary') ?? findVal('surfaceTextSecondary'), base.surfaceTextSecondary.color)),
      spacingNone: SpacingNone(parseDouble(findVal('semantic.spacing.none') ?? findVal('spacingNone'), base.spacingNone.value)),
      spacingSm: SpacingSm(parseDouble(findVal('semantic.spacing.sm') ?? findVal('spacingSm'), base.spacingSm.value)),
      spacingMd: SpacingMd(parseDouble(findVal('semantic.spacing.md') ?? findVal('spacingMd'), base.spacingMd.value)),
      spacingLg: SpacingLg(parseDouble(findVal('semantic.spacing.lg') ?? findVal('spacingLg'), base.spacingLg.value)),
      spacingXl: SpacingXl(parseDouble(findVal('semantic.spacing.xl') ?? findVal('spacingXl'), base.spacingXl.value)),
      radiusSmall: RadiusSmall(parseDouble(findVal('semantic.radius.small') ?? findVal('radiusSmall'), base.radiusSmall.value)),
      radiusMedium: RadiusMedium(parseDouble(findVal('semantic.radius.medium') ?? findVal('radiusMedium'), base.radiusMedium.value)),
      radiusLarge: RadiusLarge(parseDouble(findVal('semantic.radius.large') ?? findVal('radiusLarge'), base.radiusLarge.value)),
      typographyHeadingLg: TypographyHeadingLg(parseTextStyle(findVal('semantic.typography.headingLg') ?? findVal('typographyHeadingLg'), base.typographyHeadingLg.style)),
      typographyHeadingMd: TypographyHeadingMd(parseTextStyle(findVal('semantic.typography.headingMd') ?? findVal('typographyHeadingMd'), base.typographyHeadingMd.style)),
      typographyBodyMd: TypographyBodyMd(parseTextStyle(findVal('semantic.typography.bodyMd') ?? findVal('typographyBodyMd'), base.typographyBodyMd.style)),
      typographyCaption: TypographyCaption(parseTextStyle(findVal('semantic.typography.caption') ?? findVal('typographyCaption'), base.typographyCaption.style)),
      elevationNone: ElevationNone(parseDouble(findVal('semantic.elevation.none') ?? findVal('elevationNone'), base.elevationNone.value)),
      elevationLow: ElevationLow(parseDouble(findVal('semantic.elevation.low') ?? findVal('elevationLow'), base.elevationLow.value)),
      elevationMedium: ElevationMedium(parseDouble(findVal('semantic.elevation.medium') ?? findVal('elevationMedium'), base.elevationMedium.value)),
      elevationHigh: ElevationHigh(parseDouble(findVal('semantic.elevation.high') ?? findVal('elevationHigh'), base.elevationHigh.value)),
      motionFast: MotionFast(parseDuration(findVal('semantic.motion.fast') ?? findVal('motionFast'), base.motionFast.duration)),
      motionNormal: MotionNormal(parseDuration(findVal('semantic.motion.normal') ?? findVal('motionNormal'), base.motionNormal.duration)),
      motionSlow: MotionSlow(parseDuration(findVal('semantic.motion.slow') ?? findVal('motionSlow'), base.motionSlow.duration)),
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
  MfeDesignTokens copyWith({
    SurfaceBackground? surfaceBackground,
    SurfaceSurface? surfaceSurface,
    SurfacePrimary? surfacePrimary,
    SurfaceOnPrimary? surfaceOnPrimary,
    SurfaceTextPrimary? surfaceTextPrimary,
    SurfaceTextSecondary? surfaceTextSecondary,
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
    return MfeDesignTokens(
      surfaceBackground: surfaceBackground ?? this.surfaceBackground,
      surfaceSurface: surfaceSurface ?? this.surfaceSurface,
      surfacePrimary: surfacePrimary ?? this.surfacePrimary,
      surfaceOnPrimary: surfaceOnPrimary ?? this.surfaceOnPrimary,
      surfaceTextPrimary: surfaceTextPrimary ?? this.surfaceTextPrimary,
      surfaceTextSecondary: surfaceTextSecondary ?? this.surfaceTextSecondary,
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
  MfeDesignTokens lerp(ThemeExtension<MfeDesignTokens>? other, double t) {
    if (other is! MfeDesignTokens) {
      return this;
    }
    return MfeDesignTokens(
      surfaceBackground: SurfaceBackground(Color.lerp(this.surfaceBackground.color, other.surfaceBackground.color, t)!),
      surfaceSurface: SurfaceSurface(Color.lerp(this.surfaceSurface.color, other.surfaceSurface.color, t)!),
      surfacePrimary: SurfacePrimary(Color.lerp(this.surfacePrimary.color, other.surfacePrimary.color, t)!),
      surfaceOnPrimary: SurfaceOnPrimary(Color.lerp(this.surfaceOnPrimary.color, other.surfaceOnPrimary.color, t)!),
      surfaceTextPrimary: SurfaceTextPrimary(Color.lerp(this.surfaceTextPrimary.color, other.surfaceTextPrimary.color, t)!),
      surfaceTextSecondary: SurfaceTextSecondary(Color.lerp(this.surfaceTextSecondary.color, other.surfaceTextSecondary.color, t)!),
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
}

extension MfeDesignTokensBuildContext on BuildContext {
  MfeDesignTokens get tokens =>
      Theme.of(this).extension<MfeDesignTokens>() ?? MfeDesignTokens.baseline();
}
