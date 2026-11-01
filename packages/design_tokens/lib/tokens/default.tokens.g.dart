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

final class SurfaceBackground extends SurfaceToken {
  const SurfaceBackground(super.color);
}

final class SurfaceSurface extends SurfaceToken {
  const SurfaceSurface(super.color);
}

final class SurfacePrimary extends SurfaceToken {
  const SurfacePrimary(super.color);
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

class MfeDesignTokens extends ThemeExtension<MfeDesignTokens> {
  final SurfaceBackground surfaceBackground;
  final SurfaceSurface surfaceSurface;
  final SurfacePrimary surfacePrimary;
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

  const MfeDesignTokens({
    required this.surfaceBackground,
    required this.surfaceSurface,
    required this.surfacePrimary,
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
  });

  factory MfeDesignTokens.baseline() {
    return const MfeDesignTokens(
      surfaceBackground: SurfaceBackground(Color(0xFFFFFFFF)),
      surfaceSurface: SurfaceSurface(Color(0xFFFFFFFF)),
      surfacePrimary: SurfacePrimary(Color(0xFF2196F3)),
      surfaceTextPrimary: SurfaceTextPrimary(Color(0xFF212121)),
      surfaceTextSecondary: SurfaceTextSecondary(Color(0xFF9E9E9E)),
      spacingNone: SpacingNone(0),
      spacingSm: SpacingSm(8),
      spacingMd: SpacingMd(16),
      spacingLg: SpacingLg(24),
      spacingXl: SpacingXl(32),
      radiusSmall: RadiusSmall(4),
      radiusMedium: RadiusMedium(8),
      radiusLarge: RadiusLarge(16),
    );
  }

  @override
  MfeDesignTokens copyWith({
    SurfaceBackground? surfaceBackground,
    SurfaceSurface? surfaceSurface,
    SurfacePrimary? surfacePrimary,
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
  }) {
    return MfeDesignTokens(
      surfaceBackground: surfaceBackground ?? this.surfaceBackground,
      surfaceSurface: surfaceSurface ?? this.surfaceSurface,
      surfacePrimary: surfacePrimary ?? this.surfacePrimary,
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
    );
  }
}
