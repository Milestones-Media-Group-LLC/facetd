// GENERATED CODE - DO NOT MODIFY BY HAND

import 'package:facetd_tokens_core/ir.dart';

final class CssTypography {
  final String? fontFamily;
  final List<String> fontFamilyFallback;
  final double? fontSizePx;
  final int? fontWeight;
  final double? lineHeight;
  final double? letterSpacingPx;

  const CssTypography({
    this.fontFamily,
    this.fontFamilyFallback = const <String>[],
    this.fontSizePx,
    this.fontWeight,
    this.lineHeight,
    this.letterSpacingPx,
  });

  CssTypography copyWith({
    String? fontFamily,
    List<String>? fontFamilyFallback,
    double? fontSizePx,
    int? fontWeight,
    double? lineHeight,
    double? letterSpacingPx,
  }) {
    return CssTypography(
      fontFamily: fontFamily ?? this.fontFamily,
      fontFamilyFallback: fontFamilyFallback ?? this.fontFamilyFallback,
      fontSizePx: fontSizePx ?? this.fontSizePx,
      fontWeight: fontWeight ?? this.fontWeight,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacingPx: letterSpacingPx ?? this.letterSpacingPx,
    );
  }

  Map<String, String> toCssDeclarations() {
    final resolvedFamily = formatCssFontFamily(fontFamily, fontFamilyFallback);
    return <String, String>{
      if (resolvedFamily.isNotEmpty) 'font-family': resolvedFamily,
      if (fontSizePx != null) 'font-size': '${_fmtCssNum(fontSizePx!)}px',
      if (fontWeight != null) 'font-weight': '$fontWeight',
      if (lineHeight != null) 'line-height': _fmtCssNum(lineHeight!),
      if (letterSpacingPx != null) 'letter-spacing': '${_fmtCssNum(letterSpacingPx!)}px',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is CssTypography &&
      other.fontFamily == fontFamily &&
      _stringListEquals(other.fontFamilyFallback, fontFamilyFallback) &&
      other.fontSizePx == fontSizePx &&
      other.fontWeight == fontWeight &&
      other.lineHeight == lineHeight &&
      other.letterSpacingPx == letterSpacingPx;

  @override
  int get hashCode => Object.hash(
    fontFamily,
    Object.hashAll(fontFamilyFallback),
    fontSizePx,
    fontWeight,
    lineHeight,
    letterSpacingPx,
  );
}

bool _stringListEquals(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

sealed class CssSurfaceToken {
  final String color;
  const CssSurfaceToken(this.color);
}

sealed class CssSpacingToken {
  final double value;
  const CssSpacingToken(this.value);
}

sealed class CssRadiusToken {
  final double value;
  const CssRadiusToken(this.value);
}

sealed class CssTypographyToken {
  final CssTypography style;
  const CssTypographyToken(this.style);
}

sealed class CssElevationToken {
  final double value;
  const CssElevationToken(this.value);
}

sealed class CssMotionToken {
  final Duration duration;
  const CssMotionToken(this.duration);
}

final class CssSurfaceBackground extends CssSurfaceToken {
  const CssSurfaceBackground(super.color);
}

final class CssSurfaceSurface extends CssSurfaceToken {
  const CssSurfaceSurface(super.color);
}

final class CssSurfacePrimary extends CssSurfaceToken {
  const CssSurfacePrimary(super.color);
}

final class CssSurfaceOnPrimary extends CssSurfaceToken {
  const CssSurfaceOnPrimary(super.color);
}

final class CssSurfaceTextPrimary extends CssSurfaceToken {
  const CssSurfaceTextPrimary(super.color);
}

final class CssSurfaceTextSecondary extends CssSurfaceToken {
  const CssSurfaceTextSecondary(super.color);
}

final class CssSurfaceError extends CssSurfaceToken {
  const CssSurfaceError(super.color);
}

final class CssSurfaceOnError extends CssSurfaceToken {
  const CssSurfaceOnError(super.color);
}

final class CssSurfaceBorder extends CssSurfaceToken {
  const CssSurfaceBorder(super.color);
}

final class CssSpacingNone extends CssSpacingToken {
  const CssSpacingNone(super.value);
}

final class CssSpacingSm extends CssSpacingToken {
  const CssSpacingSm(super.value);
}

final class CssSpacingMd extends CssSpacingToken {
  const CssSpacingMd(super.value);
}

final class CssSpacingLg extends CssSpacingToken {
  const CssSpacingLg(super.value);
}

final class CssSpacingXl extends CssSpacingToken {
  const CssSpacingXl(super.value);
}

final class CssRadiusSmall extends CssRadiusToken {
  const CssRadiusSmall(super.value);
}

final class CssRadiusMedium extends CssRadiusToken {
  const CssRadiusMedium(super.value);
}

final class CssRadiusLarge extends CssRadiusToken {
  const CssRadiusLarge(super.value);
}

final class CssTypographyHeadingLg extends CssTypographyToken {
  const CssTypographyHeadingLg(super.style);
}

final class CssTypographyHeadingMd extends CssTypographyToken {
  const CssTypographyHeadingMd(super.style);
}

final class CssTypographyBodyMd extends CssTypographyToken {
  const CssTypographyBodyMd(super.style);
}

final class CssTypographyCaption extends CssTypographyToken {
  const CssTypographyCaption(super.style);
}

final class CssElevationNone extends CssElevationToken {
  const CssElevationNone(super.value);
}

final class CssElevationLow extends CssElevationToken {
  const CssElevationLow(super.value);
}

final class CssElevationMedium extends CssElevationToken {
  const CssElevationMedium(super.value);
}

final class CssElevationHigh extends CssElevationToken {
  const CssElevationHigh(super.value);
}

final class CssMotionFast extends CssMotionToken {
  const CssMotionFast(super.duration);
}

final class CssMotionNormal extends CssMotionToken {
  const CssMotionNormal(super.duration);
}

final class CssMotionSlow extends CssMotionToken {
  const CssMotionSlow(super.duration);
}

class FacetdCssDesignTokens {
  final CssSurfaceBackground surfaceBackground;
  final CssSurfaceSurface surfaceSurface;
  final CssSurfacePrimary surfacePrimary;
  final CssSurfaceOnPrimary surfaceOnPrimary;
  final CssSurfaceTextPrimary surfaceTextPrimary;
  final CssSurfaceTextSecondary surfaceTextSecondary;
  final CssSurfaceError surfaceError;
  final CssSurfaceOnError surfaceOnError;
  final CssSurfaceBorder surfaceBorder;
  final CssSpacingNone spacingNone;
  final CssSpacingSm spacingSm;
  final CssSpacingMd spacingMd;
  final CssSpacingLg spacingLg;
  final CssSpacingXl spacingXl;
  final CssRadiusSmall radiusSmall;
  final CssRadiusMedium radiusMedium;
  final CssRadiusLarge radiusLarge;
  final CssTypographyHeadingLg typographyHeadingLg;
  final CssTypographyHeadingMd typographyHeadingMd;
  final CssTypographyBodyMd typographyBodyMd;
  final CssTypographyCaption typographyCaption;
  final CssElevationNone elevationNone;
  final CssElevationLow elevationLow;
  final CssElevationMedium elevationMedium;
  final CssElevationHigh elevationHigh;
  final CssMotionFast motionFast;
  final CssMotionNormal motionNormal;
  final CssMotionSlow motionSlow;
  final List<DtcgFontFace> fontFaces;

  const FacetdCssDesignTokens({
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
    this.fontFaces = const <DtcgFontFace>[],
  });

  factory FacetdCssDesignTokens.baseline() {
    return const FacetdCssDesignTokens(
      surfaceBackground: CssSurfaceBackground('#ffffff'),
      surfaceSurface: CssSurfaceSurface('#ffffff'),
      surfacePrimary: CssSurfacePrimary('#2196f3'),
      surfaceOnPrimary: CssSurfaceOnPrimary('#212121'),
      surfaceTextPrimary: CssSurfaceTextPrimary('#212121'),
      surfaceTextSecondary: CssSurfaceTextSecondary('#616161'),
      surfaceError: CssSurfaceError('#c62828'),
      surfaceOnError: CssSurfaceOnError('#ffffff'),
      surfaceBorder: CssSurfaceBorder('#e0e0e0'),
      spacingNone: CssSpacingNone(0),
      spacingSm: CssSpacingSm(8),
      spacingMd: CssSpacingMd(16),
      spacingLg: CssSpacingLg(24),
      spacingXl: CssSpacingXl(32),
      radiusSmall: CssRadiusSmall(4),
      radiusMedium: CssRadiusMedium(8),
      radiusLarge: CssRadiusLarge(16),
      typographyHeadingLg: CssTypographyHeadingLg(CssTypography(fontSizePx: 28, fontWeight: 700, lineHeight: 1.2)),
      typographyHeadingMd: CssTypographyHeadingMd(CssTypography(fontSizePx: 20, fontWeight: 500, lineHeight: 1.25)),
      typographyBodyMd: CssTypographyBodyMd(CssTypography(fontSizePx: 16, fontWeight: 400, lineHeight: 1.5)),
      typographyCaption: CssTypographyCaption(CssTypography(fontSizePx: 12, fontWeight: 400, lineHeight: 1.4)),
      elevationNone: CssElevationNone(0),
      elevationLow: CssElevationLow(2),
      elevationMedium: CssElevationMedium(6),
      elevationHigh: CssElevationHigh(12),
      motionFast: CssMotionFast(Duration(milliseconds: 100)),
      motionNormal: CssMotionNormal(Duration(milliseconds: 250)),
      motionSlow: CssMotionSlow(Duration(milliseconds: 400)),
    );
  }

  factory FacetdCssDesignTokens.dark() {
    return const FacetdCssDesignTokens(
      surfaceBackground: CssSurfaceBackground('#121212'),
      surfaceSurface: CssSurfaceSurface('#212121'),
      surfacePrimary: CssSurfacePrimary('#90caf9'),
      surfaceOnPrimary: CssSurfaceOnPrimary('#212121'),
      surfaceTextPrimary: CssSurfaceTextPrimary('#ffffff'),
      surfaceTextSecondary: CssSurfaceTextSecondary('#9e9e9e'),
      surfaceError: CssSurfaceError('#ef9a9a'),
      surfaceOnError: CssSurfaceOnError('#212121'),
      surfaceBorder: CssSurfaceBorder('#616161'),
      spacingNone: CssSpacingNone(0),
      spacingSm: CssSpacingSm(8),
      spacingMd: CssSpacingMd(16),
      spacingLg: CssSpacingLg(24),
      spacingXl: CssSpacingXl(32),
      radiusSmall: CssRadiusSmall(4),
      radiusMedium: CssRadiusMedium(8),
      radiusLarge: CssRadiusLarge(16),
      typographyHeadingLg: CssTypographyHeadingLg(CssTypography(fontSizePx: 28, fontWeight: 700, lineHeight: 1.2)),
      typographyHeadingMd: CssTypographyHeadingMd(CssTypography(fontSizePx: 20, fontWeight: 500, lineHeight: 1.25)),
      typographyBodyMd: CssTypographyBodyMd(CssTypography(fontSizePx: 16, fontWeight: 400, lineHeight: 1.5)),
      typographyCaption: CssTypographyCaption(CssTypography(fontSizePx: 12, fontWeight: 400, lineHeight: 1.4)),
      elevationNone: CssElevationNone(0),
      elevationLow: CssElevationLow(2),
      elevationMedium: CssElevationMedium(6),
      elevationHigh: CssElevationHigh(12),
      motionFast: CssMotionFast(Duration(milliseconds: 100)),
      motionNormal: CssMotionNormal(Duration(milliseconds: 250)),
      motionSlow: CssMotionSlow(Duration(milliseconds: 400)),
    );
  }

  factory FacetdCssDesignTokens.fromRemoteJson(
    Map<String, dynamic> json, {
    FacetdCssDesignTokens? base,
    bool parseDark = false,
  }) {
    final effectiveBase = base ?? (parseDark ? FacetdCssDesignTokens.dark() : FacetdCssDesignTokens.baseline());
    String parseCssColor(dynamic v, String fallback) {
      if (v == null) return fallback;
      if (v is int) {
        return DtcgColorValue(v).hexCss;
      }
      if (v is String && v.startsWith('#')) {
        try {
          return DtcgColorValue.parse(v, 'remote').hexCss;
        } on DtcgParseException {
          return fallback;
        }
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
      try {
        return Duration(microseconds: parseDurationMicros(v, 'remote'));
      } on DtcgParseException {
        return fallback;
      }
    }

    CssTypography parseTypography(dynamic v, CssTypography fallback) {
      if (v is! Map<Object?, Object?>) return fallback;
      final map = <String, dynamic>{for (final e in v.entries) e.key.toString(): e.value};
      final heightRaw = map.containsKey('lineHeight') ? map['lineHeight'] : map['height'];
      final familyRaw = map['fontFamily'];
      String? family;
      List<String>? fallbackFamilies;
      if (familyRaw is String && familyRaw.trim().isNotEmpty) {
        family = familyRaw.trim();
      } else if (familyRaw is List<dynamic> && familyRaw.isNotEmpty) {
        final stack = <String>[
          for (final item in familyRaw)
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ];
        if (stack.isNotEmpty) {
          family = stack.first;
          fallbackFamilies = stack.skip(1).toList();
        }
      }
      final extraFallbackRaw = map['fontFamilyFallback'];
      if (extraFallbackRaw is List<dynamic>) {
        final extra = <String>[
          for (final item in extraFallbackRaw)
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ];
        fallbackFamilies = <String>[...(fallbackFamilies ?? const <String>[]), ...extra];
      }
      int? weight;
      if (map['fontWeight'] != null) {
        try {
          weight = parseFontWeight(map['fontWeight'], 'remote');
        } on DtcgParseException {
          weight = null;
        }
      }
      return fallback.copyWith(
        fontSizePx: map.containsKey('fontSize') ? parseDouble(map['fontSize'], fallback.fontSizePx ?? 14) : null,
        fontWeight: weight,
        lineHeight: heightRaw == null ? null : parseDouble(heightRaw, fallback.lineHeight ?? 1),
        letterSpacingPx: map.containsKey('letterSpacing') ? parseDouble(map['letterSpacing'], fallback.letterSpacingPx ?? 0) : null,
        fontFamily: family,
        fontFamilyFallback: fallbackFamilies == null ? null : List<String>.unmodifiable(fallbackFamilies),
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

    final resolvedTextPrimary = parseCssColor(
      lookupVal('semantic.surface.text.primary', 'surfaceTextPrimary'),
      effectiveBase.surfaceTextPrimary.color,
    );
    final resolvedBackground = parseCssColor(
      lookupVal('semantic.surface.background', 'surfaceBackground'),
      effectiveBase.surfaceBackground.color,
    );
    String contrastingOn(String bgHex) {
      try {
        final bg = DtcgColorValue.parse(bgHex, 'bg');
        final dark = DtcgColorValue.parse(resolvedTextPrimary, 'dark');
        final light = DtcgColorValue.parse(resolvedBackground, 'light');
        return dark.contrastRatio(bg) >= light.contrastRatio(bg) ? resolvedTextPrimary : resolvedBackground;
      } on DtcgParseException {
        return resolvedTextPrimary;
      }
    }

    final surfacePrimaryOverride = lookupVal('semantic.surface.primary', 'surfacePrimary');
    final surfacePrimaryRemote = parseCssColor(surfacePrimaryOverride, effectiveBase.surfacePrimary.color);
    final surfaceErrorOverride = lookupVal('semantic.surface.error', 'surfaceError');
    final surfaceErrorRemote = parseCssColor(surfaceErrorOverride, effectiveBase.surfaceError.color);

    var resolvedFontFaces = effectiveBase.fontFaces;
    final rootExtensions = json[r'$extensions'];
    if (rootExtensions is Map<Object?, Object?>) {
      final extKey = rootExtensions.containsKey('facetd') ? 'facetd' : 'mfe';
      final extMap = rootExtensions[extKey];
      if (extMap is Map<Object?, Object?>) {
        final facesRaw = extMap['fontFaces'];
        if (facesRaw is List<dynamic>) {
          final parsedFaces = <DtcgFontFace>[];
          for (var i = 0; i < facesRaw.length; i++) {
            try {
              parsedFaces.add(DtcgFontFace.parse(facesRaw[i], 'remote.\$extensions.$extKey.fontFaces[$i]'));
            } on DtcgParseException {
              // Ignore malformed remote @font-face entries.
            }
          }
          resolvedFontFaces = List<DtcgFontFace>.unmodifiable(parsedFaces);
        }
      }
    }

    return FacetdCssDesignTokens(
      surfaceBackground: CssSurfaceBackground(parseCssColor(lookupVal('semantic.surface.background', 'surfaceBackground'), effectiveBase.surfaceBackground.color)),
      surfaceSurface: CssSurfaceSurface(parseCssColor(lookupVal('semantic.surface.surface', 'surfaceSurface'), effectiveBase.surfaceSurface.color)),
      surfacePrimary: CssSurfacePrimary(parseCssColor(lookupVal('semantic.surface.primary', 'surfacePrimary'), effectiveBase.surfacePrimary.color)),
      surfaceOnPrimary: CssSurfaceOnPrimary(parseCssColor(lookupVal('semantic.surface.onPrimary', 'surfaceOnPrimary'), (surfacePrimaryOverride != null ? contrastingOn(surfacePrimaryRemote) : effectiveBase.surfaceOnPrimary.color))),
      surfaceTextPrimary: CssSurfaceTextPrimary(parseCssColor(lookupVal('semantic.surface.text.primary', 'surfaceTextPrimary'), effectiveBase.surfaceTextPrimary.color)),
      surfaceTextSecondary: CssSurfaceTextSecondary(parseCssColor(lookupVal('semantic.surface.text.secondary', 'surfaceTextSecondary'), effectiveBase.surfaceTextSecondary.color)),
      surfaceError: CssSurfaceError(parseCssColor(lookupVal('semantic.surface.error', 'surfaceError'), effectiveBase.surfaceError.color)),
      surfaceOnError: CssSurfaceOnError(parseCssColor(lookupVal('semantic.surface.onError', 'surfaceOnError'), (surfaceErrorOverride != null ? contrastingOn(surfaceErrorRemote) : effectiveBase.surfaceOnError.color))),
      surfaceBorder: CssSurfaceBorder(parseCssColor(lookupVal('semantic.surface.border', 'surfaceBorder'), effectiveBase.surfaceBorder.color)),
      spacingNone: CssSpacingNone(parseDouble(lookupVal('semantic.spacing.none', 'spacingNone'), effectiveBase.spacingNone.value)),
      spacingSm: CssSpacingSm(parseDouble(lookupVal('semantic.spacing.sm', 'spacingSm'), effectiveBase.spacingSm.value)),
      spacingMd: CssSpacingMd(parseDouble(lookupVal('semantic.spacing.md', 'spacingMd'), effectiveBase.spacingMd.value)),
      spacingLg: CssSpacingLg(parseDouble(lookupVal('semantic.spacing.lg', 'spacingLg'), effectiveBase.spacingLg.value)),
      spacingXl: CssSpacingXl(parseDouble(lookupVal('semantic.spacing.xl', 'spacingXl'), effectiveBase.spacingXl.value)),
      radiusSmall: CssRadiusSmall(parseDouble(lookupVal('semantic.radius.small', 'radiusSmall'), effectiveBase.radiusSmall.value)),
      radiusMedium: CssRadiusMedium(parseDouble(lookupVal('semantic.radius.medium', 'radiusMedium'), effectiveBase.radiusMedium.value)),
      radiusLarge: CssRadiusLarge(parseDouble(lookupVal('semantic.radius.large', 'radiusLarge'), effectiveBase.radiusLarge.value)),
      typographyHeadingLg: CssTypographyHeadingLg(parseTypography(lookupVal('semantic.typography.headingLg', 'typographyHeadingLg'), effectiveBase.typographyHeadingLg.style)),
      typographyHeadingMd: CssTypographyHeadingMd(parseTypography(lookupVal('semantic.typography.headingMd', 'typographyHeadingMd'), effectiveBase.typographyHeadingMd.style)),
      typographyBodyMd: CssTypographyBodyMd(parseTypography(lookupVal('semantic.typography.bodyMd', 'typographyBodyMd'), effectiveBase.typographyBodyMd.style)),
      typographyCaption: CssTypographyCaption(parseTypography(lookupVal('semantic.typography.caption', 'typographyCaption'), effectiveBase.typographyCaption.style)),
      elevationNone: CssElevationNone(parseDouble(lookupVal('semantic.elevation.none', 'elevationNone'), effectiveBase.elevationNone.value)),
      elevationLow: CssElevationLow(parseDouble(lookupVal('semantic.elevation.low', 'elevationLow'), effectiveBase.elevationLow.value)),
      elevationMedium: CssElevationMedium(parseDouble(lookupVal('semantic.elevation.medium', 'elevationMedium'), effectiveBase.elevationMedium.value)),
      elevationHigh: CssElevationHigh(parseDouble(lookupVal('semantic.elevation.high', 'elevationHigh'), effectiveBase.elevationHigh.value)),
      motionFast: CssMotionFast(parseDuration(lookupVal('semantic.motion.fast', 'motionFast'), effectiveBase.motionFast.duration)),
      motionNormal: CssMotionNormal(parseDuration(lookupVal('semantic.motion.normal', 'motionNormal'), effectiveBase.motionNormal.duration)),
      motionSlow: CssMotionSlow(parseDuration(lookupVal('semantic.motion.slow', 'motionSlow'), effectiveBase.motionSlow.duration)),
      fontFaces: resolvedFontFaces,
    );
  }

  FacetdCssDesignTokens copyWith({
    CssSurfaceBackground? surfaceBackground,
    CssSurfaceSurface? surfaceSurface,
    CssSurfacePrimary? surfacePrimary,
    CssSurfaceOnPrimary? surfaceOnPrimary,
    CssSurfaceTextPrimary? surfaceTextPrimary,
    CssSurfaceTextSecondary? surfaceTextSecondary,
    CssSurfaceError? surfaceError,
    CssSurfaceOnError? surfaceOnError,
    CssSurfaceBorder? surfaceBorder,
    CssSpacingNone? spacingNone,
    CssSpacingSm? spacingSm,
    CssSpacingMd? spacingMd,
    CssSpacingLg? spacingLg,
    CssSpacingXl? spacingXl,
    CssRadiusSmall? radiusSmall,
    CssRadiusMedium? radiusMedium,
    CssRadiusLarge? radiusLarge,
    CssTypographyHeadingLg? typographyHeadingLg,
    CssTypographyHeadingMd? typographyHeadingMd,
    CssTypographyBodyMd? typographyBodyMd,
    CssTypographyCaption? typographyCaption,
    CssElevationNone? elevationNone,
    CssElevationLow? elevationLow,
    CssElevationMedium? elevationMedium,
    CssElevationHigh? elevationHigh,
    CssMotionFast? motionFast,
    CssMotionNormal? motionNormal,
    CssMotionSlow? motionSlow,
    List<DtcgFontFace>? fontFaces,
  }) {
    return FacetdCssDesignTokens(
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
      fontFaces: fontFaces ?? this.fontFaces,
    );
  }

  String resolveSurface(CssSurfaceToken token) {
    return switch (token) {
      CssSurfaceBackground() => surfaceBackground.color,
      CssSurfaceSurface() => surfaceSurface.color,
      CssSurfacePrimary() => surfacePrimary.color,
      CssSurfaceOnPrimary() => surfaceOnPrimary.color,
      CssSurfaceTextPrimary() => surfaceTextPrimary.color,
      CssSurfaceTextSecondary() => surfaceTextSecondary.color,
      CssSurfaceError() => surfaceError.color,
      CssSurfaceOnError() => surfaceOnError.color,
      CssSurfaceBorder() => surfaceBorder.color,
    };
  }

  double resolveSpacing(CssSpacingToken token) {
    return switch (token) {
      CssSpacingNone() => spacingNone.value,
      CssSpacingSm() => spacingSm.value,
      CssSpacingMd() => spacingMd.value,
      CssSpacingLg() => spacingLg.value,
      CssSpacingXl() => spacingXl.value,
    };
  }

  double resolveRadius(CssRadiusToken token) {
    return switch (token) {
      CssRadiusSmall() => radiusSmall.value,
      CssRadiusMedium() => radiusMedium.value,
      CssRadiusLarge() => radiusLarge.value,
    };
  }

  CssTypography resolveTypography(CssTypographyToken token) {
    return switch (token) {
      CssTypographyHeadingLg() => typographyHeadingLg.style,
      CssTypographyHeadingMd() => typographyHeadingMd.style,
      CssTypographyBodyMd() => typographyBodyMd.style,
      CssTypographyCaption() => typographyCaption.style,
    };
  }

  double resolveElevation(CssElevationToken token) {
    return switch (token) {
      CssElevationNone() => elevationNone.value,
      CssElevationLow() => elevationLow.value,
      CssElevationMedium() => elevationMedium.value,
      CssElevationHigh() => elevationHigh.value,
    };
  }

  Duration resolveMotion(CssMotionToken token) {
    return switch (token) {
      CssMotionFast() => motionFast.duration,
      CssMotionNormal() => motionNormal.duration,
      CssMotionSlow() => motionSlow.duration,
    };
  }

  String surfaceForRole(FacetdSurfaceRole role) {
    return switch (role) {
      FacetdSurfaceRole.background => surfaceBackground.color,
      FacetdSurfaceRole.surface => surfaceSurface.color,
      FacetdSurfaceRole.primary => surfacePrimary.color,
      FacetdSurfaceRole.onPrimary => surfaceOnPrimary.color,
      FacetdSurfaceRole.textPrimary => surfaceTextPrimary.color,
      FacetdSurfaceRole.textSecondary => surfaceTextSecondary.color,
      FacetdSurfaceRole.error => surfaceError.color,
      FacetdSurfaceRole.onError => surfaceOnError.color,
      FacetdSurfaceRole.border => surfaceBorder.color,
    };
  }

  double spacingForRole(FacetdSpacingRole role) {
    return switch (role) {
      FacetdSpacingRole.none => spacingNone.value,
      FacetdSpacingRole.sm => spacingSm.value,
      FacetdSpacingRole.md => spacingMd.value,
      FacetdSpacingRole.lg => spacingLg.value,
      FacetdSpacingRole.xl => spacingXl.value,
    };
  }

  double radiusForRole(FacetdRadiusRole role) {
    return switch (role) {
      FacetdRadiusRole.small => radiusSmall.value,
      FacetdRadiusRole.medium => radiusMedium.value,
      FacetdRadiusRole.large => radiusLarge.value,
    };
  }

  CssTypography typographyForRole(FacetdTypographyRole role) {
    return switch (role) {
      FacetdTypographyRole.headingLg => typographyHeadingLg.style,
      FacetdTypographyRole.headingMd => typographyHeadingMd.style,
      FacetdTypographyRole.bodyMd => typographyBodyMd.style,
      FacetdTypographyRole.caption => typographyCaption.style,
    };
  }

  double elevationForRole(FacetdElevationRole role) {
    return switch (role) {
      FacetdElevationRole.none => elevationNone.value,
      FacetdElevationRole.low => elevationLow.value,
      FacetdElevationRole.medium => elevationMedium.value,
      FacetdElevationRole.high => elevationHigh.value,
    };
  }

  Duration motionForRole(FacetdMotionRole role) {
    return switch (role) {
      FacetdMotionRole.fast => motionFast.duration,
      FacetdMotionRole.normal => motionNormal.duration,
      FacetdMotionRole.slow => motionSlow.duration,
    };
  }

  Map<String, String> toCssVariables() {
    final vars = <String, String>{};
    vars['--facetd-surface-background'] = surfaceBackground.color;
    vars['--facetd-surface-surface'] = surfaceSurface.color;
    vars['--facetd-surface-primary'] = surfacePrimary.color;
    vars['--facetd-surface-on-primary'] = surfaceOnPrimary.color;
    vars['--facetd-surface-text-primary'] = surfaceTextPrimary.color;
    vars['--facetd-surface-text-secondary'] = surfaceTextSecondary.color;
    vars['--facetd-surface-error'] = surfaceError.color;
    vars['--facetd-surface-on-error'] = surfaceOnError.color;
    vars['--facetd-surface-border'] = surfaceBorder.color;
    vars['--facetd-spacing-none'] = '${_fmtCssNum(spacingNone.value)}px';
    vars['--facetd-spacing-sm'] = '${_fmtCssNum(spacingSm.value)}px';
    vars['--facetd-spacing-md'] = '${_fmtCssNum(spacingMd.value)}px';
    vars['--facetd-spacing-lg'] = '${_fmtCssNum(spacingLg.value)}px';
    vars['--facetd-spacing-xl'] = '${_fmtCssNum(spacingXl.value)}px';
    vars['--facetd-radius-small'] = '${_fmtCssNum(radiusSmall.value)}px';
    vars['--facetd-radius-medium'] = '${_fmtCssNum(radiusMedium.value)}px';
    vars['--facetd-radius-large'] = '${_fmtCssNum(radiusLarge.value)}px';
    for (final entry in typographyHeadingLg.style.toCssDeclarations().entries) {
      vars['--facetd-typography-heading-lg-${entry.key}'] = entry.value;
    }
    for (final entry in typographyHeadingMd.style.toCssDeclarations().entries) {
      vars['--facetd-typography-heading-md-${entry.key}'] = entry.value;
    }
    for (final entry in typographyBodyMd.style.toCssDeclarations().entries) {
      vars['--facetd-typography-body-md-${entry.key}'] = entry.value;
    }
    for (final entry in typographyCaption.style.toCssDeclarations().entries) {
      vars['--facetd-typography-caption-${entry.key}'] = entry.value;
    }
    vars['--facetd-elevation-none'] = elevationToBoxShadow(elevationNone.value);
    vars['--facetd-elevation-none-dp'] = _fmtCssNum(elevationNone.value);
    vars['--facetd-elevation-low'] = elevationToBoxShadow(elevationLow.value);
    vars['--facetd-elevation-low-dp'] = _fmtCssNum(elevationLow.value);
    vars['--facetd-elevation-medium'] = elevationToBoxShadow(elevationMedium.value);
    vars['--facetd-elevation-medium-dp'] = _fmtCssNum(elevationMedium.value);
    vars['--facetd-elevation-high'] = elevationToBoxShadow(elevationHigh.value);
    vars['--facetd-elevation-high-dp'] = _fmtCssNum(elevationHigh.value);
    vars['--facetd-motion-fast'] = '${motionFast.duration.inMilliseconds}ms';
    vars['--facetd-motion-normal'] = '${motionNormal.duration.inMilliseconds}ms';
    vars['--facetd-motion-slow'] = '${motionSlow.duration.inMilliseconds}ms';
    return vars;
  }

  String toCssStylesheet({
    String rootSelector = ':root',
    String darkSelector = '[data-facetd-theme="dark"]',
    FacetdCssDesignTokens? darkTokens,
  }) {
    final dark = darkTokens ?? FacetdCssDesignTokens.dark();
    final lightVars = toCssVariables();
    final darkVars = dark.toCssVariables();
    final out = StringBuffer();
    final seenFaces = <DtcgFontFace>{};
    for (final face in <DtcgFontFace>[...fontFaces, ...dark.fontFaces]) {
      if (seenFaces.add(face)) {
        out.writeln(face.toCssRule());
        out.writeln();
      }
    }
    void writeBlock(String selector, Map<String, String> vars, [String indent = '']) {
      out.writeln('$indent$selector {');
      for (final entry in vars.entries) {
        out.writeln('$indent  ${entry.key}: ${entry.value};');
      }
      out.writeln('$indent}');
    }
    writeBlock(rootSelector, lightVars);
    out.writeln();
    writeBlock(darkSelector, darkVars);
    out.writeln();
    out.writeln('@media (prefers-color-scheme: dark) {');
    writeBlock('$rootSelector:not([data-facetd-theme="light"])', darkVars, '  ');
    out.writeln('}');
    return out.toString();
  }

  static String elevationToBoxShadow(double dp) {
    if (dp <= 0) return 'none';
    final y1 = (dp * 0.5).toStringAsFixed(1);
    final b1 = (dp * 1.5).toStringAsFixed(1);
    final y2 = (dp * 0.25).toStringAsFixed(1);
    final b2 = (dp * 0.5).toStringAsFixed(1);
    return '0 ${y1}px ${b1}px rgba(0, 0, 0, 0.14), 0 ${y2}px ${b2}px rgba(0, 0, 0, 0.12)';
  }
}

String _fmtCssNum(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}
