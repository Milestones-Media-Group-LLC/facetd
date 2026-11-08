// GENERATED CODE - DO NOT MODIFY BY HAND

import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:material_color_utilities/material_color_utilities.dart' as mcu;

sealed class ColorToken {
  final Color color;
  const ColorToken(this.color);

  /// Value equality: same token (runtime type) with the same value.
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is ColorToken &&
      other.color == color;

  @override
  int get hashCode => Object.hash(runtimeType, color);
}

sealed class SpacingToken {
  final double value;
  const SpacingToken(this.value);

  /// Value equality: same token (runtime type) with the same value.
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is SpacingToken &&
      other.value == value;

  @override
  int get hashCode => Object.hash(runtimeType, value);
}

sealed class ShapeToken {
  final double value;
  const ShapeToken(this.value);

  /// Value equality: same token (runtime type) with the same value.
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is ShapeToken &&
      other.value == value;

  @override
  int get hashCode => Object.hash(runtimeType, value);
}

sealed class TypographyToken {
  final TextStyle style;
  const TypographyToken(this.style);

  /// Value equality: same token (runtime type) with the same value.
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is TypographyToken &&
      other.style == style;

  @override
  int get hashCode => Object.hash(runtimeType, style);
}

sealed class ElevationToken {
  final double value;
  const ElevationToken(this.value);

  /// Value equality: same token (runtime type) with the same value.
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is ElevationToken &&
      other.value == value;

  @override
  int get hashCode => Object.hash(runtimeType, value);
}

sealed class MotionToken {
  final Duration duration;
  const MotionToken(this.duration);

  /// Value equality: same token (runtime type) with the same value.
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is MotionToken &&
      other.duration == duration;

  @override
  int get hashCode => Object.hash(runtimeType, duration);
}

sealed class EasingToken {
  final Curve curve;
  const EasingToken(this.curve);

  /// Value equality: same token (runtime type) with the same value.
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is EasingToken &&
      other.curve == curve;

  @override
  int get hashCode => Object.hash(runtimeType, curve);
}

final class ColorPrimary extends ColorToken {
  const ColorPrimary(super.color);
}

final class ColorOnPrimary extends ColorToken {
  const ColorOnPrimary(super.color);
}

final class ColorPrimaryContainer extends ColorToken {
  const ColorPrimaryContainer(super.color);
}

final class ColorOnPrimaryContainer extends ColorToken {
  const ColorOnPrimaryContainer(super.color);
}

final class ColorPrimaryFixed extends ColorToken {
  const ColorPrimaryFixed(super.color);
}

final class ColorPrimaryFixedDim extends ColorToken {
  const ColorPrimaryFixedDim(super.color);
}

final class ColorOnPrimaryFixed extends ColorToken {
  const ColorOnPrimaryFixed(super.color);
}

final class ColorOnPrimaryFixedVariant extends ColorToken {
  const ColorOnPrimaryFixedVariant(super.color);
}

final class ColorSecondary extends ColorToken {
  const ColorSecondary(super.color);
}

final class ColorOnSecondary extends ColorToken {
  const ColorOnSecondary(super.color);
}

final class ColorSecondaryContainer extends ColorToken {
  const ColorSecondaryContainer(super.color);
}

final class ColorOnSecondaryContainer extends ColorToken {
  const ColorOnSecondaryContainer(super.color);
}

final class ColorSecondaryFixed extends ColorToken {
  const ColorSecondaryFixed(super.color);
}

final class ColorSecondaryFixedDim extends ColorToken {
  const ColorSecondaryFixedDim(super.color);
}

final class ColorOnSecondaryFixed extends ColorToken {
  const ColorOnSecondaryFixed(super.color);
}

final class ColorOnSecondaryFixedVariant extends ColorToken {
  const ColorOnSecondaryFixedVariant(super.color);
}

final class ColorTertiary extends ColorToken {
  const ColorTertiary(super.color);
}

final class ColorOnTertiary extends ColorToken {
  const ColorOnTertiary(super.color);
}

final class ColorTertiaryContainer extends ColorToken {
  const ColorTertiaryContainer(super.color);
}

final class ColorOnTertiaryContainer extends ColorToken {
  const ColorOnTertiaryContainer(super.color);
}

final class ColorTertiaryFixed extends ColorToken {
  const ColorTertiaryFixed(super.color);
}

final class ColorTertiaryFixedDim extends ColorToken {
  const ColorTertiaryFixedDim(super.color);
}

final class ColorOnTertiaryFixed extends ColorToken {
  const ColorOnTertiaryFixed(super.color);
}

final class ColorOnTertiaryFixedVariant extends ColorToken {
  const ColorOnTertiaryFixedVariant(super.color);
}

final class ColorError extends ColorToken {
  const ColorError(super.color);
}

final class ColorOnError extends ColorToken {
  const ColorOnError(super.color);
}

final class ColorErrorContainer extends ColorToken {
  const ColorErrorContainer(super.color);
}

final class ColorOnErrorContainer extends ColorToken {
  const ColorOnErrorContainer(super.color);
}

final class ColorSurface extends ColorToken {
  const ColorSurface(super.color);
}

final class ColorOnSurface extends ColorToken {
  const ColorOnSurface(super.color);
}

final class ColorSurfaceDim extends ColorToken {
  const ColorSurfaceDim(super.color);
}

final class ColorSurfaceBright extends ColorToken {
  const ColorSurfaceBright(super.color);
}

final class ColorSurfaceContainerLowest extends ColorToken {
  const ColorSurfaceContainerLowest(super.color);
}

final class ColorSurfaceContainerLow extends ColorToken {
  const ColorSurfaceContainerLow(super.color);
}

final class ColorSurfaceContainer extends ColorToken {
  const ColorSurfaceContainer(super.color);
}

final class ColorSurfaceContainerHigh extends ColorToken {
  const ColorSurfaceContainerHigh(super.color);
}

final class ColorSurfaceContainerHighest extends ColorToken {
  const ColorSurfaceContainerHighest(super.color);
}

final class ColorOnSurfaceVariant extends ColorToken {
  const ColorOnSurfaceVariant(super.color);
}

final class ColorOutline extends ColorToken {
  const ColorOutline(super.color);
}

final class ColorOutlineVariant extends ColorToken {
  const ColorOutlineVariant(super.color);
}

final class ColorShadow extends ColorToken {
  const ColorShadow(super.color);
}

final class ColorScrim extends ColorToken {
  const ColorScrim(super.color);
}

final class ColorInverseSurface extends ColorToken {
  const ColorInverseSurface(super.color);
}

final class ColorOnInverseSurface extends ColorToken {
  const ColorOnInverseSurface(super.color);
}

final class ColorInversePrimary extends ColorToken {
  const ColorInversePrimary(super.color);
}

final class ColorSurfaceTint extends ColorToken {
  const ColorSurfaceTint(super.color);
}

final class SpacingNone extends SpacingToken {
  const SpacingNone(super.value);
}

final class SpacingXs extends SpacingToken {
  const SpacingXs(super.value);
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

final class ShapeNone extends ShapeToken {
  const ShapeNone(super.value);
}

final class ShapeExtraSmall extends ShapeToken {
  const ShapeExtraSmall(super.value);
}

final class ShapeSmall extends ShapeToken {
  const ShapeSmall(super.value);
}

final class ShapeMedium extends ShapeToken {
  const ShapeMedium(super.value);
}

final class ShapeLarge extends ShapeToken {
  const ShapeLarge(super.value);
}

final class ShapeExtraLarge extends ShapeToken {
  const ShapeExtraLarge(super.value);
}

final class ShapeFull extends ShapeToken {
  const ShapeFull(super.value);
}

final class TypographyDisplayLarge extends TypographyToken {
  const TypographyDisplayLarge(super.style);
}

final class TypographyDisplayMedium extends TypographyToken {
  const TypographyDisplayMedium(super.style);
}

final class TypographyDisplaySmall extends TypographyToken {
  const TypographyDisplaySmall(super.style);
}

final class TypographyHeadlineLarge extends TypographyToken {
  const TypographyHeadlineLarge(super.style);
}

final class TypographyHeadlineMedium extends TypographyToken {
  const TypographyHeadlineMedium(super.style);
}

final class TypographyHeadlineSmall extends TypographyToken {
  const TypographyHeadlineSmall(super.style);
}

final class TypographyTitleLarge extends TypographyToken {
  const TypographyTitleLarge(super.style);
}

final class TypographyTitleMedium extends TypographyToken {
  const TypographyTitleMedium(super.style);
}

final class TypographyTitleSmall extends TypographyToken {
  const TypographyTitleSmall(super.style);
}

final class TypographyBodyLarge extends TypographyToken {
  const TypographyBodyLarge(super.style);
}

final class TypographyBodyMedium extends TypographyToken {
  const TypographyBodyMedium(super.style);
}

final class TypographyBodySmall extends TypographyToken {
  const TypographyBodySmall(super.style);
}

final class TypographyLabelLarge extends TypographyToken {
  const TypographyLabelLarge(super.style);
}

final class TypographyLabelMedium extends TypographyToken {
  const TypographyLabelMedium(super.style);
}

final class TypographyLabelSmall extends TypographyToken {
  const TypographyLabelSmall(super.style);
}

final class ElevationLevel0 extends ElevationToken {
  const ElevationLevel0(super.value);
}

final class ElevationLevel1 extends ElevationToken {
  const ElevationLevel1(super.value);
}

final class ElevationLevel2 extends ElevationToken {
  const ElevationLevel2(super.value);
}

final class ElevationLevel3 extends ElevationToken {
  const ElevationLevel3(super.value);
}

final class ElevationLevel4 extends ElevationToken {
  const ElevationLevel4(super.value);
}

final class ElevationLevel5 extends ElevationToken {
  const ElevationLevel5(super.value);
}

final class MotionShort1 extends MotionToken {
  const MotionShort1(super.duration);
}

final class MotionShort2 extends MotionToken {
  const MotionShort2(super.duration);
}

final class MotionShort3 extends MotionToken {
  const MotionShort3(super.duration);
}

final class MotionShort4 extends MotionToken {
  const MotionShort4(super.duration);
}

final class MotionMedium1 extends MotionToken {
  const MotionMedium1(super.duration);
}

final class MotionMedium2 extends MotionToken {
  const MotionMedium2(super.duration);
}

final class MotionMedium3 extends MotionToken {
  const MotionMedium3(super.duration);
}

final class MotionMedium4 extends MotionToken {
  const MotionMedium4(super.duration);
}

final class MotionLong1 extends MotionToken {
  const MotionLong1(super.duration);
}

final class MotionLong2 extends MotionToken {
  const MotionLong2(super.duration);
}

final class MotionLong3 extends MotionToken {
  const MotionLong3(super.duration);
}

final class MotionLong4 extends MotionToken {
  const MotionLong4(super.duration);
}

final class MotionExtraLong1 extends MotionToken {
  const MotionExtraLong1(super.duration);
}

final class MotionExtraLong2 extends MotionToken {
  const MotionExtraLong2(super.duration);
}

final class MotionExtraLong3 extends MotionToken {
  const MotionExtraLong3(super.duration);
}

final class MotionExtraLong4 extends MotionToken {
  const MotionExtraLong4(super.duration);
}

final class EasingStandard extends EasingToken {
  const EasingStandard(super.curve);
}

final class EasingStandardAccelerate extends EasingToken {
  const EasingStandardAccelerate(super.curve);
}

final class EasingStandardDecelerate extends EasingToken {
  const EasingStandardDecelerate(super.curve);
}

final class EasingEmphasizedAccelerate extends EasingToken {
  const EasingEmphasizedAccelerate(super.curve);
}

final class EasingEmphasizedDecelerate extends EasingToken {
  const EasingEmphasizedDecelerate(super.curve);
}

/// Material Design 3 tokens: color roles generated from [seedColor]
/// ([defaultVariant]) plus the MD3 type, shape, elevation and motion scales.
class MfeDesignTokens extends ThemeExtension<MfeDesignTokens> {
  /// The `md3.seed` every generated color role derives from.
  static const Color seedColor = Color(0xFF2196F3);
  static const DynamicSchemeVariant defaultVariant = DynamicSchemeVariant.tonalSpot;
  static const double defaultContrastLevel = 0.0;

  final ColorPrimary colorPrimary;
  final ColorOnPrimary colorOnPrimary;
  final ColorPrimaryContainer colorPrimaryContainer;
  final ColorOnPrimaryContainer colorOnPrimaryContainer;
  final ColorPrimaryFixed colorPrimaryFixed;
  final ColorPrimaryFixedDim colorPrimaryFixedDim;
  final ColorOnPrimaryFixed colorOnPrimaryFixed;
  final ColorOnPrimaryFixedVariant colorOnPrimaryFixedVariant;
  final ColorSecondary colorSecondary;
  final ColorOnSecondary colorOnSecondary;
  final ColorSecondaryContainer colorSecondaryContainer;
  final ColorOnSecondaryContainer colorOnSecondaryContainer;
  final ColorSecondaryFixed colorSecondaryFixed;
  final ColorSecondaryFixedDim colorSecondaryFixedDim;
  final ColorOnSecondaryFixed colorOnSecondaryFixed;
  final ColorOnSecondaryFixedVariant colorOnSecondaryFixedVariant;
  final ColorTertiary colorTertiary;
  final ColorOnTertiary colorOnTertiary;
  final ColorTertiaryContainer colorTertiaryContainer;
  final ColorOnTertiaryContainer colorOnTertiaryContainer;
  final ColorTertiaryFixed colorTertiaryFixed;
  final ColorTertiaryFixedDim colorTertiaryFixedDim;
  final ColorOnTertiaryFixed colorOnTertiaryFixed;
  final ColorOnTertiaryFixedVariant colorOnTertiaryFixedVariant;
  final ColorError colorError;
  final ColorOnError colorOnError;
  final ColorErrorContainer colorErrorContainer;
  final ColorOnErrorContainer colorOnErrorContainer;
  final ColorSurface colorSurface;
  final ColorOnSurface colorOnSurface;
  final ColorSurfaceDim colorSurfaceDim;
  final ColorSurfaceBright colorSurfaceBright;
  final ColorSurfaceContainerLowest colorSurfaceContainerLowest;
  final ColorSurfaceContainerLow colorSurfaceContainerLow;
  final ColorSurfaceContainer colorSurfaceContainer;
  final ColorSurfaceContainerHigh colorSurfaceContainerHigh;
  final ColorSurfaceContainerHighest colorSurfaceContainerHighest;
  final ColorOnSurfaceVariant colorOnSurfaceVariant;
  final ColorOutline colorOutline;
  final ColorOutlineVariant colorOutlineVariant;
  final ColorShadow colorShadow;
  final ColorScrim colorScrim;
  final ColorInverseSurface colorInverseSurface;
  final ColorOnInverseSurface colorOnInverseSurface;
  final ColorInversePrimary colorInversePrimary;
  final ColorSurfaceTint colorSurfaceTint;
  final SpacingNone spacingNone;
  final SpacingXs spacingXs;
  final SpacingSm spacingSm;
  final SpacingMd spacingMd;
  final SpacingLg spacingLg;
  final SpacingXl spacingXl;
  final ShapeNone shapeNone;
  final ShapeExtraSmall shapeExtraSmall;
  final ShapeSmall shapeSmall;
  final ShapeMedium shapeMedium;
  final ShapeLarge shapeLarge;
  final ShapeExtraLarge shapeExtraLarge;
  final ShapeFull shapeFull;
  final TypographyDisplayLarge typographyDisplayLarge;
  final TypographyDisplayMedium typographyDisplayMedium;
  final TypographyDisplaySmall typographyDisplaySmall;
  final TypographyHeadlineLarge typographyHeadlineLarge;
  final TypographyHeadlineMedium typographyHeadlineMedium;
  final TypographyHeadlineSmall typographyHeadlineSmall;
  final TypographyTitleLarge typographyTitleLarge;
  final TypographyTitleMedium typographyTitleMedium;
  final TypographyTitleSmall typographyTitleSmall;
  final TypographyBodyLarge typographyBodyLarge;
  final TypographyBodyMedium typographyBodyMedium;
  final TypographyBodySmall typographyBodySmall;
  final TypographyLabelLarge typographyLabelLarge;
  final TypographyLabelMedium typographyLabelMedium;
  final TypographyLabelSmall typographyLabelSmall;
  final ElevationLevel0 elevationLevel0;
  final ElevationLevel1 elevationLevel1;
  final ElevationLevel2 elevationLevel2;
  final ElevationLevel3 elevationLevel3;
  final ElevationLevel4 elevationLevel4;
  final ElevationLevel5 elevationLevel5;
  final MotionShort1 motionShort1;
  final MotionShort2 motionShort2;
  final MotionShort3 motionShort3;
  final MotionShort4 motionShort4;
  final MotionMedium1 motionMedium1;
  final MotionMedium2 motionMedium2;
  final MotionMedium3 motionMedium3;
  final MotionMedium4 motionMedium4;
  final MotionLong1 motionLong1;
  final MotionLong2 motionLong2;
  final MotionLong3 motionLong3;
  final MotionLong4 motionLong4;
  final MotionExtraLong1 motionExtraLong1;
  final MotionExtraLong2 motionExtraLong2;
  final MotionExtraLong3 motionExtraLong3;
  final MotionExtraLong4 motionExtraLong4;
  final EasingStandard easingStandard;
  final EasingStandardAccelerate easingStandardAccelerate;
  final EasingStandardDecelerate easingStandardDecelerate;
  final EasingEmphasizedAccelerate easingEmphasizedAccelerate;
  final EasingEmphasizedDecelerate easingEmphasizedDecelerate;

  const MfeDesignTokens({
    required this.colorPrimary,
    required this.colorOnPrimary,
    required this.colorPrimaryContainer,
    required this.colorOnPrimaryContainer,
    required this.colorPrimaryFixed,
    required this.colorPrimaryFixedDim,
    required this.colorOnPrimaryFixed,
    required this.colorOnPrimaryFixedVariant,
    required this.colorSecondary,
    required this.colorOnSecondary,
    required this.colorSecondaryContainer,
    required this.colorOnSecondaryContainer,
    required this.colorSecondaryFixed,
    required this.colorSecondaryFixedDim,
    required this.colorOnSecondaryFixed,
    required this.colorOnSecondaryFixedVariant,
    required this.colorTertiary,
    required this.colorOnTertiary,
    required this.colorTertiaryContainer,
    required this.colorOnTertiaryContainer,
    required this.colorTertiaryFixed,
    required this.colorTertiaryFixedDim,
    required this.colorOnTertiaryFixed,
    required this.colorOnTertiaryFixedVariant,
    required this.colorError,
    required this.colorOnError,
    required this.colorErrorContainer,
    required this.colorOnErrorContainer,
    required this.colorSurface,
    required this.colorOnSurface,
    required this.colorSurfaceDim,
    required this.colorSurfaceBright,
    required this.colorSurfaceContainerLowest,
    required this.colorSurfaceContainerLow,
    required this.colorSurfaceContainer,
    required this.colorSurfaceContainerHigh,
    required this.colorSurfaceContainerHighest,
    required this.colorOnSurfaceVariant,
    required this.colorOutline,
    required this.colorOutlineVariant,
    required this.colorShadow,
    required this.colorScrim,
    required this.colorInverseSurface,
    required this.colorOnInverseSurface,
    required this.colorInversePrimary,
    required this.colorSurfaceTint,
    required this.spacingNone,
    required this.spacingXs,
    required this.spacingSm,
    required this.spacingMd,
    required this.spacingLg,
    required this.spacingXl,
    required this.shapeNone,
    required this.shapeExtraSmall,
    required this.shapeSmall,
    required this.shapeMedium,
    required this.shapeLarge,
    required this.shapeExtraLarge,
    required this.shapeFull,
    required this.typographyDisplayLarge,
    required this.typographyDisplayMedium,
    required this.typographyDisplaySmall,
    required this.typographyHeadlineLarge,
    required this.typographyHeadlineMedium,
    required this.typographyHeadlineSmall,
    required this.typographyTitleLarge,
    required this.typographyTitleMedium,
    required this.typographyTitleSmall,
    required this.typographyBodyLarge,
    required this.typographyBodyMedium,
    required this.typographyBodySmall,
    required this.typographyLabelLarge,
    required this.typographyLabelMedium,
    required this.typographyLabelSmall,
    required this.elevationLevel0,
    required this.elevationLevel1,
    required this.elevationLevel2,
    required this.elevationLevel3,
    required this.elevationLevel4,
    required this.elevationLevel5,
    required this.motionShort1,
    required this.motionShort2,
    required this.motionShort3,
    required this.motionShort4,
    required this.motionMedium1,
    required this.motionMedium2,
    required this.motionMedium3,
    required this.motionMedium4,
    required this.motionLong1,
    required this.motionLong2,
    required this.motionLong3,
    required this.motionLong4,
    required this.motionExtraLong1,
    required this.motionExtraLong2,
    required this.motionExtraLong3,
    required this.motionExtraLong4,
    required this.easingStandard,
    required this.easingStandardAccelerate,
    required this.easingStandardDecelerate,
    required this.easingEmphasizedAccelerate,
    required this.easingEmphasizedDecelerate,
  });

  factory MfeDesignTokens.baseline() {
    return const MfeDesignTokens(
      colorPrimary: ColorPrimary(Color(0xFF36618E)),
      colorOnPrimary: ColorOnPrimary(Color(0xFFFFFFFF)),
      colorPrimaryContainer: ColorPrimaryContainer(Color(0xFFD1E4FF)),
      colorOnPrimaryContainer: ColorOnPrimaryContainer(Color(0xFF001D36)),
      colorPrimaryFixed: ColorPrimaryFixed(Color(0xFFD1E4FF)),
      colorPrimaryFixedDim: ColorPrimaryFixedDim(Color(0xFFA0CAFD)),
      colorOnPrimaryFixed: ColorOnPrimaryFixed(Color(0xFF001D36)),
      colorOnPrimaryFixedVariant: ColorOnPrimaryFixedVariant(Color(0xFF194975)),
      colorSecondary: ColorSecondary(Color(0xFF535F70)),
      colorOnSecondary: ColorOnSecondary(Color(0xFFFFFFFF)),
      colorSecondaryContainer: ColorSecondaryContainer(Color(0xFFD7E3F7)),
      colorOnSecondaryContainer: ColorOnSecondaryContainer(Color(0xFF101C2B)),
      colorSecondaryFixed: ColorSecondaryFixed(Color(0xFFD7E3F7)),
      colorSecondaryFixedDim: ColorSecondaryFixedDim(Color(0xFFBBC7DB)),
      colorOnSecondaryFixed: ColorOnSecondaryFixed(Color(0xFF101C2B)),
      colorOnSecondaryFixedVariant: ColorOnSecondaryFixedVariant(Color(0xFF3B4858)),
      colorTertiary: ColorTertiary(Color(0xFF6B5778)),
      colorOnTertiary: ColorOnTertiary(Color(0xFFFFFFFF)),
      colorTertiaryContainer: ColorTertiaryContainer(Color(0xFFF2DAFF)),
      colorOnTertiaryContainer: ColorOnTertiaryContainer(Color(0xFF251431)),
      colorTertiaryFixed: ColorTertiaryFixed(Color(0xFFF2DAFF)),
      colorTertiaryFixedDim: ColorTertiaryFixedDim(Color(0xFFD6BEE4)),
      colorOnTertiaryFixed: ColorOnTertiaryFixed(Color(0xFF251431)),
      colorOnTertiaryFixedVariant: ColorOnTertiaryFixedVariant(Color(0xFF523F5F)),
      colorError: ColorError(Color(0xFFBA1A1A)),
      colorOnError: ColorOnError(Color(0xFFFFFFFF)),
      colorErrorContainer: ColorErrorContainer(Color(0xFFFFDAD6)),
      colorOnErrorContainer: ColorOnErrorContainer(Color(0xFF410002)),
      colorSurface: ColorSurface(Color(0xFFF8F9FF)),
      colorOnSurface: ColorOnSurface(Color(0xFF191C20)),
      colorSurfaceDim: ColorSurfaceDim(Color(0xFFD8DAE0)),
      colorSurfaceBright: ColorSurfaceBright(Color(0xFFF8F9FF)),
      colorSurfaceContainerLowest: ColorSurfaceContainerLowest(Color(0xFFFFFFFF)),
      colorSurfaceContainerLow: ColorSurfaceContainerLow(Color(0xFFF2F3FA)),
      colorSurfaceContainer: ColorSurfaceContainer(Color(0xFFECEEF4)),
      colorSurfaceContainerHigh: ColorSurfaceContainerHigh(Color(0xFFE6E8EE)),
      colorSurfaceContainerHighest: ColorSurfaceContainerHighest(Color(0xFFE1E2E8)),
      colorOnSurfaceVariant: ColorOnSurfaceVariant(Color(0xFF43474E)),
      colorOutline: ColorOutline(Color(0xFF73777F)),
      colorOutlineVariant: ColorOutlineVariant(Color(0xFFC3C7CF)),
      colorShadow: ColorShadow(Color(0xFF000000)),
      colorScrim: ColorScrim(Color(0xFF000000)),
      colorInverseSurface: ColorInverseSurface(Color(0xFF2E3135)),
      colorOnInverseSurface: ColorOnInverseSurface(Color(0xFFEFF0F7)),
      colorInversePrimary: ColorInversePrimary(Color(0xFFA0CAFD)),
      colorSurfaceTint: ColorSurfaceTint(Color(0xFF36618E)),
      spacingNone: SpacingNone(0),
      spacingXs: SpacingXs(4),
      spacingSm: SpacingSm(8),
      spacingMd: SpacingMd(16),
      spacingLg: SpacingLg(24),
      spacingXl: SpacingXl(32),
      shapeNone: ShapeNone(0),
      shapeExtraSmall: ShapeExtraSmall(4),
      shapeSmall: ShapeSmall(8),
      shapeMedium: ShapeMedium(12),
      shapeLarge: ShapeLarge(16),
      shapeExtraLarge: ShapeExtraLarge(28),
      shapeFull: ShapeFull(9999),
      typographyDisplayLarge: TypographyDisplayLarge(TextStyle(fontSize: 57, fontWeight: FontWeight.w400, letterSpacing: -0.25, height: 1.1228)),
      typographyDisplayMedium: TypographyDisplayMedium(TextStyle(fontSize: 45, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.1556)),
      typographyDisplaySmall: TypographyDisplaySmall(TextStyle(fontSize: 36, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.2222)),
      typographyHeadlineLarge: TypographyHeadlineLarge(TextStyle(fontSize: 32, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.25)),
      typographyHeadlineMedium: TypographyHeadlineMedium(TextStyle(fontSize: 28, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.2857)),
      typographyHeadlineSmall: TypographyHeadlineSmall(TextStyle(fontSize: 24, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.3333)),
      typographyTitleLarge: TypographyTitleLarge(TextStyle(fontSize: 22, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.2727)),
      typographyTitleMedium: TypographyTitleMedium(TextStyle(fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: 0.15, height: 1.5)),
      typographyTitleSmall: TypographyTitleSmall(TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1, height: 1.4286)),
      typographyBodyLarge: TypographyBodyLarge(TextStyle(fontSize: 16, fontWeight: FontWeight.w400, letterSpacing: 0.5, height: 1.5)),
      typographyBodyMedium: TypographyBodyMedium(TextStyle(fontSize: 14, fontWeight: FontWeight.w400, letterSpacing: 0.25, height: 1.4286)),
      typographyBodySmall: TypographyBodySmall(TextStyle(fontSize: 12, fontWeight: FontWeight.w400, letterSpacing: 0.4, height: 1.3333)),
      typographyLabelLarge: TypographyLabelLarge(TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1, height: 1.4286)),
      typographyLabelMedium: TypographyLabelMedium(TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.5, height: 1.3333)),
      typographyLabelSmall: TypographyLabelSmall(TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.5, height: 1.4545)),
      elevationLevel0: ElevationLevel0(0),
      elevationLevel1: ElevationLevel1(1),
      elevationLevel2: ElevationLevel2(3),
      elevationLevel3: ElevationLevel3(6),
      elevationLevel4: ElevationLevel4(8),
      elevationLevel5: ElevationLevel5(12),
      motionShort1: MotionShort1(Duration(milliseconds: 50)),
      motionShort2: MotionShort2(Duration(milliseconds: 100)),
      motionShort3: MotionShort3(Duration(milliseconds: 150)),
      motionShort4: MotionShort4(Duration(milliseconds: 200)),
      motionMedium1: MotionMedium1(Duration(milliseconds: 250)),
      motionMedium2: MotionMedium2(Duration(milliseconds: 300)),
      motionMedium3: MotionMedium3(Duration(milliseconds: 350)),
      motionMedium4: MotionMedium4(Duration(milliseconds: 400)),
      motionLong1: MotionLong1(Duration(milliseconds: 450)),
      motionLong2: MotionLong2(Duration(milliseconds: 500)),
      motionLong3: MotionLong3(Duration(milliseconds: 550)),
      motionLong4: MotionLong4(Duration(milliseconds: 600)),
      motionExtraLong1: MotionExtraLong1(Duration(milliseconds: 700)),
      motionExtraLong2: MotionExtraLong2(Duration(milliseconds: 800)),
      motionExtraLong3: MotionExtraLong3(Duration(milliseconds: 900)),
      motionExtraLong4: MotionExtraLong4(Duration(milliseconds: 1000)),
      easingStandard: EasingStandard(Cubic(0.2, 0.0, 0.0, 1.0)),
      easingStandardAccelerate: EasingStandardAccelerate(Cubic(0.3, 0.0, 1.0, 1.0)),
      easingStandardDecelerate: EasingStandardDecelerate(Cubic(0.0, 0.0, 0.0, 1.0)),
      easingEmphasizedAccelerate: EasingEmphasizedAccelerate(Cubic(0.3, 0.0, 0.8, 0.15)),
      easingEmphasizedDecelerate: EasingEmphasizedDecelerate(Cubic(0.05, 0.7, 0.1, 1.0)),
    );
  }

  /// The MD3 dark scheme for [seedColor] (plus any `semantic.dark.*` overrides).
  factory MfeDesignTokens.dark() {
    return const MfeDesignTokens(
      colorPrimary: ColorPrimary(Color(0xFFA0CAFD)),
      colorOnPrimary: ColorOnPrimary(Color(0xFF003258)),
      colorPrimaryContainer: ColorPrimaryContainer(Color(0xFF194975)),
      colorOnPrimaryContainer: ColorOnPrimaryContainer(Color(0xFFD1E4FF)),
      colorPrimaryFixed: ColorPrimaryFixed(Color(0xFFD1E4FF)),
      colorPrimaryFixedDim: ColorPrimaryFixedDim(Color(0xFFA0CAFD)),
      colorOnPrimaryFixed: ColorOnPrimaryFixed(Color(0xFF001D36)),
      colorOnPrimaryFixedVariant: ColorOnPrimaryFixedVariant(Color(0xFF194975)),
      colorSecondary: ColorSecondary(Color(0xFFBBC7DB)),
      colorOnSecondary: ColorOnSecondary(Color(0xFF253140)),
      colorSecondaryContainer: ColorSecondaryContainer(Color(0xFF3B4858)),
      colorOnSecondaryContainer: ColorOnSecondaryContainer(Color(0xFFD7E3F7)),
      colorSecondaryFixed: ColorSecondaryFixed(Color(0xFFD7E3F7)),
      colorSecondaryFixedDim: ColorSecondaryFixedDim(Color(0xFFBBC7DB)),
      colorOnSecondaryFixed: ColorOnSecondaryFixed(Color(0xFF101C2B)),
      colorOnSecondaryFixedVariant: ColorOnSecondaryFixedVariant(Color(0xFF3B4858)),
      colorTertiary: ColorTertiary(Color(0xFFD6BEE4)),
      colorOnTertiary: ColorOnTertiary(Color(0xFF3B2948)),
      colorTertiaryContainer: ColorTertiaryContainer(Color(0xFF523F5F)),
      colorOnTertiaryContainer: ColorOnTertiaryContainer(Color(0xFFF2DAFF)),
      colorTertiaryFixed: ColorTertiaryFixed(Color(0xFFF2DAFF)),
      colorTertiaryFixedDim: ColorTertiaryFixedDim(Color(0xFFD6BEE4)),
      colorOnTertiaryFixed: ColorOnTertiaryFixed(Color(0xFF251431)),
      colorOnTertiaryFixedVariant: ColorOnTertiaryFixedVariant(Color(0xFF523F5F)),
      colorError: ColorError(Color(0xFFFFB4AB)),
      colorOnError: ColorOnError(Color(0xFF690005)),
      colorErrorContainer: ColorErrorContainer(Color(0xFF93000A)),
      colorOnErrorContainer: ColorOnErrorContainer(Color(0xFFFFDAD6)),
      colorSurface: ColorSurface(Color(0xFF111418)),
      colorOnSurface: ColorOnSurface(Color(0xFFE1E2E8)),
      colorSurfaceDim: ColorSurfaceDim(Color(0xFF111418)),
      colorSurfaceBright: ColorSurfaceBright(Color(0xFF36393E)),
      colorSurfaceContainerLowest: ColorSurfaceContainerLowest(Color(0xFF0B0E13)),
      colorSurfaceContainerLow: ColorSurfaceContainerLow(Color(0xFF191C20)),
      colorSurfaceContainer: ColorSurfaceContainer(Color(0xFF1D2024)),
      colorSurfaceContainerHigh: ColorSurfaceContainerHigh(Color(0xFF272A2F)),
      colorSurfaceContainerHighest: ColorSurfaceContainerHighest(Color(0xFF32353A)),
      colorOnSurfaceVariant: ColorOnSurfaceVariant(Color(0xFFC3C7CF)),
      colorOutline: ColorOutline(Color(0xFF8D9199)),
      colorOutlineVariant: ColorOutlineVariant(Color(0xFF43474E)),
      colorShadow: ColorShadow(Color(0xFF000000)),
      colorScrim: ColorScrim(Color(0xFF000000)),
      colorInverseSurface: ColorInverseSurface(Color(0xFFE1E2E8)),
      colorOnInverseSurface: ColorOnInverseSurface(Color(0xFF2E3135)),
      colorInversePrimary: ColorInversePrimary(Color(0xFF36618E)),
      colorSurfaceTint: ColorSurfaceTint(Color(0xFFA0CAFD)),
      spacingNone: SpacingNone(0),
      spacingXs: SpacingXs(4),
      spacingSm: SpacingSm(8),
      spacingMd: SpacingMd(16),
      spacingLg: SpacingLg(24),
      spacingXl: SpacingXl(32),
      shapeNone: ShapeNone(0),
      shapeExtraSmall: ShapeExtraSmall(4),
      shapeSmall: ShapeSmall(8),
      shapeMedium: ShapeMedium(12),
      shapeLarge: ShapeLarge(16),
      shapeExtraLarge: ShapeExtraLarge(28),
      shapeFull: ShapeFull(9999),
      typographyDisplayLarge: TypographyDisplayLarge(TextStyle(fontSize: 57, fontWeight: FontWeight.w400, letterSpacing: -0.25, height: 1.1228)),
      typographyDisplayMedium: TypographyDisplayMedium(TextStyle(fontSize: 45, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.1556)),
      typographyDisplaySmall: TypographyDisplaySmall(TextStyle(fontSize: 36, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.2222)),
      typographyHeadlineLarge: TypographyHeadlineLarge(TextStyle(fontSize: 32, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.25)),
      typographyHeadlineMedium: TypographyHeadlineMedium(TextStyle(fontSize: 28, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.2857)),
      typographyHeadlineSmall: TypographyHeadlineSmall(TextStyle(fontSize: 24, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.3333)),
      typographyTitleLarge: TypographyTitleLarge(TextStyle(fontSize: 22, fontWeight: FontWeight.w400, letterSpacing: 0, height: 1.2727)),
      typographyTitleMedium: TypographyTitleMedium(TextStyle(fontSize: 16, fontWeight: FontWeight.w500, letterSpacing: 0.15, height: 1.5)),
      typographyTitleSmall: TypographyTitleSmall(TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1, height: 1.4286)),
      typographyBodyLarge: TypographyBodyLarge(TextStyle(fontSize: 16, fontWeight: FontWeight.w400, letterSpacing: 0.5, height: 1.5)),
      typographyBodyMedium: TypographyBodyMedium(TextStyle(fontSize: 14, fontWeight: FontWeight.w400, letterSpacing: 0.25, height: 1.4286)),
      typographyBodySmall: TypographyBodySmall(TextStyle(fontSize: 12, fontWeight: FontWeight.w400, letterSpacing: 0.4, height: 1.3333)),
      typographyLabelLarge: TypographyLabelLarge(TextStyle(fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 0.1, height: 1.4286)),
      typographyLabelMedium: TypographyLabelMedium(TextStyle(fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.5, height: 1.3333)),
      typographyLabelSmall: TypographyLabelSmall(TextStyle(fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.5, height: 1.4545)),
      elevationLevel0: ElevationLevel0(0),
      elevationLevel1: ElevationLevel1(1),
      elevationLevel2: ElevationLevel2(3),
      elevationLevel3: ElevationLevel3(6),
      elevationLevel4: ElevationLevel4(8),
      elevationLevel5: ElevationLevel5(12),
      motionShort1: MotionShort1(Duration(milliseconds: 50)),
      motionShort2: MotionShort2(Duration(milliseconds: 100)),
      motionShort3: MotionShort3(Duration(milliseconds: 150)),
      motionShort4: MotionShort4(Duration(milliseconds: 200)),
      motionMedium1: MotionMedium1(Duration(milliseconds: 250)),
      motionMedium2: MotionMedium2(Duration(milliseconds: 300)),
      motionMedium3: MotionMedium3(Duration(milliseconds: 350)),
      motionMedium4: MotionMedium4(Duration(milliseconds: 400)),
      motionLong1: MotionLong1(Duration(milliseconds: 450)),
      motionLong2: MotionLong2(Duration(milliseconds: 500)),
      motionLong3: MotionLong3(Duration(milliseconds: 550)),
      motionLong4: MotionLong4(Duration(milliseconds: 600)),
      motionExtraLong1: MotionExtraLong1(Duration(milliseconds: 700)),
      motionExtraLong2: MotionExtraLong2(Duration(milliseconds: 800)),
      motionExtraLong3: MotionExtraLong3(Duration(milliseconds: 900)),
      motionExtraLong4: MotionExtraLong4(Duration(milliseconds: 1000)),
      easingStandard: EasingStandard(Cubic(0.2, 0.0, 0.0, 1.0)),
      easingStandardAccelerate: EasingStandardAccelerate(Cubic(0.3, 0.0, 1.0, 1.0)),
      easingStandardDecelerate: EasingStandardDecelerate(Cubic(0.0, 0.0, 0.0, 1.0)),
      easingEmphasizedAccelerate: EasingEmphasizedAccelerate(Cubic(0.3, 0.0, 0.8, 0.15)),
      easingEmphasizedDecelerate: EasingEmphasizedDecelerate(Cubic(0.05, 0.7, 0.1, 1.0)),
    );
  }

  /// Every MD3 color role for [seed] with the MD3 dynamic color algorithm
  /// (identical to `ColorScheme.fromSeed`); non-color tokens come from [base]
  /// (default [MfeDesignTokens.baseline]).
  factory MfeDesignTokens.fromSeed(
    Color seed, {
    Brightness brightness = Brightness.light,
    DynamicSchemeVariant variant = defaultVariant,
    double contrastLevel = defaultContrastLevel,
    MfeDesignTokens? base,
  }) {
    final scheme = _dynamicScheme(seed, brightness == Brightness.dark, variant, contrastLevel);
    Color role(mcu.DynamicColor color) => Color(color.getArgb(scheme));
    return (base ?? MfeDesignTokens.baseline()).copyWith(
      colorPrimary: ColorPrimary(role(mcu.MaterialDynamicColors.primary)),
      colorOnPrimary: ColorOnPrimary(role(mcu.MaterialDynamicColors.onPrimary)),
      colorPrimaryContainer: ColorPrimaryContainer(role(mcu.MaterialDynamicColors.primaryContainer)),
      colorOnPrimaryContainer: ColorOnPrimaryContainer(role(mcu.MaterialDynamicColors.onPrimaryContainer)),
      colorPrimaryFixed: ColorPrimaryFixed(role(mcu.MaterialDynamicColors.primaryFixed)),
      colorPrimaryFixedDim: ColorPrimaryFixedDim(role(mcu.MaterialDynamicColors.primaryFixedDim)),
      colorOnPrimaryFixed: ColorOnPrimaryFixed(role(mcu.MaterialDynamicColors.onPrimaryFixed)),
      colorOnPrimaryFixedVariant: ColorOnPrimaryFixedVariant(role(mcu.MaterialDynamicColors.onPrimaryFixedVariant)),
      colorSecondary: ColorSecondary(role(mcu.MaterialDynamicColors.secondary)),
      colorOnSecondary: ColorOnSecondary(role(mcu.MaterialDynamicColors.onSecondary)),
      colorSecondaryContainer: ColorSecondaryContainer(role(mcu.MaterialDynamicColors.secondaryContainer)),
      colorOnSecondaryContainer: ColorOnSecondaryContainer(role(mcu.MaterialDynamicColors.onSecondaryContainer)),
      colorSecondaryFixed: ColorSecondaryFixed(role(mcu.MaterialDynamicColors.secondaryFixed)),
      colorSecondaryFixedDim: ColorSecondaryFixedDim(role(mcu.MaterialDynamicColors.secondaryFixedDim)),
      colorOnSecondaryFixed: ColorOnSecondaryFixed(role(mcu.MaterialDynamicColors.onSecondaryFixed)),
      colorOnSecondaryFixedVariant: ColorOnSecondaryFixedVariant(role(mcu.MaterialDynamicColors.onSecondaryFixedVariant)),
      colorTertiary: ColorTertiary(role(mcu.MaterialDynamicColors.tertiary)),
      colorOnTertiary: ColorOnTertiary(role(mcu.MaterialDynamicColors.onTertiary)),
      colorTertiaryContainer: ColorTertiaryContainer(role(mcu.MaterialDynamicColors.tertiaryContainer)),
      colorOnTertiaryContainer: ColorOnTertiaryContainer(role(mcu.MaterialDynamicColors.onTertiaryContainer)),
      colorTertiaryFixed: ColorTertiaryFixed(role(mcu.MaterialDynamicColors.tertiaryFixed)),
      colorTertiaryFixedDim: ColorTertiaryFixedDim(role(mcu.MaterialDynamicColors.tertiaryFixedDim)),
      colorOnTertiaryFixed: ColorOnTertiaryFixed(role(mcu.MaterialDynamicColors.onTertiaryFixed)),
      colorOnTertiaryFixedVariant: ColorOnTertiaryFixedVariant(role(mcu.MaterialDynamicColors.onTertiaryFixedVariant)),
      colorError: ColorError(role(mcu.MaterialDynamicColors.error)),
      colorOnError: ColorOnError(role(mcu.MaterialDynamicColors.onError)),
      colorErrorContainer: ColorErrorContainer(role(mcu.MaterialDynamicColors.errorContainer)),
      colorOnErrorContainer: ColorOnErrorContainer(role(mcu.MaterialDynamicColors.onErrorContainer)),
      colorSurface: ColorSurface(role(mcu.MaterialDynamicColors.surface)),
      colorOnSurface: ColorOnSurface(role(mcu.MaterialDynamicColors.onSurface)),
      colorSurfaceDim: ColorSurfaceDim(role(mcu.MaterialDynamicColors.surfaceDim)),
      colorSurfaceBright: ColorSurfaceBright(role(mcu.MaterialDynamicColors.surfaceBright)),
      colorSurfaceContainerLowest: ColorSurfaceContainerLowest(role(mcu.MaterialDynamicColors.surfaceContainerLowest)),
      colorSurfaceContainerLow: ColorSurfaceContainerLow(role(mcu.MaterialDynamicColors.surfaceContainerLow)),
      colorSurfaceContainer: ColorSurfaceContainer(role(mcu.MaterialDynamicColors.surfaceContainer)),
      colorSurfaceContainerHigh: ColorSurfaceContainerHigh(role(mcu.MaterialDynamicColors.surfaceContainerHigh)),
      colorSurfaceContainerHighest: ColorSurfaceContainerHighest(role(mcu.MaterialDynamicColors.surfaceContainerHighest)),
      colorOnSurfaceVariant: ColorOnSurfaceVariant(role(mcu.MaterialDynamicColors.onSurfaceVariant)),
      colorOutline: ColorOutline(role(mcu.MaterialDynamicColors.outline)),
      colorOutlineVariant: ColorOutlineVariant(role(mcu.MaterialDynamicColors.outlineVariant)),
      colorShadow: ColorShadow(role(mcu.MaterialDynamicColors.shadow)),
      colorScrim: ColorScrim(role(mcu.MaterialDynamicColors.scrim)),
      colorInverseSurface: ColorInverseSurface(role(mcu.MaterialDynamicColors.inverseSurface)),
      colorOnInverseSurface: ColorOnInverseSurface(role(mcu.MaterialDynamicColors.inverseOnSurface)),
      colorInversePrimary: ColorInversePrimary(role(mcu.MaterialDynamicColors.inversePrimary)),
      colorSurfaceTint: ColorSurfaceTint(role(mcu.MaterialDynamicColors.primary)),
    );
  }

  static mcu.DynamicScheme _dynamicScheme(Color seed, bool isDark, DynamicSchemeVariant variant, double contrastLevel) {
    final source = mcu.Hct.fromInt(seed.toARGB32());
    return switch (variant) {
      DynamicSchemeVariant.tonalSpot => mcu.SchemeTonalSpot(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
      DynamicSchemeVariant.fidelity => mcu.SchemeFidelity(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
      DynamicSchemeVariant.monochrome => mcu.SchemeMonochrome(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
      DynamicSchemeVariant.neutral => mcu.SchemeNeutral(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
      DynamicSchemeVariant.vibrant => mcu.SchemeVibrant(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
      DynamicSchemeVariant.expressive => mcu.SchemeExpressive(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
      DynamicSchemeVariant.content => mcu.SchemeContent(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
      DynamicSchemeVariant.rainbow => mcu.SchemeRainbow(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
      DynamicSchemeVariant.fruitSalad => mcu.SchemeFruitSalad(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),
    };
  }

  /// Brightness implied by the surface role.
  Brightness get brightness => ThemeData.estimateBrightnessForColor(colorSurface.color);

  /// The Material [ColorScheme] for these tokens, so Material widgets and
  /// token-styled widgets share one source of truth.
  ColorScheme toColorScheme() => ColorScheme(
    brightness: brightness,
    primary: colorPrimary.color,
    onPrimary: colorOnPrimary.color,
    primaryContainer: colorPrimaryContainer.color,
    onPrimaryContainer: colorOnPrimaryContainer.color,
    primaryFixed: colorPrimaryFixed.color,
    primaryFixedDim: colorPrimaryFixedDim.color,
    onPrimaryFixed: colorOnPrimaryFixed.color,
    onPrimaryFixedVariant: colorOnPrimaryFixedVariant.color,
    secondary: colorSecondary.color,
    onSecondary: colorOnSecondary.color,
    secondaryContainer: colorSecondaryContainer.color,
    onSecondaryContainer: colorOnSecondaryContainer.color,
    secondaryFixed: colorSecondaryFixed.color,
    secondaryFixedDim: colorSecondaryFixedDim.color,
    onSecondaryFixed: colorOnSecondaryFixed.color,
    onSecondaryFixedVariant: colorOnSecondaryFixedVariant.color,
    tertiary: colorTertiary.color,
    onTertiary: colorOnTertiary.color,
    tertiaryContainer: colorTertiaryContainer.color,
    onTertiaryContainer: colorOnTertiaryContainer.color,
    tertiaryFixed: colorTertiaryFixed.color,
    tertiaryFixedDim: colorTertiaryFixedDim.color,
    onTertiaryFixed: colorOnTertiaryFixed.color,
    onTertiaryFixedVariant: colorOnTertiaryFixedVariant.color,
    error: colorError.color,
    onError: colorOnError.color,
    errorContainer: colorErrorContainer.color,
    onErrorContainer: colorOnErrorContainer.color,
    surface: colorSurface.color,
    onSurface: colorOnSurface.color,
    surfaceDim: colorSurfaceDim.color,
    surfaceBright: colorSurfaceBright.color,
    surfaceContainerLowest: colorSurfaceContainerLowest.color,
    surfaceContainerLow: colorSurfaceContainerLow.color,
    surfaceContainer: colorSurfaceContainer.color,
    surfaceContainerHigh: colorSurfaceContainerHigh.color,
    surfaceContainerHighest: colorSurfaceContainerHighest.color,
    onSurfaceVariant: colorOnSurfaceVariant.color,
    outline: colorOutline.color,
    outlineVariant: colorOutlineVariant.color,
    shadow: colorShadow.color,
    scrim: colorScrim.color,
    inverseSurface: colorInverseSurface.color,
    onInverseSurface: colorOnInverseSurface.color,
    inversePrimary: colorInversePrimary.color,
    surfaceTint: colorSurfaceTint.color,
  );

  /// The MD3 type scale as a [TextTheme] (colors come from the theme).
  TextTheme toTextTheme() => TextTheme(
    displayLarge: typographyDisplayLarge.style,
    displayMedium: typographyDisplayMedium.style,
    displaySmall: typographyDisplaySmall.style,
    headlineLarge: typographyHeadlineLarge.style,
    headlineMedium: typographyHeadlineMedium.style,
    headlineSmall: typographyHeadlineSmall.style,
    titleLarge: typographyTitleLarge.style,
    titleMedium: typographyTitleMedium.style,
    titleSmall: typographyTitleSmall.style,
    bodyLarge: typographyBodyLarge.style,
    bodyMedium: typographyBodyMedium.style,
    bodySmall: typographyBodySmall.style,
    labelLarge: typographyLabelLarge.style,
    labelMedium: typographyLabelMedium.style,
    labelSmall: typographyLabelSmall.style,
  );

  /// A Material 3 [ThemeData] built entirely from these tokens (color
  /// scheme, type scale and this extension).
  ThemeData toThemeData({String? fontFamily}) => ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    colorScheme: toColorScheme(),
    scaffoldBackgroundColor: colorSurface.color,
    textTheme: toTextTheme(),
    extensions: [this],
  );

  /// Remote theme: optional `seed` (+ `brightness`, `variant`, `contrastLevel`,
  /// also accepted under `md3.`) generates every MD3 color role; individual
  /// tokens (`semantic.<category>.<name>` or camelCase field names) override it.
  factory MfeDesignTokens.fromRemoteJson(Map<String, dynamic> json) {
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

    Curve parseCurve(dynamic v, Curve fallback) {
      if (v is List && v.length == 4 && v.every((e) => e is num)) {
        final p = [for (final e in v) (e as num).toDouble()];
        return Cubic(p[0], p[1], p[2], p[3]);
      }
      return fallback;
    }

    final isDark = (findVal('brightness') ?? findVal('md3.brightness')) == 'dark';
    final seed = findVal('seed') ?? findVal('md3.seed');
    final variantName = findVal('variant') ?? findVal('md3.variant');
    final base = seed == null
        ? (isDark ? MfeDesignTokens.dark() : MfeDesignTokens.baseline())
        : MfeDesignTokens.fromSeed(
            parseColor(seed, seedColor),
            brightness: isDark ? Brightness.dark : Brightness.light,
            variant: DynamicSchemeVariant.values
                    .where((v) => v.name == variantName)
                    .firstOrNull ??
                defaultVariant,
            contrastLevel: parseDouble(findVal('contrastLevel') ?? findVal('md3.contrastLevel'), defaultContrastLevel),
          );

    /// Whichever palette text color contrasts more with [background].
    Color contrastingOn(Color background) {
      final light = MfeDesignTokens.baseline();
      final dark = light.colorOnSurface.color;
      final bright = light.colorSurface.color;
      double ratio(Color a, Color b) {
        final la = a.computeLuminance(), lb = b.computeLuminance();
        return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
      }
      return ratio(dark, background) >= ratio(bright, background) ? dark : bright;
    }

    final colorPrimaryRemote = findVal('semantic.color.primary') ?? findVal('colorPrimary');
    final colorPrimaryContainerRemote = findVal('semantic.color.primaryContainer') ?? findVal('colorPrimaryContainer');
    final colorPrimaryFixedRemote = findVal('semantic.color.primaryFixed') ?? findVal('colorPrimaryFixed');
    final colorSecondaryRemote = findVal('semantic.color.secondary') ?? findVal('colorSecondary');
    final colorSecondaryContainerRemote = findVal('semantic.color.secondaryContainer') ?? findVal('colorSecondaryContainer');
    final colorSecondaryFixedRemote = findVal('semantic.color.secondaryFixed') ?? findVal('colorSecondaryFixed');
    final colorTertiaryRemote = findVal('semantic.color.tertiary') ?? findVal('colorTertiary');
    final colorTertiaryContainerRemote = findVal('semantic.color.tertiaryContainer') ?? findVal('colorTertiaryContainer');
    final colorTertiaryFixedRemote = findVal('semantic.color.tertiaryFixed') ?? findVal('colorTertiaryFixed');
    final colorErrorRemote = findVal('semantic.color.error') ?? findVal('colorError');
    final colorErrorContainerRemote = findVal('semantic.color.errorContainer') ?? findVal('colorErrorContainer');
    final colorSurfaceRemote = findVal('semantic.color.surface') ?? findVal('colorSurface');
    final colorInverseSurfaceRemote = findVal('semantic.color.inverseSurface') ?? findVal('colorInverseSurface');

    return MfeDesignTokens(
      colorPrimary: ColorPrimary(parseColor(findVal('semantic.color.primary') ?? findVal('colorPrimary'), base.colorPrimary.color)),
      colorOnPrimary: ColorOnPrimary(parseColor(findVal('semantic.color.onPrimary') ?? findVal('colorOnPrimary'), colorPrimaryRemote == null ? base.colorOnPrimary.color : contrastingOn(parseColor(colorPrimaryRemote, base.colorPrimary.color)))),
      colorPrimaryContainer: ColorPrimaryContainer(parseColor(findVal('semantic.color.primaryContainer') ?? findVal('colorPrimaryContainer'), base.colorPrimaryContainer.color)),
      colorOnPrimaryContainer: ColorOnPrimaryContainer(parseColor(findVal('semantic.color.onPrimaryContainer') ?? findVal('colorOnPrimaryContainer'), colorPrimaryContainerRemote == null ? base.colorOnPrimaryContainer.color : contrastingOn(parseColor(colorPrimaryContainerRemote, base.colorPrimaryContainer.color)))),
      colorPrimaryFixed: ColorPrimaryFixed(parseColor(findVal('semantic.color.primaryFixed') ?? findVal('colorPrimaryFixed'), base.colorPrimaryFixed.color)),
      colorPrimaryFixedDim: ColorPrimaryFixedDim(parseColor(findVal('semantic.color.primaryFixedDim') ?? findVal('colorPrimaryFixedDim'), base.colorPrimaryFixedDim.color)),
      colorOnPrimaryFixed: ColorOnPrimaryFixed(parseColor(findVal('semantic.color.onPrimaryFixed') ?? findVal('colorOnPrimaryFixed'), colorPrimaryFixedRemote == null ? base.colorOnPrimaryFixed.color : contrastingOn(parseColor(colorPrimaryFixedRemote, base.colorPrimaryFixed.color)))),
      colorOnPrimaryFixedVariant: ColorOnPrimaryFixedVariant(parseColor(findVal('semantic.color.onPrimaryFixedVariant') ?? findVal('colorOnPrimaryFixedVariant'), base.colorOnPrimaryFixedVariant.color)),
      colorSecondary: ColorSecondary(parseColor(findVal('semantic.color.secondary') ?? findVal('colorSecondary'), base.colorSecondary.color)),
      colorOnSecondary: ColorOnSecondary(parseColor(findVal('semantic.color.onSecondary') ?? findVal('colorOnSecondary'), colorSecondaryRemote == null ? base.colorOnSecondary.color : contrastingOn(parseColor(colorSecondaryRemote, base.colorSecondary.color)))),
      colorSecondaryContainer: ColorSecondaryContainer(parseColor(findVal('semantic.color.secondaryContainer') ?? findVal('colorSecondaryContainer'), base.colorSecondaryContainer.color)),
      colorOnSecondaryContainer: ColorOnSecondaryContainer(parseColor(findVal('semantic.color.onSecondaryContainer') ?? findVal('colorOnSecondaryContainer'), colorSecondaryContainerRemote == null ? base.colorOnSecondaryContainer.color : contrastingOn(parseColor(colorSecondaryContainerRemote, base.colorSecondaryContainer.color)))),
      colorSecondaryFixed: ColorSecondaryFixed(parseColor(findVal('semantic.color.secondaryFixed') ?? findVal('colorSecondaryFixed'), base.colorSecondaryFixed.color)),
      colorSecondaryFixedDim: ColorSecondaryFixedDim(parseColor(findVal('semantic.color.secondaryFixedDim') ?? findVal('colorSecondaryFixedDim'), base.colorSecondaryFixedDim.color)),
      colorOnSecondaryFixed: ColorOnSecondaryFixed(parseColor(findVal('semantic.color.onSecondaryFixed') ?? findVal('colorOnSecondaryFixed'), colorSecondaryFixedRemote == null ? base.colorOnSecondaryFixed.color : contrastingOn(parseColor(colorSecondaryFixedRemote, base.colorSecondaryFixed.color)))),
      colorOnSecondaryFixedVariant: ColorOnSecondaryFixedVariant(parseColor(findVal('semantic.color.onSecondaryFixedVariant') ?? findVal('colorOnSecondaryFixedVariant'), base.colorOnSecondaryFixedVariant.color)),
      colorTertiary: ColorTertiary(parseColor(findVal('semantic.color.tertiary') ?? findVal('colorTertiary'), base.colorTertiary.color)),
      colorOnTertiary: ColorOnTertiary(parseColor(findVal('semantic.color.onTertiary') ?? findVal('colorOnTertiary'), colorTertiaryRemote == null ? base.colorOnTertiary.color : contrastingOn(parseColor(colorTertiaryRemote, base.colorTertiary.color)))),
      colorTertiaryContainer: ColorTertiaryContainer(parseColor(findVal('semantic.color.tertiaryContainer') ?? findVal('colorTertiaryContainer'), base.colorTertiaryContainer.color)),
      colorOnTertiaryContainer: ColorOnTertiaryContainer(parseColor(findVal('semantic.color.onTertiaryContainer') ?? findVal('colorOnTertiaryContainer'), colorTertiaryContainerRemote == null ? base.colorOnTertiaryContainer.color : contrastingOn(parseColor(colorTertiaryContainerRemote, base.colorTertiaryContainer.color)))),
      colorTertiaryFixed: ColorTertiaryFixed(parseColor(findVal('semantic.color.tertiaryFixed') ?? findVal('colorTertiaryFixed'), base.colorTertiaryFixed.color)),
      colorTertiaryFixedDim: ColorTertiaryFixedDim(parseColor(findVal('semantic.color.tertiaryFixedDim') ?? findVal('colorTertiaryFixedDim'), base.colorTertiaryFixedDim.color)),
      colorOnTertiaryFixed: ColorOnTertiaryFixed(parseColor(findVal('semantic.color.onTertiaryFixed') ?? findVal('colorOnTertiaryFixed'), colorTertiaryFixedRemote == null ? base.colorOnTertiaryFixed.color : contrastingOn(parseColor(colorTertiaryFixedRemote, base.colorTertiaryFixed.color)))),
      colorOnTertiaryFixedVariant: ColorOnTertiaryFixedVariant(parseColor(findVal('semantic.color.onTertiaryFixedVariant') ?? findVal('colorOnTertiaryFixedVariant'), base.colorOnTertiaryFixedVariant.color)),
      colorError: ColorError(parseColor(findVal('semantic.color.error') ?? findVal('colorError'), base.colorError.color)),
      colorOnError: ColorOnError(parseColor(findVal('semantic.color.onError') ?? findVal('colorOnError'), colorErrorRemote == null ? base.colorOnError.color : contrastingOn(parseColor(colorErrorRemote, base.colorError.color)))),
      colorErrorContainer: ColorErrorContainer(parseColor(findVal('semantic.color.errorContainer') ?? findVal('colorErrorContainer'), base.colorErrorContainer.color)),
      colorOnErrorContainer: ColorOnErrorContainer(parseColor(findVal('semantic.color.onErrorContainer') ?? findVal('colorOnErrorContainer'), colorErrorContainerRemote == null ? base.colorOnErrorContainer.color : contrastingOn(parseColor(colorErrorContainerRemote, base.colorErrorContainer.color)))),
      colorSurface: ColorSurface(parseColor(findVal('semantic.color.surface') ?? findVal('colorSurface'), base.colorSurface.color)),
      colorOnSurface: ColorOnSurface(parseColor(findVal('semantic.color.onSurface') ?? findVal('colorOnSurface'), colorSurfaceRemote == null ? base.colorOnSurface.color : contrastingOn(parseColor(colorSurfaceRemote, base.colorSurface.color)))),
      colorSurfaceDim: ColorSurfaceDim(parseColor(findVal('semantic.color.surfaceDim') ?? findVal('colorSurfaceDim'), base.colorSurfaceDim.color)),
      colorSurfaceBright: ColorSurfaceBright(parseColor(findVal('semantic.color.surfaceBright') ?? findVal('colorSurfaceBright'), base.colorSurfaceBright.color)),
      colorSurfaceContainerLowest: ColorSurfaceContainerLowest(parseColor(findVal('semantic.color.surfaceContainerLowest') ?? findVal('colorSurfaceContainerLowest'), base.colorSurfaceContainerLowest.color)),
      colorSurfaceContainerLow: ColorSurfaceContainerLow(parseColor(findVal('semantic.color.surfaceContainerLow') ?? findVal('colorSurfaceContainerLow'), base.colorSurfaceContainerLow.color)),
      colorSurfaceContainer: ColorSurfaceContainer(parseColor(findVal('semantic.color.surfaceContainer') ?? findVal('colorSurfaceContainer'), base.colorSurfaceContainer.color)),
      colorSurfaceContainerHigh: ColorSurfaceContainerHigh(parseColor(findVal('semantic.color.surfaceContainerHigh') ?? findVal('colorSurfaceContainerHigh'), base.colorSurfaceContainerHigh.color)),
      colorSurfaceContainerHighest: ColorSurfaceContainerHighest(parseColor(findVal('semantic.color.surfaceContainerHighest') ?? findVal('colorSurfaceContainerHighest'), base.colorSurfaceContainerHighest.color)),
      colorOnSurfaceVariant: ColorOnSurfaceVariant(parseColor(findVal('semantic.color.onSurfaceVariant') ?? findVal('colorOnSurfaceVariant'), base.colorOnSurfaceVariant.color)),
      colorOutline: ColorOutline(parseColor(findVal('semantic.color.outline') ?? findVal('colorOutline'), base.colorOutline.color)),
      colorOutlineVariant: ColorOutlineVariant(parseColor(findVal('semantic.color.outlineVariant') ?? findVal('colorOutlineVariant'), base.colorOutlineVariant.color)),
      colorShadow: ColorShadow(parseColor(findVal('semantic.color.shadow') ?? findVal('colorShadow'), base.colorShadow.color)),
      colorScrim: ColorScrim(parseColor(findVal('semantic.color.scrim') ?? findVal('colorScrim'), base.colorScrim.color)),
      colorInverseSurface: ColorInverseSurface(parseColor(findVal('semantic.color.inverseSurface') ?? findVal('colorInverseSurface'), base.colorInverseSurface.color)),
      colorOnInverseSurface: ColorOnInverseSurface(parseColor(findVal('semantic.color.onInverseSurface') ?? findVal('colorOnInverseSurface'), colorInverseSurfaceRemote == null ? base.colorOnInverseSurface.color : contrastingOn(parseColor(colorInverseSurfaceRemote, base.colorInverseSurface.color)))),
      colorInversePrimary: ColorInversePrimary(parseColor(findVal('semantic.color.inversePrimary') ?? findVal('colorInversePrimary'), base.colorInversePrimary.color)),
      colorSurfaceTint: ColorSurfaceTint(parseColor(findVal('semantic.color.surfaceTint') ?? findVal('colorSurfaceTint'), base.colorSurfaceTint.color)),
      spacingNone: SpacingNone(parseDouble(findVal('semantic.spacing.none') ?? findVal('spacingNone'), base.spacingNone.value)),
      spacingXs: SpacingXs(parseDouble(findVal('semantic.spacing.xs') ?? findVal('spacingXs'), base.spacingXs.value)),
      spacingSm: SpacingSm(parseDouble(findVal('semantic.spacing.sm') ?? findVal('spacingSm'), base.spacingSm.value)),
      spacingMd: SpacingMd(parseDouble(findVal('semantic.spacing.md') ?? findVal('spacingMd'), base.spacingMd.value)),
      spacingLg: SpacingLg(parseDouble(findVal('semantic.spacing.lg') ?? findVal('spacingLg'), base.spacingLg.value)),
      spacingXl: SpacingXl(parseDouble(findVal('semantic.spacing.xl') ?? findVal('spacingXl'), base.spacingXl.value)),
      shapeNone: ShapeNone(parseDouble(findVal('semantic.shape.none') ?? findVal('shapeNone'), base.shapeNone.value)),
      shapeExtraSmall: ShapeExtraSmall(parseDouble(findVal('semantic.shape.extraSmall') ?? findVal('shapeExtraSmall'), base.shapeExtraSmall.value)),
      shapeSmall: ShapeSmall(parseDouble(findVal('semantic.shape.small') ?? findVal('shapeSmall'), base.shapeSmall.value)),
      shapeMedium: ShapeMedium(parseDouble(findVal('semantic.shape.medium') ?? findVal('shapeMedium'), base.shapeMedium.value)),
      shapeLarge: ShapeLarge(parseDouble(findVal('semantic.shape.large') ?? findVal('shapeLarge'), base.shapeLarge.value)),
      shapeExtraLarge: ShapeExtraLarge(parseDouble(findVal('semantic.shape.extraLarge') ?? findVal('shapeExtraLarge'), base.shapeExtraLarge.value)),
      shapeFull: ShapeFull(parseDouble(findVal('semantic.shape.full') ?? findVal('shapeFull'), base.shapeFull.value)),
      typographyDisplayLarge: TypographyDisplayLarge(parseTextStyle(findVal('semantic.typography.displayLarge') ?? findVal('typographyDisplayLarge'), base.typographyDisplayLarge.style)),
      typographyDisplayMedium: TypographyDisplayMedium(parseTextStyle(findVal('semantic.typography.displayMedium') ?? findVal('typographyDisplayMedium'), base.typographyDisplayMedium.style)),
      typographyDisplaySmall: TypographyDisplaySmall(parseTextStyle(findVal('semantic.typography.displaySmall') ?? findVal('typographyDisplaySmall'), base.typographyDisplaySmall.style)),
      typographyHeadlineLarge: TypographyHeadlineLarge(parseTextStyle(findVal('semantic.typography.headlineLarge') ?? findVal('typographyHeadlineLarge'), base.typographyHeadlineLarge.style)),
      typographyHeadlineMedium: TypographyHeadlineMedium(parseTextStyle(findVal('semantic.typography.headlineMedium') ?? findVal('typographyHeadlineMedium'), base.typographyHeadlineMedium.style)),
      typographyHeadlineSmall: TypographyHeadlineSmall(parseTextStyle(findVal('semantic.typography.headlineSmall') ?? findVal('typographyHeadlineSmall'), base.typographyHeadlineSmall.style)),
      typographyTitleLarge: TypographyTitleLarge(parseTextStyle(findVal('semantic.typography.titleLarge') ?? findVal('typographyTitleLarge'), base.typographyTitleLarge.style)),
      typographyTitleMedium: TypographyTitleMedium(parseTextStyle(findVal('semantic.typography.titleMedium') ?? findVal('typographyTitleMedium'), base.typographyTitleMedium.style)),
      typographyTitleSmall: TypographyTitleSmall(parseTextStyle(findVal('semantic.typography.titleSmall') ?? findVal('typographyTitleSmall'), base.typographyTitleSmall.style)),
      typographyBodyLarge: TypographyBodyLarge(parseTextStyle(findVal('semantic.typography.bodyLarge') ?? findVal('typographyBodyLarge'), base.typographyBodyLarge.style)),
      typographyBodyMedium: TypographyBodyMedium(parseTextStyle(findVal('semantic.typography.bodyMedium') ?? findVal('typographyBodyMedium'), base.typographyBodyMedium.style)),
      typographyBodySmall: TypographyBodySmall(parseTextStyle(findVal('semantic.typography.bodySmall') ?? findVal('typographyBodySmall'), base.typographyBodySmall.style)),
      typographyLabelLarge: TypographyLabelLarge(parseTextStyle(findVal('semantic.typography.labelLarge') ?? findVal('typographyLabelLarge'), base.typographyLabelLarge.style)),
      typographyLabelMedium: TypographyLabelMedium(parseTextStyle(findVal('semantic.typography.labelMedium') ?? findVal('typographyLabelMedium'), base.typographyLabelMedium.style)),
      typographyLabelSmall: TypographyLabelSmall(parseTextStyle(findVal('semantic.typography.labelSmall') ?? findVal('typographyLabelSmall'), base.typographyLabelSmall.style)),
      elevationLevel0: ElevationLevel0(parseDouble(findVal('semantic.elevation.level0') ?? findVal('elevationLevel0'), base.elevationLevel0.value)),
      elevationLevel1: ElevationLevel1(parseDouble(findVal('semantic.elevation.level1') ?? findVal('elevationLevel1'), base.elevationLevel1.value)),
      elevationLevel2: ElevationLevel2(parseDouble(findVal('semantic.elevation.level2') ?? findVal('elevationLevel2'), base.elevationLevel2.value)),
      elevationLevel3: ElevationLevel3(parseDouble(findVal('semantic.elevation.level3') ?? findVal('elevationLevel3'), base.elevationLevel3.value)),
      elevationLevel4: ElevationLevel4(parseDouble(findVal('semantic.elevation.level4') ?? findVal('elevationLevel4'), base.elevationLevel4.value)),
      elevationLevel5: ElevationLevel5(parseDouble(findVal('semantic.elevation.level5') ?? findVal('elevationLevel5'), base.elevationLevel5.value)),
      motionShort1: MotionShort1(parseDuration(findVal('semantic.motion.short1') ?? findVal('motionShort1'), base.motionShort1.duration)),
      motionShort2: MotionShort2(parseDuration(findVal('semantic.motion.short2') ?? findVal('motionShort2'), base.motionShort2.duration)),
      motionShort3: MotionShort3(parseDuration(findVal('semantic.motion.short3') ?? findVal('motionShort3'), base.motionShort3.duration)),
      motionShort4: MotionShort4(parseDuration(findVal('semantic.motion.short4') ?? findVal('motionShort4'), base.motionShort4.duration)),
      motionMedium1: MotionMedium1(parseDuration(findVal('semantic.motion.medium1') ?? findVal('motionMedium1'), base.motionMedium1.duration)),
      motionMedium2: MotionMedium2(parseDuration(findVal('semantic.motion.medium2') ?? findVal('motionMedium2'), base.motionMedium2.duration)),
      motionMedium3: MotionMedium3(parseDuration(findVal('semantic.motion.medium3') ?? findVal('motionMedium3'), base.motionMedium3.duration)),
      motionMedium4: MotionMedium4(parseDuration(findVal('semantic.motion.medium4') ?? findVal('motionMedium4'), base.motionMedium4.duration)),
      motionLong1: MotionLong1(parseDuration(findVal('semantic.motion.long1') ?? findVal('motionLong1'), base.motionLong1.duration)),
      motionLong2: MotionLong2(parseDuration(findVal('semantic.motion.long2') ?? findVal('motionLong2'), base.motionLong2.duration)),
      motionLong3: MotionLong3(parseDuration(findVal('semantic.motion.long3') ?? findVal('motionLong3'), base.motionLong3.duration)),
      motionLong4: MotionLong4(parseDuration(findVal('semantic.motion.long4') ?? findVal('motionLong4'), base.motionLong4.duration)),
      motionExtraLong1: MotionExtraLong1(parseDuration(findVal('semantic.motion.extraLong1') ?? findVal('motionExtraLong1'), base.motionExtraLong1.duration)),
      motionExtraLong2: MotionExtraLong2(parseDuration(findVal('semantic.motion.extraLong2') ?? findVal('motionExtraLong2'), base.motionExtraLong2.duration)),
      motionExtraLong3: MotionExtraLong3(parseDuration(findVal('semantic.motion.extraLong3') ?? findVal('motionExtraLong3'), base.motionExtraLong3.duration)),
      motionExtraLong4: MotionExtraLong4(parseDuration(findVal('semantic.motion.extraLong4') ?? findVal('motionExtraLong4'), base.motionExtraLong4.duration)),
      easingStandard: EasingStandard(parseCurve(findVal('semantic.easing.standard') ?? findVal('easingStandard'), base.easingStandard.curve)),
      easingStandardAccelerate: EasingStandardAccelerate(parseCurve(findVal('semantic.easing.standardAccelerate') ?? findVal('easingStandardAccelerate'), base.easingStandardAccelerate.curve)),
      easingStandardDecelerate: EasingStandardDecelerate(parseCurve(findVal('semantic.easing.standardDecelerate') ?? findVal('easingStandardDecelerate'), base.easingStandardDecelerate.curve)),
      easingEmphasizedAccelerate: EasingEmphasizedAccelerate(parseCurve(findVal('semantic.easing.emphasizedAccelerate') ?? findVal('easingEmphasizedAccelerate'), base.easingEmphasizedAccelerate.curve)),
      easingEmphasizedDecelerate: EasingEmphasizedDecelerate(parseCurve(findVal('semantic.easing.emphasizedDecelerate') ?? findVal('easingEmphasizedDecelerate'), base.easingEmphasizedDecelerate.curve)),
    );
  }

  Color resolveColor(ColorToken token) {
    return switch (token) {
      ColorPrimary() => colorPrimary.color,
      ColorOnPrimary() => colorOnPrimary.color,
      ColorPrimaryContainer() => colorPrimaryContainer.color,
      ColorOnPrimaryContainer() => colorOnPrimaryContainer.color,
      ColorPrimaryFixed() => colorPrimaryFixed.color,
      ColorPrimaryFixedDim() => colorPrimaryFixedDim.color,
      ColorOnPrimaryFixed() => colorOnPrimaryFixed.color,
      ColorOnPrimaryFixedVariant() => colorOnPrimaryFixedVariant.color,
      ColorSecondary() => colorSecondary.color,
      ColorOnSecondary() => colorOnSecondary.color,
      ColorSecondaryContainer() => colorSecondaryContainer.color,
      ColorOnSecondaryContainer() => colorOnSecondaryContainer.color,
      ColorSecondaryFixed() => colorSecondaryFixed.color,
      ColorSecondaryFixedDim() => colorSecondaryFixedDim.color,
      ColorOnSecondaryFixed() => colorOnSecondaryFixed.color,
      ColorOnSecondaryFixedVariant() => colorOnSecondaryFixedVariant.color,
      ColorTertiary() => colorTertiary.color,
      ColorOnTertiary() => colorOnTertiary.color,
      ColorTertiaryContainer() => colorTertiaryContainer.color,
      ColorOnTertiaryContainer() => colorOnTertiaryContainer.color,
      ColorTertiaryFixed() => colorTertiaryFixed.color,
      ColorTertiaryFixedDim() => colorTertiaryFixedDim.color,
      ColorOnTertiaryFixed() => colorOnTertiaryFixed.color,
      ColorOnTertiaryFixedVariant() => colorOnTertiaryFixedVariant.color,
      ColorError() => colorError.color,
      ColorOnError() => colorOnError.color,
      ColorErrorContainer() => colorErrorContainer.color,
      ColorOnErrorContainer() => colorOnErrorContainer.color,
      ColorSurface() => colorSurface.color,
      ColorOnSurface() => colorOnSurface.color,
      ColorSurfaceDim() => colorSurfaceDim.color,
      ColorSurfaceBright() => colorSurfaceBright.color,
      ColorSurfaceContainerLowest() => colorSurfaceContainerLowest.color,
      ColorSurfaceContainerLow() => colorSurfaceContainerLow.color,
      ColorSurfaceContainer() => colorSurfaceContainer.color,
      ColorSurfaceContainerHigh() => colorSurfaceContainerHigh.color,
      ColorSurfaceContainerHighest() => colorSurfaceContainerHighest.color,
      ColorOnSurfaceVariant() => colorOnSurfaceVariant.color,
      ColorOutline() => colorOutline.color,
      ColorOutlineVariant() => colorOutlineVariant.color,
      ColorShadow() => colorShadow.color,
      ColorScrim() => colorScrim.color,
      ColorInverseSurface() => colorInverseSurface.color,
      ColorOnInverseSurface() => colorOnInverseSurface.color,
      ColorInversePrimary() => colorInversePrimary.color,
      ColorSurfaceTint() => colorSurfaceTint.color,
    };
  }

  double resolveSpacing(SpacingToken token) {
    return switch (token) {
      SpacingNone() => spacingNone.value,
      SpacingXs() => spacingXs.value,
      SpacingSm() => spacingSm.value,
      SpacingMd() => spacingMd.value,
      SpacingLg() => spacingLg.value,
      SpacingXl() => spacingXl.value,
    };
  }

  double resolveShape(ShapeToken token) {
    return switch (token) {
      ShapeNone() => shapeNone.value,
      ShapeExtraSmall() => shapeExtraSmall.value,
      ShapeSmall() => shapeSmall.value,
      ShapeMedium() => shapeMedium.value,
      ShapeLarge() => shapeLarge.value,
      ShapeExtraLarge() => shapeExtraLarge.value,
      ShapeFull() => shapeFull.value,
    };
  }

  TextStyle resolveTypography(TypographyToken token) {
    return switch (token) {
      TypographyDisplayLarge() => typographyDisplayLarge.style,
      TypographyDisplayMedium() => typographyDisplayMedium.style,
      TypographyDisplaySmall() => typographyDisplaySmall.style,
      TypographyHeadlineLarge() => typographyHeadlineLarge.style,
      TypographyHeadlineMedium() => typographyHeadlineMedium.style,
      TypographyHeadlineSmall() => typographyHeadlineSmall.style,
      TypographyTitleLarge() => typographyTitleLarge.style,
      TypographyTitleMedium() => typographyTitleMedium.style,
      TypographyTitleSmall() => typographyTitleSmall.style,
      TypographyBodyLarge() => typographyBodyLarge.style,
      TypographyBodyMedium() => typographyBodyMedium.style,
      TypographyBodySmall() => typographyBodySmall.style,
      TypographyLabelLarge() => typographyLabelLarge.style,
      TypographyLabelMedium() => typographyLabelMedium.style,
      TypographyLabelSmall() => typographyLabelSmall.style,
    };
  }

  double resolveElevation(ElevationToken token) {
    return switch (token) {
      ElevationLevel0() => elevationLevel0.value,
      ElevationLevel1() => elevationLevel1.value,
      ElevationLevel2() => elevationLevel2.value,
      ElevationLevel3() => elevationLevel3.value,
      ElevationLevel4() => elevationLevel4.value,
      ElevationLevel5() => elevationLevel5.value,
    };
  }

  Duration resolveMotion(MotionToken token) {
    return switch (token) {
      MotionShort1() => motionShort1.duration,
      MotionShort2() => motionShort2.duration,
      MotionShort3() => motionShort3.duration,
      MotionShort4() => motionShort4.duration,
      MotionMedium1() => motionMedium1.duration,
      MotionMedium2() => motionMedium2.duration,
      MotionMedium3() => motionMedium3.duration,
      MotionMedium4() => motionMedium4.duration,
      MotionLong1() => motionLong1.duration,
      MotionLong2() => motionLong2.duration,
      MotionLong3() => motionLong3.duration,
      MotionLong4() => motionLong4.duration,
      MotionExtraLong1() => motionExtraLong1.duration,
      MotionExtraLong2() => motionExtraLong2.duration,
      MotionExtraLong3() => motionExtraLong3.duration,
      MotionExtraLong4() => motionExtraLong4.duration,
    };
  }

  Curve resolveEasing(EasingToken token) {
    return switch (token) {
      EasingStandard() => easingStandard.curve,
      EasingStandardAccelerate() => easingStandardAccelerate.curve,
      EasingStandardDecelerate() => easingStandardDecelerate.curve,
      EasingEmphasizedAccelerate() => easingEmphasizedAccelerate.curve,
      EasingEmphasizedDecelerate() => easingEmphasizedDecelerate.curve,
    };
  }

  @override
  MfeDesignTokens copyWith({
    ColorPrimary? colorPrimary,
    ColorOnPrimary? colorOnPrimary,
    ColorPrimaryContainer? colorPrimaryContainer,
    ColorOnPrimaryContainer? colorOnPrimaryContainer,
    ColorPrimaryFixed? colorPrimaryFixed,
    ColorPrimaryFixedDim? colorPrimaryFixedDim,
    ColorOnPrimaryFixed? colorOnPrimaryFixed,
    ColorOnPrimaryFixedVariant? colorOnPrimaryFixedVariant,
    ColorSecondary? colorSecondary,
    ColorOnSecondary? colorOnSecondary,
    ColorSecondaryContainer? colorSecondaryContainer,
    ColorOnSecondaryContainer? colorOnSecondaryContainer,
    ColorSecondaryFixed? colorSecondaryFixed,
    ColorSecondaryFixedDim? colorSecondaryFixedDim,
    ColorOnSecondaryFixed? colorOnSecondaryFixed,
    ColorOnSecondaryFixedVariant? colorOnSecondaryFixedVariant,
    ColorTertiary? colorTertiary,
    ColorOnTertiary? colorOnTertiary,
    ColorTertiaryContainer? colorTertiaryContainer,
    ColorOnTertiaryContainer? colorOnTertiaryContainer,
    ColorTertiaryFixed? colorTertiaryFixed,
    ColorTertiaryFixedDim? colorTertiaryFixedDim,
    ColorOnTertiaryFixed? colorOnTertiaryFixed,
    ColorOnTertiaryFixedVariant? colorOnTertiaryFixedVariant,
    ColorError? colorError,
    ColorOnError? colorOnError,
    ColorErrorContainer? colorErrorContainer,
    ColorOnErrorContainer? colorOnErrorContainer,
    ColorSurface? colorSurface,
    ColorOnSurface? colorOnSurface,
    ColorSurfaceDim? colorSurfaceDim,
    ColorSurfaceBright? colorSurfaceBright,
    ColorSurfaceContainerLowest? colorSurfaceContainerLowest,
    ColorSurfaceContainerLow? colorSurfaceContainerLow,
    ColorSurfaceContainer? colorSurfaceContainer,
    ColorSurfaceContainerHigh? colorSurfaceContainerHigh,
    ColorSurfaceContainerHighest? colorSurfaceContainerHighest,
    ColorOnSurfaceVariant? colorOnSurfaceVariant,
    ColorOutline? colorOutline,
    ColorOutlineVariant? colorOutlineVariant,
    ColorShadow? colorShadow,
    ColorScrim? colorScrim,
    ColorInverseSurface? colorInverseSurface,
    ColorOnInverseSurface? colorOnInverseSurface,
    ColorInversePrimary? colorInversePrimary,
    ColorSurfaceTint? colorSurfaceTint,
    SpacingNone? spacingNone,
    SpacingXs? spacingXs,
    SpacingSm? spacingSm,
    SpacingMd? spacingMd,
    SpacingLg? spacingLg,
    SpacingXl? spacingXl,
    ShapeNone? shapeNone,
    ShapeExtraSmall? shapeExtraSmall,
    ShapeSmall? shapeSmall,
    ShapeMedium? shapeMedium,
    ShapeLarge? shapeLarge,
    ShapeExtraLarge? shapeExtraLarge,
    ShapeFull? shapeFull,
    TypographyDisplayLarge? typographyDisplayLarge,
    TypographyDisplayMedium? typographyDisplayMedium,
    TypographyDisplaySmall? typographyDisplaySmall,
    TypographyHeadlineLarge? typographyHeadlineLarge,
    TypographyHeadlineMedium? typographyHeadlineMedium,
    TypographyHeadlineSmall? typographyHeadlineSmall,
    TypographyTitleLarge? typographyTitleLarge,
    TypographyTitleMedium? typographyTitleMedium,
    TypographyTitleSmall? typographyTitleSmall,
    TypographyBodyLarge? typographyBodyLarge,
    TypographyBodyMedium? typographyBodyMedium,
    TypographyBodySmall? typographyBodySmall,
    TypographyLabelLarge? typographyLabelLarge,
    TypographyLabelMedium? typographyLabelMedium,
    TypographyLabelSmall? typographyLabelSmall,
    ElevationLevel0? elevationLevel0,
    ElevationLevel1? elevationLevel1,
    ElevationLevel2? elevationLevel2,
    ElevationLevel3? elevationLevel3,
    ElevationLevel4? elevationLevel4,
    ElevationLevel5? elevationLevel5,
    MotionShort1? motionShort1,
    MotionShort2? motionShort2,
    MotionShort3? motionShort3,
    MotionShort4? motionShort4,
    MotionMedium1? motionMedium1,
    MotionMedium2? motionMedium2,
    MotionMedium3? motionMedium3,
    MotionMedium4? motionMedium4,
    MotionLong1? motionLong1,
    MotionLong2? motionLong2,
    MotionLong3? motionLong3,
    MotionLong4? motionLong4,
    MotionExtraLong1? motionExtraLong1,
    MotionExtraLong2? motionExtraLong2,
    MotionExtraLong3? motionExtraLong3,
    MotionExtraLong4? motionExtraLong4,
    EasingStandard? easingStandard,
    EasingStandardAccelerate? easingStandardAccelerate,
    EasingStandardDecelerate? easingStandardDecelerate,
    EasingEmphasizedAccelerate? easingEmphasizedAccelerate,
    EasingEmphasizedDecelerate? easingEmphasizedDecelerate,
  }) {
    return MfeDesignTokens(
      colorPrimary: colorPrimary ?? this.colorPrimary,
      colorOnPrimary: colorOnPrimary ?? this.colorOnPrimary,
      colorPrimaryContainer: colorPrimaryContainer ?? this.colorPrimaryContainer,
      colorOnPrimaryContainer: colorOnPrimaryContainer ?? this.colorOnPrimaryContainer,
      colorPrimaryFixed: colorPrimaryFixed ?? this.colorPrimaryFixed,
      colorPrimaryFixedDim: colorPrimaryFixedDim ?? this.colorPrimaryFixedDim,
      colorOnPrimaryFixed: colorOnPrimaryFixed ?? this.colorOnPrimaryFixed,
      colorOnPrimaryFixedVariant: colorOnPrimaryFixedVariant ?? this.colorOnPrimaryFixedVariant,
      colorSecondary: colorSecondary ?? this.colorSecondary,
      colorOnSecondary: colorOnSecondary ?? this.colorOnSecondary,
      colorSecondaryContainer: colorSecondaryContainer ?? this.colorSecondaryContainer,
      colorOnSecondaryContainer: colorOnSecondaryContainer ?? this.colorOnSecondaryContainer,
      colorSecondaryFixed: colorSecondaryFixed ?? this.colorSecondaryFixed,
      colorSecondaryFixedDim: colorSecondaryFixedDim ?? this.colorSecondaryFixedDim,
      colorOnSecondaryFixed: colorOnSecondaryFixed ?? this.colorOnSecondaryFixed,
      colorOnSecondaryFixedVariant: colorOnSecondaryFixedVariant ?? this.colorOnSecondaryFixedVariant,
      colorTertiary: colorTertiary ?? this.colorTertiary,
      colorOnTertiary: colorOnTertiary ?? this.colorOnTertiary,
      colorTertiaryContainer: colorTertiaryContainer ?? this.colorTertiaryContainer,
      colorOnTertiaryContainer: colorOnTertiaryContainer ?? this.colorOnTertiaryContainer,
      colorTertiaryFixed: colorTertiaryFixed ?? this.colorTertiaryFixed,
      colorTertiaryFixedDim: colorTertiaryFixedDim ?? this.colorTertiaryFixedDim,
      colorOnTertiaryFixed: colorOnTertiaryFixed ?? this.colorOnTertiaryFixed,
      colorOnTertiaryFixedVariant: colorOnTertiaryFixedVariant ?? this.colorOnTertiaryFixedVariant,
      colorError: colorError ?? this.colorError,
      colorOnError: colorOnError ?? this.colorOnError,
      colorErrorContainer: colorErrorContainer ?? this.colorErrorContainer,
      colorOnErrorContainer: colorOnErrorContainer ?? this.colorOnErrorContainer,
      colorSurface: colorSurface ?? this.colorSurface,
      colorOnSurface: colorOnSurface ?? this.colorOnSurface,
      colorSurfaceDim: colorSurfaceDim ?? this.colorSurfaceDim,
      colorSurfaceBright: colorSurfaceBright ?? this.colorSurfaceBright,
      colorSurfaceContainerLowest: colorSurfaceContainerLowest ?? this.colorSurfaceContainerLowest,
      colorSurfaceContainerLow: colorSurfaceContainerLow ?? this.colorSurfaceContainerLow,
      colorSurfaceContainer: colorSurfaceContainer ?? this.colorSurfaceContainer,
      colorSurfaceContainerHigh: colorSurfaceContainerHigh ?? this.colorSurfaceContainerHigh,
      colorSurfaceContainerHighest: colorSurfaceContainerHighest ?? this.colorSurfaceContainerHighest,
      colorOnSurfaceVariant: colorOnSurfaceVariant ?? this.colorOnSurfaceVariant,
      colorOutline: colorOutline ?? this.colorOutline,
      colorOutlineVariant: colorOutlineVariant ?? this.colorOutlineVariant,
      colorShadow: colorShadow ?? this.colorShadow,
      colorScrim: colorScrim ?? this.colorScrim,
      colorInverseSurface: colorInverseSurface ?? this.colorInverseSurface,
      colorOnInverseSurface: colorOnInverseSurface ?? this.colorOnInverseSurface,
      colorInversePrimary: colorInversePrimary ?? this.colorInversePrimary,
      colorSurfaceTint: colorSurfaceTint ?? this.colorSurfaceTint,
      spacingNone: spacingNone ?? this.spacingNone,
      spacingXs: spacingXs ?? this.spacingXs,
      spacingSm: spacingSm ?? this.spacingSm,
      spacingMd: spacingMd ?? this.spacingMd,
      spacingLg: spacingLg ?? this.spacingLg,
      spacingXl: spacingXl ?? this.spacingXl,
      shapeNone: shapeNone ?? this.shapeNone,
      shapeExtraSmall: shapeExtraSmall ?? this.shapeExtraSmall,
      shapeSmall: shapeSmall ?? this.shapeSmall,
      shapeMedium: shapeMedium ?? this.shapeMedium,
      shapeLarge: shapeLarge ?? this.shapeLarge,
      shapeExtraLarge: shapeExtraLarge ?? this.shapeExtraLarge,
      shapeFull: shapeFull ?? this.shapeFull,
      typographyDisplayLarge: typographyDisplayLarge ?? this.typographyDisplayLarge,
      typographyDisplayMedium: typographyDisplayMedium ?? this.typographyDisplayMedium,
      typographyDisplaySmall: typographyDisplaySmall ?? this.typographyDisplaySmall,
      typographyHeadlineLarge: typographyHeadlineLarge ?? this.typographyHeadlineLarge,
      typographyHeadlineMedium: typographyHeadlineMedium ?? this.typographyHeadlineMedium,
      typographyHeadlineSmall: typographyHeadlineSmall ?? this.typographyHeadlineSmall,
      typographyTitleLarge: typographyTitleLarge ?? this.typographyTitleLarge,
      typographyTitleMedium: typographyTitleMedium ?? this.typographyTitleMedium,
      typographyTitleSmall: typographyTitleSmall ?? this.typographyTitleSmall,
      typographyBodyLarge: typographyBodyLarge ?? this.typographyBodyLarge,
      typographyBodyMedium: typographyBodyMedium ?? this.typographyBodyMedium,
      typographyBodySmall: typographyBodySmall ?? this.typographyBodySmall,
      typographyLabelLarge: typographyLabelLarge ?? this.typographyLabelLarge,
      typographyLabelMedium: typographyLabelMedium ?? this.typographyLabelMedium,
      typographyLabelSmall: typographyLabelSmall ?? this.typographyLabelSmall,
      elevationLevel0: elevationLevel0 ?? this.elevationLevel0,
      elevationLevel1: elevationLevel1 ?? this.elevationLevel1,
      elevationLevel2: elevationLevel2 ?? this.elevationLevel2,
      elevationLevel3: elevationLevel3 ?? this.elevationLevel3,
      elevationLevel4: elevationLevel4 ?? this.elevationLevel4,
      elevationLevel5: elevationLevel5 ?? this.elevationLevel5,
      motionShort1: motionShort1 ?? this.motionShort1,
      motionShort2: motionShort2 ?? this.motionShort2,
      motionShort3: motionShort3 ?? this.motionShort3,
      motionShort4: motionShort4 ?? this.motionShort4,
      motionMedium1: motionMedium1 ?? this.motionMedium1,
      motionMedium2: motionMedium2 ?? this.motionMedium2,
      motionMedium3: motionMedium3 ?? this.motionMedium3,
      motionMedium4: motionMedium4 ?? this.motionMedium4,
      motionLong1: motionLong1 ?? this.motionLong1,
      motionLong2: motionLong2 ?? this.motionLong2,
      motionLong3: motionLong3 ?? this.motionLong3,
      motionLong4: motionLong4 ?? this.motionLong4,
      motionExtraLong1: motionExtraLong1 ?? this.motionExtraLong1,
      motionExtraLong2: motionExtraLong2 ?? this.motionExtraLong2,
      motionExtraLong3: motionExtraLong3 ?? this.motionExtraLong3,
      motionExtraLong4: motionExtraLong4 ?? this.motionExtraLong4,
      easingStandard: easingStandard ?? this.easingStandard,
      easingStandardAccelerate: easingStandardAccelerate ?? this.easingStandardAccelerate,
      easingStandardDecelerate: easingStandardDecelerate ?? this.easingStandardDecelerate,
      easingEmphasizedAccelerate: easingEmphasizedAccelerate ?? this.easingEmphasizedAccelerate,
      easingEmphasizedDecelerate: easingEmphasizedDecelerate ?? this.easingEmphasizedDecelerate,
    );
  }

  @override
  MfeDesignTokens lerp(ThemeExtension<MfeDesignTokens>? other, double t) {
    if (other is! MfeDesignTokens) {
      return this;
    }
    return MfeDesignTokens(
      colorPrimary: ColorPrimary(Color.lerp(this.colorPrimary.color, other.colorPrimary.color, t)!),
      colorOnPrimary: ColorOnPrimary(Color.lerp(this.colorOnPrimary.color, other.colorOnPrimary.color, t)!),
      colorPrimaryContainer: ColorPrimaryContainer(Color.lerp(this.colorPrimaryContainer.color, other.colorPrimaryContainer.color, t)!),
      colorOnPrimaryContainer: ColorOnPrimaryContainer(Color.lerp(this.colorOnPrimaryContainer.color, other.colorOnPrimaryContainer.color, t)!),
      colorPrimaryFixed: ColorPrimaryFixed(Color.lerp(this.colorPrimaryFixed.color, other.colorPrimaryFixed.color, t)!),
      colorPrimaryFixedDim: ColorPrimaryFixedDim(Color.lerp(this.colorPrimaryFixedDim.color, other.colorPrimaryFixedDim.color, t)!),
      colorOnPrimaryFixed: ColorOnPrimaryFixed(Color.lerp(this.colorOnPrimaryFixed.color, other.colorOnPrimaryFixed.color, t)!),
      colorOnPrimaryFixedVariant: ColorOnPrimaryFixedVariant(Color.lerp(this.colorOnPrimaryFixedVariant.color, other.colorOnPrimaryFixedVariant.color, t)!),
      colorSecondary: ColorSecondary(Color.lerp(this.colorSecondary.color, other.colorSecondary.color, t)!),
      colorOnSecondary: ColorOnSecondary(Color.lerp(this.colorOnSecondary.color, other.colorOnSecondary.color, t)!),
      colorSecondaryContainer: ColorSecondaryContainer(Color.lerp(this.colorSecondaryContainer.color, other.colorSecondaryContainer.color, t)!),
      colorOnSecondaryContainer: ColorOnSecondaryContainer(Color.lerp(this.colorOnSecondaryContainer.color, other.colorOnSecondaryContainer.color, t)!),
      colorSecondaryFixed: ColorSecondaryFixed(Color.lerp(this.colorSecondaryFixed.color, other.colorSecondaryFixed.color, t)!),
      colorSecondaryFixedDim: ColorSecondaryFixedDim(Color.lerp(this.colorSecondaryFixedDim.color, other.colorSecondaryFixedDim.color, t)!),
      colorOnSecondaryFixed: ColorOnSecondaryFixed(Color.lerp(this.colorOnSecondaryFixed.color, other.colorOnSecondaryFixed.color, t)!),
      colorOnSecondaryFixedVariant: ColorOnSecondaryFixedVariant(Color.lerp(this.colorOnSecondaryFixedVariant.color, other.colorOnSecondaryFixedVariant.color, t)!),
      colorTertiary: ColorTertiary(Color.lerp(this.colorTertiary.color, other.colorTertiary.color, t)!),
      colorOnTertiary: ColorOnTertiary(Color.lerp(this.colorOnTertiary.color, other.colorOnTertiary.color, t)!),
      colorTertiaryContainer: ColorTertiaryContainer(Color.lerp(this.colorTertiaryContainer.color, other.colorTertiaryContainer.color, t)!),
      colorOnTertiaryContainer: ColorOnTertiaryContainer(Color.lerp(this.colorOnTertiaryContainer.color, other.colorOnTertiaryContainer.color, t)!),
      colorTertiaryFixed: ColorTertiaryFixed(Color.lerp(this.colorTertiaryFixed.color, other.colorTertiaryFixed.color, t)!),
      colorTertiaryFixedDim: ColorTertiaryFixedDim(Color.lerp(this.colorTertiaryFixedDim.color, other.colorTertiaryFixedDim.color, t)!),
      colorOnTertiaryFixed: ColorOnTertiaryFixed(Color.lerp(this.colorOnTertiaryFixed.color, other.colorOnTertiaryFixed.color, t)!),
      colorOnTertiaryFixedVariant: ColorOnTertiaryFixedVariant(Color.lerp(this.colorOnTertiaryFixedVariant.color, other.colorOnTertiaryFixedVariant.color, t)!),
      colorError: ColorError(Color.lerp(this.colorError.color, other.colorError.color, t)!),
      colorOnError: ColorOnError(Color.lerp(this.colorOnError.color, other.colorOnError.color, t)!),
      colorErrorContainer: ColorErrorContainer(Color.lerp(this.colorErrorContainer.color, other.colorErrorContainer.color, t)!),
      colorOnErrorContainer: ColorOnErrorContainer(Color.lerp(this.colorOnErrorContainer.color, other.colorOnErrorContainer.color, t)!),
      colorSurface: ColorSurface(Color.lerp(this.colorSurface.color, other.colorSurface.color, t)!),
      colorOnSurface: ColorOnSurface(Color.lerp(this.colorOnSurface.color, other.colorOnSurface.color, t)!),
      colorSurfaceDim: ColorSurfaceDim(Color.lerp(this.colorSurfaceDim.color, other.colorSurfaceDim.color, t)!),
      colorSurfaceBright: ColorSurfaceBright(Color.lerp(this.colorSurfaceBright.color, other.colorSurfaceBright.color, t)!),
      colorSurfaceContainerLowest: ColorSurfaceContainerLowest(Color.lerp(this.colorSurfaceContainerLowest.color, other.colorSurfaceContainerLowest.color, t)!),
      colorSurfaceContainerLow: ColorSurfaceContainerLow(Color.lerp(this.colorSurfaceContainerLow.color, other.colorSurfaceContainerLow.color, t)!),
      colorSurfaceContainer: ColorSurfaceContainer(Color.lerp(this.colorSurfaceContainer.color, other.colorSurfaceContainer.color, t)!),
      colorSurfaceContainerHigh: ColorSurfaceContainerHigh(Color.lerp(this.colorSurfaceContainerHigh.color, other.colorSurfaceContainerHigh.color, t)!),
      colorSurfaceContainerHighest: ColorSurfaceContainerHighest(Color.lerp(this.colorSurfaceContainerHighest.color, other.colorSurfaceContainerHighest.color, t)!),
      colorOnSurfaceVariant: ColorOnSurfaceVariant(Color.lerp(this.colorOnSurfaceVariant.color, other.colorOnSurfaceVariant.color, t)!),
      colorOutline: ColorOutline(Color.lerp(this.colorOutline.color, other.colorOutline.color, t)!),
      colorOutlineVariant: ColorOutlineVariant(Color.lerp(this.colorOutlineVariant.color, other.colorOutlineVariant.color, t)!),
      colorShadow: ColorShadow(Color.lerp(this.colorShadow.color, other.colorShadow.color, t)!),
      colorScrim: ColorScrim(Color.lerp(this.colorScrim.color, other.colorScrim.color, t)!),
      colorInverseSurface: ColorInverseSurface(Color.lerp(this.colorInverseSurface.color, other.colorInverseSurface.color, t)!),
      colorOnInverseSurface: ColorOnInverseSurface(Color.lerp(this.colorOnInverseSurface.color, other.colorOnInverseSurface.color, t)!),
      colorInversePrimary: ColorInversePrimary(Color.lerp(this.colorInversePrimary.color, other.colorInversePrimary.color, t)!),
      colorSurfaceTint: ColorSurfaceTint(Color.lerp(this.colorSurfaceTint.color, other.colorSurfaceTint.color, t)!),
      spacingNone: SpacingNone(ui.lerpDouble(this.spacingNone.value, other.spacingNone.value, t)!),
      spacingXs: SpacingXs(ui.lerpDouble(this.spacingXs.value, other.spacingXs.value, t)!),
      spacingSm: SpacingSm(ui.lerpDouble(this.spacingSm.value, other.spacingSm.value, t)!),
      spacingMd: SpacingMd(ui.lerpDouble(this.spacingMd.value, other.spacingMd.value, t)!),
      spacingLg: SpacingLg(ui.lerpDouble(this.spacingLg.value, other.spacingLg.value, t)!),
      spacingXl: SpacingXl(ui.lerpDouble(this.spacingXl.value, other.spacingXl.value, t)!),
      shapeNone: ShapeNone(ui.lerpDouble(this.shapeNone.value, other.shapeNone.value, t)!),
      shapeExtraSmall: ShapeExtraSmall(ui.lerpDouble(this.shapeExtraSmall.value, other.shapeExtraSmall.value, t)!),
      shapeSmall: ShapeSmall(ui.lerpDouble(this.shapeSmall.value, other.shapeSmall.value, t)!),
      shapeMedium: ShapeMedium(ui.lerpDouble(this.shapeMedium.value, other.shapeMedium.value, t)!),
      shapeLarge: ShapeLarge(ui.lerpDouble(this.shapeLarge.value, other.shapeLarge.value, t)!),
      shapeExtraLarge: ShapeExtraLarge(ui.lerpDouble(this.shapeExtraLarge.value, other.shapeExtraLarge.value, t)!),
      shapeFull: ShapeFull(ui.lerpDouble(this.shapeFull.value, other.shapeFull.value, t)!),
      typographyDisplayLarge: TypographyDisplayLarge(TextStyle.lerp(this.typographyDisplayLarge.style, other.typographyDisplayLarge.style, t)!),
      typographyDisplayMedium: TypographyDisplayMedium(TextStyle.lerp(this.typographyDisplayMedium.style, other.typographyDisplayMedium.style, t)!),
      typographyDisplaySmall: TypographyDisplaySmall(TextStyle.lerp(this.typographyDisplaySmall.style, other.typographyDisplaySmall.style, t)!),
      typographyHeadlineLarge: TypographyHeadlineLarge(TextStyle.lerp(this.typographyHeadlineLarge.style, other.typographyHeadlineLarge.style, t)!),
      typographyHeadlineMedium: TypographyHeadlineMedium(TextStyle.lerp(this.typographyHeadlineMedium.style, other.typographyHeadlineMedium.style, t)!),
      typographyHeadlineSmall: TypographyHeadlineSmall(TextStyle.lerp(this.typographyHeadlineSmall.style, other.typographyHeadlineSmall.style, t)!),
      typographyTitleLarge: TypographyTitleLarge(TextStyle.lerp(this.typographyTitleLarge.style, other.typographyTitleLarge.style, t)!),
      typographyTitleMedium: TypographyTitleMedium(TextStyle.lerp(this.typographyTitleMedium.style, other.typographyTitleMedium.style, t)!),
      typographyTitleSmall: TypographyTitleSmall(TextStyle.lerp(this.typographyTitleSmall.style, other.typographyTitleSmall.style, t)!),
      typographyBodyLarge: TypographyBodyLarge(TextStyle.lerp(this.typographyBodyLarge.style, other.typographyBodyLarge.style, t)!),
      typographyBodyMedium: TypographyBodyMedium(TextStyle.lerp(this.typographyBodyMedium.style, other.typographyBodyMedium.style, t)!),
      typographyBodySmall: TypographyBodySmall(TextStyle.lerp(this.typographyBodySmall.style, other.typographyBodySmall.style, t)!),
      typographyLabelLarge: TypographyLabelLarge(TextStyle.lerp(this.typographyLabelLarge.style, other.typographyLabelLarge.style, t)!),
      typographyLabelMedium: TypographyLabelMedium(TextStyle.lerp(this.typographyLabelMedium.style, other.typographyLabelMedium.style, t)!),
      typographyLabelSmall: TypographyLabelSmall(TextStyle.lerp(this.typographyLabelSmall.style, other.typographyLabelSmall.style, t)!),
      elevationLevel0: ElevationLevel0(ui.lerpDouble(this.elevationLevel0.value, other.elevationLevel0.value, t)!),
      elevationLevel1: ElevationLevel1(ui.lerpDouble(this.elevationLevel1.value, other.elevationLevel1.value, t)!),
      elevationLevel2: ElevationLevel2(ui.lerpDouble(this.elevationLevel2.value, other.elevationLevel2.value, t)!),
      elevationLevel3: ElevationLevel3(ui.lerpDouble(this.elevationLevel3.value, other.elevationLevel3.value, t)!),
      elevationLevel4: ElevationLevel4(ui.lerpDouble(this.elevationLevel4.value, other.elevationLevel4.value, t)!),
      elevationLevel5: ElevationLevel5(ui.lerpDouble(this.elevationLevel5.value, other.elevationLevel5.value, t)!),
      motionShort1: MotionShort1(Duration(microseconds: ui.lerpDouble(this.motionShort1.duration.inMicroseconds, other.motionShort1.duration.inMicroseconds, t)!.round())),
      motionShort2: MotionShort2(Duration(microseconds: ui.lerpDouble(this.motionShort2.duration.inMicroseconds, other.motionShort2.duration.inMicroseconds, t)!.round())),
      motionShort3: MotionShort3(Duration(microseconds: ui.lerpDouble(this.motionShort3.duration.inMicroseconds, other.motionShort3.duration.inMicroseconds, t)!.round())),
      motionShort4: MotionShort4(Duration(microseconds: ui.lerpDouble(this.motionShort4.duration.inMicroseconds, other.motionShort4.duration.inMicroseconds, t)!.round())),
      motionMedium1: MotionMedium1(Duration(microseconds: ui.lerpDouble(this.motionMedium1.duration.inMicroseconds, other.motionMedium1.duration.inMicroseconds, t)!.round())),
      motionMedium2: MotionMedium2(Duration(microseconds: ui.lerpDouble(this.motionMedium2.duration.inMicroseconds, other.motionMedium2.duration.inMicroseconds, t)!.round())),
      motionMedium3: MotionMedium3(Duration(microseconds: ui.lerpDouble(this.motionMedium3.duration.inMicroseconds, other.motionMedium3.duration.inMicroseconds, t)!.round())),
      motionMedium4: MotionMedium4(Duration(microseconds: ui.lerpDouble(this.motionMedium4.duration.inMicroseconds, other.motionMedium4.duration.inMicroseconds, t)!.round())),
      motionLong1: MotionLong1(Duration(microseconds: ui.lerpDouble(this.motionLong1.duration.inMicroseconds, other.motionLong1.duration.inMicroseconds, t)!.round())),
      motionLong2: MotionLong2(Duration(microseconds: ui.lerpDouble(this.motionLong2.duration.inMicroseconds, other.motionLong2.duration.inMicroseconds, t)!.round())),
      motionLong3: MotionLong3(Duration(microseconds: ui.lerpDouble(this.motionLong3.duration.inMicroseconds, other.motionLong3.duration.inMicroseconds, t)!.round())),
      motionLong4: MotionLong4(Duration(microseconds: ui.lerpDouble(this.motionLong4.duration.inMicroseconds, other.motionLong4.duration.inMicroseconds, t)!.round())),
      motionExtraLong1: MotionExtraLong1(Duration(microseconds: ui.lerpDouble(this.motionExtraLong1.duration.inMicroseconds, other.motionExtraLong1.duration.inMicroseconds, t)!.round())),
      motionExtraLong2: MotionExtraLong2(Duration(microseconds: ui.lerpDouble(this.motionExtraLong2.duration.inMicroseconds, other.motionExtraLong2.duration.inMicroseconds, t)!.round())),
      motionExtraLong3: MotionExtraLong3(Duration(microseconds: ui.lerpDouble(this.motionExtraLong3.duration.inMicroseconds, other.motionExtraLong3.duration.inMicroseconds, t)!.round())),
      motionExtraLong4: MotionExtraLong4(Duration(microseconds: ui.lerpDouble(this.motionExtraLong4.duration.inMicroseconds, other.motionExtraLong4.duration.inMicroseconds, t)!.round())),
      easingStandard: EasingStandard(t < 0.5 ? this.easingStandard.curve : other.easingStandard.curve),
      easingStandardAccelerate: EasingStandardAccelerate(t < 0.5 ? this.easingStandardAccelerate.curve : other.easingStandardAccelerate.curve),
      easingStandardDecelerate: EasingStandardDecelerate(t < 0.5 ? this.easingStandardDecelerate.curve : other.easingStandardDecelerate.curve),
      easingEmphasizedAccelerate: EasingEmphasizedAccelerate(t < 0.5 ? this.easingEmphasizedAccelerate.curve : other.easingEmphasizedAccelerate.curve),
      easingEmphasizedDecelerate: EasingEmphasizedDecelerate(t < 0.5 ? this.easingEmphasizedDecelerate.curve : other.easingEmphasizedDecelerate.curve),
    );
  }
}

extension MfeDesignTokensBuildContext on BuildContext {
  MfeDesignTokens get tokens =>
      Theme.of(this).extension<MfeDesignTokens>() ?? MfeDesignTokens.baseline();
}
