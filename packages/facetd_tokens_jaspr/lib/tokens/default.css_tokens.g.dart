// GENERATED CODE - DO NOT MODIFY BY HAND

/// Generated pure-Dart CSS custom-property tokens compiled from W3C DTCG JSON.
library;

import 'package:facetd_tokens_core/ir.dart';

/// Pure-Dart typography token value compiled to CSS rules.
final class CssTypography {
  /// Primary CSS font family name.
  final String? fontFamily;

  /// Ordered fallback CSS font family names.
  final List<String> fontFamilyFallback;

  /// Font size in logical CSS pixels.
  final double? fontSizePx;

  /// Numeric CSS font weight (100 to 900).
  final int? fontWeight;

  /// Unitless CSS line-height multiplier.
  final double? lineHeight;

  /// Letter spacing in CSS pixels.
  final double? letterSpacingPx;

  /// Creates an immutable [CssTypography] value.
  const CssTypography({
    this.fontFamily,
    this.fontFamilyFallback = const <String>[],
    this.fontSizePx,
    this.fontWeight,
    this.lineHeight,
    this.letterSpacingPx,
  });

  /// Returns a copy of this typography value with the given fields replaced.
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

  /// Converts non-null typography fields to CSS declarations.
  Map<String, String> toCssDeclarations() {
    final resolvedFamily = formatCssFontFamily(fontFamily, fontFamilyFallback);
    return <String, String>{
      if (resolvedFamily.isNotEmpty) 'font-family': resolvedFamily,
      if (fontSizePx != null) 'font-size': '${_fmtCssNum(fontSizePx!)}px',
      if (fontWeight != null) 'font-weight': '$fontWeight',
      if (lineHeight != null) 'line-height': _fmtCssNum(lineHeight!),
      if (letterSpacingPx != null)
        'letter-spacing': '${_fmtCssNum(letterSpacingPx!)}px',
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

/// Sealed base type for generated CSS `surface` design tokens.
sealed class CssSurfaceToken {
  /// Resolved CSS `surface` value for this token.
  final String color;

  /// Creates a CSS `surface` token wrapping [color].
  const CssSurfaceToken(this.color);
}

/// Sealed base type for generated CSS `spacing` design tokens.
sealed class CssSpacingToken {
  /// Resolved CSS `spacing` value for this token.
  final double value;

  /// Creates a CSS `spacing` token wrapping [value].
  const CssSpacingToken(this.value);
}

/// Sealed base type for generated CSS `radius` design tokens.
sealed class CssRadiusToken {
  /// Resolved CSS `radius` value for this token.
  final double value;

  /// Creates a CSS `radius` token wrapping [value].
  const CssRadiusToken(this.value);
}

/// Sealed base type for generated CSS `typography` design tokens.
sealed class CssTypographyToken {
  /// Resolved CSS `typography` value for this token.
  final CssTypography style;

  /// Creates a CSS `typography` token wrapping [style].
  const CssTypographyToken(this.style);
}

/// Sealed base type for generated CSS `elevation` design tokens.
sealed class CssElevationToken {
  /// Resolved CSS `elevation` value for this token.
  final double value;

  /// Creates a CSS `elevation` token wrapping [value].
  const CssElevationToken(this.value);
}

/// Sealed base type for generated CSS `motion` design tokens.
sealed class CssMotionToken {
  /// Resolved CSS `motion` value for this token.
  final Duration duration;

  /// Creates a CSS `motion` token wrapping [duration].
  const CssMotionToken(this.duration);
}

/// Semantic `semantic.surface.background` token of type [CssSurfaceToken].
final class CssSurfaceBackground extends CssSurfaceToken {
  /// Creates a `semantic.surface.background` CSS token.
  const CssSurfaceBackground(super.color);
}

/// Semantic `semantic.surface.surface` token of type [CssSurfaceToken].
final class CssSurfaceSurface extends CssSurfaceToken {
  /// Creates a `semantic.surface.surface` CSS token.
  const CssSurfaceSurface(super.color);
}

/// Semantic `semantic.surface.primary` token of type [CssSurfaceToken].
final class CssSurfacePrimary extends CssSurfaceToken {
  /// Creates a `semantic.surface.primary` CSS token.
  const CssSurfacePrimary(super.color);
}

/// Semantic `semantic.surface.onPrimary` token of type [CssSurfaceToken].
final class CssSurfaceOnPrimary extends CssSurfaceToken {
  /// Creates a `semantic.surface.onPrimary` CSS token.
  const CssSurfaceOnPrimary(super.color);
}

/// Semantic `semantic.surface.text.primary` token of type [CssSurfaceToken].
final class CssSurfaceTextPrimary extends CssSurfaceToken {
  /// Creates a `semantic.surface.text.primary` CSS token.
  const CssSurfaceTextPrimary(super.color);
}

/// Semantic `semantic.surface.text.secondary` token of type [CssSurfaceToken].
final class CssSurfaceTextSecondary extends CssSurfaceToken {
  /// Creates a `semantic.surface.text.secondary` CSS token.
  const CssSurfaceTextSecondary(super.color);
}

/// Semantic `semantic.surface.error` token of type [CssSurfaceToken].
final class CssSurfaceError extends CssSurfaceToken {
  /// Creates a `semantic.surface.error` CSS token.
  const CssSurfaceError(super.color);
}

/// Semantic `semantic.surface.onError` token of type [CssSurfaceToken].
final class CssSurfaceOnError extends CssSurfaceToken {
  /// Creates a `semantic.surface.onError` CSS token.
  const CssSurfaceOnError(super.color);
}

/// Semantic `semantic.surface.border` token of type [CssSurfaceToken].
final class CssSurfaceBorder extends CssSurfaceToken {
  /// Creates a `semantic.surface.border` CSS token.
  const CssSurfaceBorder(super.color);
}

/// Semantic `semantic.spacing.none` token of type [CssSpacingToken].
final class CssSpacingNone extends CssSpacingToken {
  /// Creates a `semantic.spacing.none` CSS token.
  const CssSpacingNone(super.value);
}

/// Semantic `semantic.spacing.sm` token of type [CssSpacingToken].
final class CssSpacingSm extends CssSpacingToken {
  /// Creates a `semantic.spacing.sm` CSS token.
  const CssSpacingSm(super.value);
}

/// Semantic `semantic.spacing.md` token of type [CssSpacingToken].
final class CssSpacingMd extends CssSpacingToken {
  /// Creates a `semantic.spacing.md` CSS token.
  const CssSpacingMd(super.value);
}

/// Semantic `semantic.spacing.lg` token of type [CssSpacingToken].
final class CssSpacingLg extends CssSpacingToken {
  /// Creates a `semantic.spacing.lg` CSS token.
  const CssSpacingLg(super.value);
}

/// Semantic `semantic.spacing.xl` token of type [CssSpacingToken].
final class CssSpacingXl extends CssSpacingToken {
  /// Creates a `semantic.spacing.xl` CSS token.
  const CssSpacingXl(super.value);
}

/// Semantic `semantic.radius.small` token of type [CssRadiusToken].
final class CssRadiusSmall extends CssRadiusToken {
  /// Creates a `semantic.radius.small` CSS token.
  const CssRadiusSmall(super.value);
}

/// Semantic `semantic.radius.medium` token of type [CssRadiusToken].
final class CssRadiusMedium extends CssRadiusToken {
  /// Creates a `semantic.radius.medium` CSS token.
  const CssRadiusMedium(super.value);
}

/// Semantic `semantic.radius.large` token of type [CssRadiusToken].
final class CssRadiusLarge extends CssRadiusToken {
  /// Creates a `semantic.radius.large` CSS token.
  const CssRadiusLarge(super.value);
}

/// Semantic `semantic.typography.headingLg` token of type [CssTypographyToken].
final class CssTypographyHeadingLg extends CssTypographyToken {
  /// Creates a `semantic.typography.headingLg` CSS token.
  const CssTypographyHeadingLg(super.style);
}

/// Semantic `semantic.typography.headingMd` token of type [CssTypographyToken].
final class CssTypographyHeadingMd extends CssTypographyToken {
  /// Creates a `semantic.typography.headingMd` CSS token.
  const CssTypographyHeadingMd(super.style);
}

/// Semantic `semantic.typography.bodyMd` token of type [CssTypographyToken].
final class CssTypographyBodyMd extends CssTypographyToken {
  /// Creates a `semantic.typography.bodyMd` CSS token.
  const CssTypographyBodyMd(super.style);
}

/// Semantic `semantic.typography.caption` token of type [CssTypographyToken].
final class CssTypographyCaption extends CssTypographyToken {
  /// Creates a `semantic.typography.caption` CSS token.
  const CssTypographyCaption(super.style);
}

/// Semantic `semantic.elevation.none` token of type [CssElevationToken].
final class CssElevationNone extends CssElevationToken {
  /// Creates a `semantic.elevation.none` CSS token.
  const CssElevationNone(super.value);
}

/// Semantic `semantic.elevation.low` token of type [CssElevationToken].
final class CssElevationLow extends CssElevationToken {
  /// Creates a `semantic.elevation.low` CSS token.
  const CssElevationLow(super.value);
}

/// Semantic `semantic.elevation.medium` token of type [CssElevationToken].
final class CssElevationMedium extends CssElevationToken {
  /// Creates a `semantic.elevation.medium` CSS token.
  const CssElevationMedium(super.value);
}

/// Semantic `semantic.elevation.high` token of type [CssElevationToken].
final class CssElevationHigh extends CssElevationToken {
  /// Creates a `semantic.elevation.high` CSS token.
  const CssElevationHigh(super.value);
}

/// Semantic `semantic.motion.fast` token of type [CssMotionToken].
final class CssMotionFast extends CssMotionToken {
  /// Creates a `semantic.motion.fast` CSS token.
  const CssMotionFast(super.duration);
}

/// Semantic `semantic.motion.normal` token of type [CssMotionToken].
final class CssMotionNormal extends CssMotionToken {
  /// Creates a `semantic.motion.normal` CSS token.
  const CssMotionNormal(super.duration);
}

/// Semantic `semantic.motion.slow` token of type [CssMotionToken].
final class CssMotionSlow extends CssMotionToken {
  /// Creates a `semantic.motion.slow` CSS token.
  const CssMotionSlow(super.duration);
}

/// Immutable pure-Dart bundle of CSS custom-property design tokens.
class FacetdCssDesignTokens {
  /// Token value for `semantic.surface.background`.
  final CssSurfaceBackground surfaceBackground;

  /// Token value for `semantic.surface.surface`.
  final CssSurfaceSurface surfaceSurface;

  /// Token value for `semantic.surface.primary`.
  final CssSurfacePrimary surfacePrimary;

  /// Token value for `semantic.surface.onPrimary`.
  final CssSurfaceOnPrimary surfaceOnPrimary;

  /// Token value for `semantic.surface.text.primary`.
  final CssSurfaceTextPrimary surfaceTextPrimary;

  /// Token value for `semantic.surface.text.secondary`.
  final CssSurfaceTextSecondary surfaceTextSecondary;

  /// Token value for `semantic.surface.error`.
  final CssSurfaceError surfaceError;

  /// Token value for `semantic.surface.onError`.
  final CssSurfaceOnError surfaceOnError;

  /// Token value for `semantic.surface.border`.
  final CssSurfaceBorder surfaceBorder;

  /// Token value for `semantic.spacing.none`.
  final CssSpacingNone spacingNone;

  /// Token value for `semantic.spacing.sm`.
  final CssSpacingSm spacingSm;

  /// Token value for `semantic.spacing.md`.
  final CssSpacingMd spacingMd;

  /// Token value for `semantic.spacing.lg`.
  final CssSpacingLg spacingLg;

  /// Token value for `semantic.spacing.xl`.
  final CssSpacingXl spacingXl;

  /// Token value for `semantic.radius.small`.
  final CssRadiusSmall radiusSmall;

  /// Token value for `semantic.radius.medium`.
  final CssRadiusMedium radiusMedium;

  /// Token value for `semantic.radius.large`.
  final CssRadiusLarge radiusLarge;

  /// Token value for `semantic.typography.headingLg`.
  final CssTypographyHeadingLg typographyHeadingLg;

  /// Token value for `semantic.typography.headingMd`.
  final CssTypographyHeadingMd typographyHeadingMd;

  /// Token value for `semantic.typography.bodyMd`.
  final CssTypographyBodyMd typographyBodyMd;

  /// Token value for `semantic.typography.caption`.
  final CssTypographyCaption typographyCaption;

  /// Token value for `semantic.elevation.none`.
  final CssElevationNone elevationNone;

  /// Token value for `semantic.elevation.low`.
  final CssElevationLow elevationLow;

  /// Token value for `semantic.elevation.medium`.
  final CssElevationMedium elevationMedium;

  /// Token value for `semantic.elevation.high`.
  final CssElevationHigh elevationHigh;

  /// Token value for `semantic.motion.fast`.
  final CssMotionFast motionFast;

  /// Token value for `semantic.motion.normal`.
  final CssMotionNormal motionNormal;

  /// Token value for `semantic.motion.slow`.
  final CssMotionSlow motionSlow;

  /// Font-face declarations emitted before `:root` rules.
  final List<DtcgFontFace> fontFaces;

  /// Creates a [FacetdCssDesignTokens] instance.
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

  /// Baseline light-mode CSS design tokens.
  factory FacetdCssDesignTokens.baseline() {
    return const FacetdCssDesignTokens(
      surfaceBackground: CssSurfaceBackground('#ffffff'),
      surfaceSurface: CssSurfaceSurface('#ffffff'),
      surfacePrimary: CssSurfacePrimary('#1565c0'),
      surfaceOnPrimary: CssSurfaceOnPrimary('#ffffff'),
      surfaceTextPrimary: CssSurfaceTextPrimary('#212121'),
      surfaceTextSecondary: CssSurfaceTextSecondary('#616161'),
      surfaceError: CssSurfaceError('#c62828'),
      surfaceOnError: CssSurfaceOnError('#ffffff'),
      surfaceBorder: CssSurfaceBorder('#757575'),
      spacingNone: CssSpacingNone(0),
      spacingSm: CssSpacingSm(8),
      spacingMd: CssSpacingMd(16),
      spacingLg: CssSpacingLg(24),
      spacingXl: CssSpacingXl(32),
      radiusSmall: CssRadiusSmall(4),
      radiusMedium: CssRadiusMedium(8),
      radiusLarge: CssRadiusLarge(16),
      typographyHeadingLg: CssTypographyHeadingLg(
        CssTypography(fontSizePx: 28, fontWeight: 700, lineHeight: 1.2),
      ),
      typographyHeadingMd: CssTypographyHeadingMd(
        CssTypography(fontSizePx: 20, fontWeight: 500, lineHeight: 1.25),
      ),
      typographyBodyMd: CssTypographyBodyMd(
        CssTypography(fontSizePx: 16, fontWeight: 400, lineHeight: 1.5),
      ),
      typographyCaption: CssTypographyCaption(
        CssTypography(fontSizePx: 12, fontWeight: 400, lineHeight: 1.4),
      ),
      elevationNone: CssElevationNone(0),
      elevationLow: CssElevationLow(2),
      elevationMedium: CssElevationMedium(6),
      elevationHigh: CssElevationHigh(12),
      motionFast: CssMotionFast(Duration(milliseconds: 100)),
      motionNormal: CssMotionNormal(Duration(milliseconds: 250)),
      motionSlow: CssMotionSlow(Duration(milliseconds: 400)),
    );
  }

  /// Baseline CSS tokens with every `semantic.dark.*` override applied.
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
      surfaceBorder: CssSurfaceBorder('#757575'),
      spacingNone: CssSpacingNone(0),
      spacingSm: CssSpacingSm(8),
      spacingMd: CssSpacingMd(16),
      spacingLg: CssSpacingLg(24),
      spacingXl: CssSpacingXl(32),
      radiusSmall: CssRadiusSmall(4),
      radiusMedium: CssRadiusMedium(8),
      radiusLarge: CssRadiusLarge(16),
      typographyHeadingLg: CssTypographyHeadingLg(
        CssTypography(fontSizePx: 28, fontWeight: 700, lineHeight: 1.2),
      ),
      typographyHeadingMd: CssTypographyHeadingMd(
        CssTypography(fontSizePx: 20, fontWeight: 500, lineHeight: 1.25),
      ),
      typographyBodyMd: CssTypographyBodyMd(
        CssTypography(fontSizePx: 16, fontWeight: 400, lineHeight: 1.5),
      ),
      typographyCaption: CssTypographyCaption(
        CssTypography(fontSizePx: 12, fontWeight: 400, lineHeight: 1.4),
      ),
      elevationNone: CssElevationNone(0),
      elevationLow: CssElevationLow(2),
      elevationMedium: CssElevationMedium(6),
      elevationHigh: CssElevationHigh(12),
      motionFast: CssMotionFast(Duration(milliseconds: 100)),
      motionNormal: CssMotionNormal(Duration(milliseconds: 250)),
      motionSlow: CssMotionSlow(Duration(milliseconds: 400)),
    );
  }

  /// Parses remote W3C DTCG JSON overrides on top of [base] or the baseline palette.
  factory FacetdCssDesignTokens.fromRemoteJson(
    Map<String, dynamic> json, {
    FacetdCssDesignTokens? base,
    bool parseDark = false,
  }) {
    final effectiveBase =
        base ??
        (parseDark
            ? FacetdCssDesignTokens.dark()
            : FacetdCssDesignTokens.baseline());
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
      final map = <String, dynamic>{
        for (final e in v.entries) e.key.toString(): e.value,
      };
      final heightRaw = map.containsKey('lineHeight')
          ? map['lineHeight']
          : map['height'];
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
        fallbackFamilies = <String>[
          ...(fallbackFamilies ?? const <String>[]),
          ...extra,
        ];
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
        fontSizePx: map.containsKey('fontSize')
            ? parseDouble(map['fontSize'], fallback.fontSizePx ?? 14)
            : null,
        fontWeight: weight,
        lineHeight: heightRaw == null
            ? null
            : parseDouble(heightRaw, fallback.lineHeight ?? 1),
        letterSpacingPx: map.containsKey('letterSpacing')
            ? parseDouble(map['letterSpacing'], fallback.letterSpacingPx ?? 0)
            : null,
        fontFamily: family,
        fontFamilyFallback: fallbackFamilies == null
            ? null
            : List<String>.unmodifiable(fallbackFamilies),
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
        final darkKey =
            'semantic.dark.${semanticKey.substring('semantic.'.length)}';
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
        return dark.contrastRatio(bg) >= light.contrastRatio(bg)
            ? resolvedTextPrimary
            : resolvedBackground;
      } on DtcgParseException {
        return resolvedTextPrimary;
      }
    }

    final surfacePrimaryOverride = lookupVal(
      'semantic.surface.primary',
      'surfacePrimary',
    );
    final surfacePrimaryRemote = parseCssColor(
      surfacePrimaryOverride,
      effectiveBase.surfacePrimary.color,
    );
    final surfaceErrorOverride = lookupVal(
      'semantic.surface.error',
      'surfaceError',
    );
    final surfaceErrorRemote = parseCssColor(
      surfaceErrorOverride,
      effectiveBase.surfaceError.color,
    );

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
              parsedFaces.add(
                DtcgFontFace.parse(
                  facesRaw[i],
                  'remote.\$extensions.$extKey.fontFaces[$i]',
                ),
              );
            } on DtcgParseException {
              // Ignore malformed remote @font-face entries.
            }
          }
          resolvedFontFaces = List<DtcgFontFace>.unmodifiable(parsedFaces);
        }
      }
    }

    return FacetdCssDesignTokens(
      surfaceBackground: CssSurfaceBackground(
        parseCssColor(
          lookupVal('semantic.surface.background', 'surfaceBackground'),
          effectiveBase.surfaceBackground.color,
        ),
      ),
      surfaceSurface: CssSurfaceSurface(
        parseCssColor(
          lookupVal('semantic.surface.surface', 'surfaceSurface'),
          effectiveBase.surfaceSurface.color,
        ),
      ),
      surfacePrimary: CssSurfacePrimary(
        parseCssColor(
          lookupVal('semantic.surface.primary', 'surfacePrimary'),
          effectiveBase.surfacePrimary.color,
        ),
      ),
      surfaceOnPrimary: CssSurfaceOnPrimary(
        parseCssColor(
          lookupVal('semantic.surface.onPrimary', 'surfaceOnPrimary'),
          (surfacePrimaryOverride != null
              ? contrastingOn(surfacePrimaryRemote)
              : effectiveBase.surfaceOnPrimary.color),
        ),
      ),
      surfaceTextPrimary: CssSurfaceTextPrimary(
        parseCssColor(
          lookupVal('semantic.surface.text.primary', 'surfaceTextPrimary'),
          effectiveBase.surfaceTextPrimary.color,
        ),
      ),
      surfaceTextSecondary: CssSurfaceTextSecondary(
        parseCssColor(
          lookupVal('semantic.surface.text.secondary', 'surfaceTextSecondary'),
          effectiveBase.surfaceTextSecondary.color,
        ),
      ),
      surfaceError: CssSurfaceError(
        parseCssColor(
          lookupVal('semantic.surface.error', 'surfaceError'),
          effectiveBase.surfaceError.color,
        ),
      ),
      surfaceOnError: CssSurfaceOnError(
        parseCssColor(
          lookupVal('semantic.surface.onError', 'surfaceOnError'),
          (surfaceErrorOverride != null
              ? contrastingOn(surfaceErrorRemote)
              : effectiveBase.surfaceOnError.color),
        ),
      ),
      surfaceBorder: CssSurfaceBorder(
        parseCssColor(
          lookupVal('semantic.surface.border', 'surfaceBorder'),
          effectiveBase.surfaceBorder.color,
        ),
      ),
      spacingNone: CssSpacingNone(
        parseDouble(
          lookupVal('semantic.spacing.none', 'spacingNone'),
          effectiveBase.spacingNone.value,
        ),
      ),
      spacingSm: CssSpacingSm(
        parseDouble(
          lookupVal('semantic.spacing.sm', 'spacingSm'),
          effectiveBase.spacingSm.value,
        ),
      ),
      spacingMd: CssSpacingMd(
        parseDouble(
          lookupVal('semantic.spacing.md', 'spacingMd'),
          effectiveBase.spacingMd.value,
        ),
      ),
      spacingLg: CssSpacingLg(
        parseDouble(
          lookupVal('semantic.spacing.lg', 'spacingLg'),
          effectiveBase.spacingLg.value,
        ),
      ),
      spacingXl: CssSpacingXl(
        parseDouble(
          lookupVal('semantic.spacing.xl', 'spacingXl'),
          effectiveBase.spacingXl.value,
        ),
      ),
      radiusSmall: CssRadiusSmall(
        parseDouble(
          lookupVal('semantic.radius.small', 'radiusSmall'),
          effectiveBase.radiusSmall.value,
        ),
      ),
      radiusMedium: CssRadiusMedium(
        parseDouble(
          lookupVal('semantic.radius.medium', 'radiusMedium'),
          effectiveBase.radiusMedium.value,
        ),
      ),
      radiusLarge: CssRadiusLarge(
        parseDouble(
          lookupVal('semantic.radius.large', 'radiusLarge'),
          effectiveBase.radiusLarge.value,
        ),
      ),
      typographyHeadingLg: CssTypographyHeadingLg(
        parseTypography(
          lookupVal('semantic.typography.headingLg', 'typographyHeadingLg'),
          effectiveBase.typographyHeadingLg.style,
        ),
      ),
      typographyHeadingMd: CssTypographyHeadingMd(
        parseTypography(
          lookupVal('semantic.typography.headingMd', 'typographyHeadingMd'),
          effectiveBase.typographyHeadingMd.style,
        ),
      ),
      typographyBodyMd: CssTypographyBodyMd(
        parseTypography(
          lookupVal('semantic.typography.bodyMd', 'typographyBodyMd'),
          effectiveBase.typographyBodyMd.style,
        ),
      ),
      typographyCaption: CssTypographyCaption(
        parseTypography(
          lookupVal('semantic.typography.caption', 'typographyCaption'),
          effectiveBase.typographyCaption.style,
        ),
      ),
      elevationNone: CssElevationNone(
        parseDouble(
          lookupVal('semantic.elevation.none', 'elevationNone'),
          effectiveBase.elevationNone.value,
        ),
      ),
      elevationLow: CssElevationLow(
        parseDouble(
          lookupVal('semantic.elevation.low', 'elevationLow'),
          effectiveBase.elevationLow.value,
        ),
      ),
      elevationMedium: CssElevationMedium(
        parseDouble(
          lookupVal('semantic.elevation.medium', 'elevationMedium'),
          effectiveBase.elevationMedium.value,
        ),
      ),
      elevationHigh: CssElevationHigh(
        parseDouble(
          lookupVal('semantic.elevation.high', 'elevationHigh'),
          effectiveBase.elevationHigh.value,
        ),
      ),
      motionFast: CssMotionFast(
        parseDuration(
          lookupVal('semantic.motion.fast', 'motionFast'),
          effectiveBase.motionFast.duration,
        ),
      ),
      motionNormal: CssMotionNormal(
        parseDuration(
          lookupVal('semantic.motion.normal', 'motionNormal'),
          effectiveBase.motionNormal.duration,
        ),
      ),
      motionSlow: CssMotionSlow(
        parseDuration(
          lookupVal('semantic.motion.slow', 'motionSlow'),
          effectiveBase.motionSlow.duration,
        ),
      ),
      fontFaces: resolvedFontFaces,
    );
  }

  /// Returns a copy of these tokens with any provided values replaced.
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

  /// Resolves a [CssSurfaceToken] to its concrete [String] value.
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

  /// Resolves a [CssSpacingToken] to its concrete [double] value.
  double resolveSpacing(CssSpacingToken token) {
    return switch (token) {
      CssSpacingNone() => spacingNone.value,
      CssSpacingSm() => spacingSm.value,
      CssSpacingMd() => spacingMd.value,
      CssSpacingLg() => spacingLg.value,
      CssSpacingXl() => spacingXl.value,
    };
  }

  /// Resolves a [CssRadiusToken] to its concrete [double] value.
  double resolveRadius(CssRadiusToken token) {
    return switch (token) {
      CssRadiusSmall() => radiusSmall.value,
      CssRadiusMedium() => radiusMedium.value,
      CssRadiusLarge() => radiusLarge.value,
    };
  }

  /// Resolves a [CssTypographyToken] to its concrete [CssTypography] value.
  CssTypography resolveTypography(CssTypographyToken token) {
    return switch (token) {
      CssTypographyHeadingLg() => typographyHeadingLg.style,
      CssTypographyHeadingMd() => typographyHeadingMd.style,
      CssTypographyBodyMd() => typographyBodyMd.style,
      CssTypographyCaption() => typographyCaption.style,
    };
  }

  /// Resolves a [CssElevationToken] to its concrete [double] value.
  double resolveElevation(CssElevationToken token) {
    return switch (token) {
      CssElevationNone() => elevationNone.value,
      CssElevationLow() => elevationLow.value,
      CssElevationMedium() => elevationMedium.value,
      CssElevationHigh() => elevationHigh.value,
    };
  }

  /// Resolves a [CssMotionToken] to its concrete [Duration] value.
  Duration resolveMotion(CssMotionToken token) {
    return switch (token) {
      CssMotionFast() => motionFast.duration,
      CssMotionNormal() => motionNormal.duration,
      CssMotionSlow() => motionSlow.duration,
    };
  }

  /// Returns the `surface` token value mapped to [role].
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

  /// Returns the `spacing` token value mapped to [role].
  double spacingForRole(FacetdSpacingRole role) {
    return switch (role) {
      FacetdSpacingRole.none => spacingNone.value,
      FacetdSpacingRole.sm => spacingSm.value,
      FacetdSpacingRole.md => spacingMd.value,
      FacetdSpacingRole.lg => spacingLg.value,
      FacetdSpacingRole.xl => spacingXl.value,
    };
  }

  /// Returns the `radius` token value mapped to [role].
  double radiusForRole(FacetdRadiusRole role) {
    return switch (role) {
      FacetdRadiusRole.small => radiusSmall.value,
      FacetdRadiusRole.medium => radiusMedium.value,
      FacetdRadiusRole.large => radiusLarge.value,
    };
  }

  /// Returns the `typography` token value mapped to [role].
  CssTypography typographyForRole(FacetdTypographyRole role) {
    return switch (role) {
      FacetdTypographyRole.headingLg => typographyHeadingLg.style,
      FacetdTypographyRole.headingMd => typographyHeadingMd.style,
      FacetdTypographyRole.bodyMd => typographyBodyMd.style,
      FacetdTypographyRole.caption => typographyCaption.style,
    };
  }

  /// Returns the `elevation` token value mapped to [role].
  double elevationForRole(FacetdElevationRole role) {
    return switch (role) {
      FacetdElevationRole.none => elevationNone.value,
      FacetdElevationRole.low => elevationLow.value,
      FacetdElevationRole.medium => elevationMedium.value,
      FacetdElevationRole.high => elevationHigh.value,
    };
  }

  /// Returns the `motion` token value mapped to [role].
  Duration motionForRole(FacetdMotionRole role) {
    return switch (role) {
      FacetdMotionRole.fast => motionFast.duration,
      FacetdMotionRole.normal => motionNormal.duration,
      FacetdMotionRole.slow => motionSlow.duration,
    };
  }

  /// Emits all tokens as a map of CSS custom property names to values.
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
    vars['--facetd-elevation-medium'] = elevationToBoxShadow(
      elevationMedium.value,
    );
    vars['--facetd-elevation-medium-dp'] = _fmtCssNum(elevationMedium.value);
    vars['--facetd-elevation-high'] = elevationToBoxShadow(elevationHigh.value);
    vars['--facetd-elevation-high-dp'] = _fmtCssNum(elevationHigh.value);
    vars['--facetd-motion-fast'] = '${motionFast.duration.inMilliseconds}ms';
    vars['--facetd-motion-normal'] =
        '${motionNormal.duration.inMilliseconds}ms';
    vars['--facetd-motion-slow'] = '${motionSlow.duration.inMilliseconds}ms';
    return vars;
  }

  /// Renders a CSS stylesheet containing `@font-face`, light, and dark blocks.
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
    void writeBlock(
      String selector,
      Map<String, String> vars, [
      String indent = '',
    ]) {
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
    writeBlock(
      '$rootSelector:not([data-facetd-theme="light"])',
      darkVars,
      '  ',
    );
    out.writeln('}');
    return out.toString();
  }

  /// Converts an elevation level in logical pixels into a CSS `box-shadow`.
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
