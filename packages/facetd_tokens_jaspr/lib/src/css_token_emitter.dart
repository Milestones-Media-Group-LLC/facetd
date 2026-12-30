import 'package:facetd_tokens_core/ir.dart';

/// Emits pure-Dart CSS custom-property & Jaspr token source (`.css_tokens.g.dart`)
/// from a parsed [DtcgTokenDocument].
String emitCssTokensDart(DtcgTokenDocument doc) {
  final tokens = doc.tokens;
  final buffer = StringBuffer();
  buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
  buffer.writeln();
  buffer.writeln(
    '/// Generated pure-Dart CSS custom-property tokens compiled from W3C DTCG JSON.',
  );
  buffer.writeln('library;');
  buffer.writeln();
  buffer.writeln("import 'package:facetd_tokens_core/ir.dart';");
  buffer.writeln();

  buffer.writeln('/// Pure-Dart typography token value compiled to CSS rules.');
  buffer.writeln('final class CssTypography {');
  buffer.writeln('  /// Primary CSS font family name.');
  buffer.writeln('  final String? fontFamily;');
  buffer.writeln();
  buffer.writeln('  /// Ordered fallback CSS font family names.');
  buffer.writeln('  final List<String> fontFamilyFallback;');
  buffer.writeln();
  buffer.writeln('  /// Font size in logical CSS pixels.');
  buffer.writeln('  final double? fontSizePx;');
  buffer.writeln();
  buffer.writeln('  /// Numeric CSS font weight (100 to 900).');
  buffer.writeln('  final int? fontWeight;');
  buffer.writeln();
  buffer.writeln('  /// Unitless CSS line-height multiplier.');
  buffer.writeln('  final double? lineHeight;');
  buffer.writeln();
  buffer.writeln('  /// Letter spacing in CSS pixels.');
  buffer.writeln('  final double? letterSpacingPx;');
  buffer.writeln();
  buffer.writeln('  /// Creates an immutable [CssTypography] value.');
  buffer.writeln('  const CssTypography({');
  buffer.writeln('    this.fontFamily,');
  buffer.writeln('    this.fontFamilyFallback = const <String>[],');
  buffer.writeln('    this.fontSizePx,');
  buffer.writeln('    this.fontWeight,');
  buffer.writeln('    this.lineHeight,');
  buffer.writeln('    this.letterSpacingPx,');
  buffer.writeln('  });');
  buffer.writeln();
  buffer.writeln(
    '  /// Returns a copy of this typography value with the given fields replaced.',
  );
  buffer.writeln('  CssTypography copyWith({');
  buffer.writeln('    String? fontFamily,');
  buffer.writeln('    List<String>? fontFamilyFallback,');
  buffer.writeln('    double? fontSizePx,');
  buffer.writeln('    int? fontWeight,');
  buffer.writeln('    double? lineHeight,');
  buffer.writeln('    double? letterSpacingPx,');
  buffer.writeln('  }) {');
  buffer.writeln('    return CssTypography(');
  buffer.writeln('      fontFamily: fontFamily ?? this.fontFamily,');
  buffer.writeln(
    '      fontFamilyFallback: fontFamilyFallback ?? this.fontFamilyFallback,',
  );
  buffer.writeln('      fontSizePx: fontSizePx ?? this.fontSizePx,');
  buffer.writeln('      fontWeight: fontWeight ?? this.fontWeight,');
  buffer.writeln('      lineHeight: lineHeight ?? this.lineHeight,');
  buffer.writeln(
    '      letterSpacingPx: letterSpacingPx ?? this.letterSpacingPx,',
  );
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();
  buffer.writeln(
    '  /// Converts non-null typography fields to CSS declarations.',
  );
  buffer.writeln('  Map<String, String> toCssDeclarations() {');
  buffer.writeln(
    '    final resolvedFamily = formatCssFontFamily(fontFamily, fontFamilyFallback);',
  );
  buffer.writeln('    return <String, String>{');
  buffer.writeln(
    "      if (resolvedFamily.isNotEmpty) 'font-family': resolvedFamily,",
  );
  buffer.writeln(
    "      if (fontSizePx != null) 'font-size': '\${_fmtCssNum(fontSizePx!)}px',",
  );
  buffer.writeln(
    "      if (fontWeight != null) 'font-weight': '\$fontWeight',",
  );
  buffer.writeln(
    "      if (lineHeight != null) 'line-height': _fmtCssNum(lineHeight!),",
  );
  buffer.writeln(
    "      if (letterSpacingPx != null) 'letter-spacing': '\${_fmtCssNum(letterSpacingPx!)}px',",
  );
  buffer.writeln('    };');
  buffer.writeln('  }');
  buffer.writeln();
  buffer.writeln('  @override');
  buffer.writeln('  bool operator ==(Object other) =>');
  buffer.writeln('      other is CssTypography &&');
  buffer.writeln('      other.fontFamily == fontFamily &&');
  buffer.writeln(
    '      _stringListEquals(other.fontFamilyFallback, fontFamilyFallback) &&',
  );
  buffer.writeln('      other.fontSizePx == fontSizePx &&');
  buffer.writeln('      other.fontWeight == fontWeight &&');
  buffer.writeln('      other.lineHeight == lineHeight &&');
  buffer.writeln('      other.letterSpacingPx == letterSpacingPx;');
  buffer.writeln();
  buffer.writeln('  @override');
  buffer.writeln('  int get hashCode => Object.hash(');
  buffer.writeln('    fontFamily,');
  buffer.writeln('    Object.hashAll(fontFamilyFallback),');
  buffer.writeln('    fontSizePx,');
  buffer.writeln('    fontWeight,');
  buffer.writeln('    lineHeight,');
  buffer.writeln('    letterSpacingPx,');
  buffer.writeln('  );');
  buffer.writeln('}');
  buffer.writeln();
  buffer.writeln('bool _stringListEquals(List<String> a, List<String> b) {');
  buffer.writeln('  if (identical(a, b)) return true;');
  buffer.writeln('  if (a.length != b.length) return false;');
  buffer.writeln('  for (var i = 0; i < a.length; i++) {');
  buffer.writeln('    if (a[i] != b[i]) return false;');
  buffer.writeln('  }');
  buffer.writeln('  return true;');
  buffer.writeln('}');
  buffer.writeln();

  for (final category in DtcgCategory.values) {
    buffer.writeln(
      '/// Sealed base type for generated CSS `${category.key}` design tokens.',
    );
    buffer.writeln('sealed class ${category.cssSealedName} {');
    buffer.writeln(
      '  /// Resolved CSS `${category.key}` value for this token.',
    );
    buffer.writeln('  final ${category.cssDartType} ${category.member};');
    buffer.writeln();
    buffer.writeln(
      '  /// Creates a CSS `${category.key}` token wrapping [${category.member}].',
    );
    buffer.writeln(
      '  const ${category.cssSealedName}(this.${category.member});',
    );
    buffer.writeln('}');
    buffer.writeln();
  }

  for (final token in tokens) {
    buffer.writeln(
      '/// Semantic `${token.key}` token of type [${token.category.cssSealedName}].',
    );
    buffer.writeln(
      'final class ${token.cssClassName} extends ${token.category.cssSealedName} {',
    );
    buffer.writeln('  /// Creates a `${token.key}` CSS token.');
    buffer.writeln(
      '  const ${token.cssClassName}(super.${token.category.member});',
    );
    buffer.writeln('}');
    buffer.writeln();
  }

  buffer.writeln(
    '/// Immutable pure-Dart bundle of CSS custom-property design tokens.',
  );
  buffer.writeln('class FacetdCssDesignTokens {');
  for (final token in tokens) {
    buffer.writeln('  /// Token value for `${token.key}`.');
    buffer.writeln('  final ${token.cssClassName} ${token.fieldName};');
  }
  buffer.writeln('  /// Font-face declarations emitted before `:root` rules.');
  buffer.writeln('  final List<DtcgFontFace> fontFaces;');
  buffer.writeln();

  buffer.writeln('  /// Creates a [FacetdCssDesignTokens] instance.');
  buffer.writeln('  const FacetdCssDesignTokens({');
  for (final token in tokens) {
    buffer.writeln('    required this.${token.fieldName},');
  }
  buffer.writeln('    this.fontFaces = const <DtcgFontFace>[],');
  buffer.writeln('  });');
  buffer.writeln();

  buffer.writeln('  /// Baseline light-mode CSS design tokens.');
  buffer.writeln('  factory FacetdCssDesignTokens.baseline() {');
  buffer.writeln('    return const FacetdCssDesignTokens(');
  for (final token in tokens) {
    buffer.writeln(
      '      ${token.fieldName}: ${token.cssClassName}(${_cssDartLiteral(token.category, token.value)}),',
    );
  }
  if (doc.fontFaces.isNotEmpty) {
    buffer.writeln(
      '      fontFaces: <DtcgFontFace>[${doc.fontFaces.map(_fontFaceDartLiteral).join(', ')}],',
    );
  }
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();

  buffer.writeln(
    '  /// Baseline CSS tokens with every `semantic.dark.*` override applied.',
  );
  buffer.writeln('  factory FacetdCssDesignTokens.dark() {');
  buffer.writeln('    return const FacetdCssDesignTokens(');
  for (final token in tokens) {
    final val = token.darkValue ?? token.value;
    buffer.writeln(
      '      ${token.fieldName}: ${token.cssClassName}(${_cssDartLiteral(token.category, val)}),',
    );
  }
  if (doc.fontFaces.isNotEmpty) {
    buffer.writeln(
      '      fontFaces: <DtcgFontFace>[${doc.fontFaces.map(_fontFaceDartLiteral).join(', ')}],',
    );
  }
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();

  _emitCssFromRemoteJson(buffer, tokens);

  buffer.writeln(
    '  /// Returns a copy of these tokens with any provided values replaced.',
  );
  buffer.writeln('  FacetdCssDesignTokens copyWith({');
  for (final token in tokens) {
    buffer.writeln('    ${token.cssClassName}? ${token.fieldName},');
  }
  buffer.writeln('    List<DtcgFontFace>? fontFaces,');
  buffer.writeln('  }) {');
  buffer.writeln('    return FacetdCssDesignTokens(');
  for (final token in tokens) {
    buffer.writeln(
      '      ${token.fieldName}: ${token.fieldName} ?? this.${token.fieldName},',
    );
  }
  buffer.writeln('      fontFaces: fontFaces ?? this.fontFaces,');
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();

  for (final category in DtcgCategory.values) {
    buffer.writeln(
      '  /// Resolves a [${category.cssSealedName}] to its concrete [${category.cssDartType}] value.',
    );
    buffer.writeln(
      '  ${category.cssDartType} resolve${capitalizeTokenSegment(category.key)}(${category.cssSealedName} token) {',
    );
    buffer.writeln('    return switch (token) {');
    for (final token in tokens) {
      if (token.category != category) continue;
      buffer.writeln(
        '      ${token.cssClassName}() => ${token.fieldName}.${category.member},',
      );
    }
    buffer.writeln('    };');
    buffer.writeln('  }');
    buffer.writeln();
  }

  _emitRoleHelpers(buffer, tokens);

  buffer.writeln(
    '  /// Emits all tokens as a map of CSS custom property names to values.',
  );
  buffer.writeln('  Map<String, String> toCssVariables() {');
  buffer.writeln('    final vars = <String, String>{};');
  for (final token in tokens) {
    switch (token.category) {
      case DtcgCategory.surface:
        buffer.writeln(
          "    vars['${token.cssVarName}'] = ${token.fieldName}.color;",
        );
      case DtcgCategory.spacing:
      case DtcgCategory.radius:
        buffer.writeln(
          "    vars['${token.cssVarName}'] = '\${_fmtCssNum(${token.fieldName}.value)}px';",
        );
      case DtcgCategory.elevation:
        buffer.writeln(
          "    vars['${token.cssVarName}'] = elevationToBoxShadow(${token.fieldName}.value);",
        );
        buffer.writeln(
          "    vars['${token.cssVarName}-dp'] = _fmtCssNum(${token.fieldName}.value);",
        );
      case DtcgCategory.motion:
        buffer.writeln(
          "    vars['${token.cssVarName}'] = '\${${token.fieldName}.duration.inMilliseconds}ms';",
        );
      case DtcgCategory.typography:
        buffer.writeln(
          '    for (final entry in ${token.fieldName}.style.toCssDeclarations().entries) {',
        );
        buffer.writeln(
          "      vars['${token.cssVarName}-\${entry.key}'] = entry.value;",
        );
        buffer.writeln('    }');
    }
  }
  buffer.writeln('    return vars;');
  buffer.writeln('  }');
  buffer.writeln();

  buffer.writeln(
    '  /// Renders a CSS stylesheet containing `@font-face`, light, and dark blocks.',
  );
  buffer.writeln('  String toCssStylesheet({');
  buffer.writeln("    String rootSelector = ':root',");
  buffer.writeln("    String darkSelector = '[data-facetd-theme=\"dark\"]',");
  buffer.writeln('    FacetdCssDesignTokens? darkTokens,');
  buffer.writeln('  }) {');
  buffer.writeln(
    '    final dark = darkTokens ?? FacetdCssDesignTokens.dark();',
  );
  buffer.writeln('    final lightVars = toCssVariables();');
  buffer.writeln('    final darkVars = dark.toCssVariables();');
  buffer.writeln('    final out = StringBuffer();');
  buffer.writeln('    final seenFaces = <DtcgFontFace>{};');
  buffer.writeln(
    '    for (final face in <DtcgFontFace>[...fontFaces, ...dark.fontFaces]) {',
  );
  buffer.writeln('      if (seenFaces.add(face)) {');
  buffer.writeln('        out.writeln(face.toCssRule());');
  buffer.writeln('        out.writeln();');
  buffer.writeln('      }');
  buffer.writeln('    }');
  buffer.writeln(
    "    void writeBlock(String selector, Map<String, String> vars, [String indent = '']) {",
  );
  buffer.writeln("      out.writeln('\$indent\$selector {');");
  buffer.writeln('      for (final entry in vars.entries) {');
  buffer.writeln(
    "        out.writeln('\$indent  \${entry.key}: \${entry.value};');",
  );
  buffer.writeln('      }');
  buffer.writeln("      out.writeln('\$indent}');");
  buffer.writeln('    }');
  buffer.writeln('    writeBlock(rootSelector, lightVars);');
  buffer.writeln('    out.writeln();');
  buffer.writeln('    writeBlock(darkSelector, darkVars);');
  buffer.writeln('    out.writeln();');
  buffer.writeln("    out.writeln('@media (prefers-color-scheme: dark) {');");
  buffer.writeln(
    "    writeBlock('\$rootSelector:not([data-facetd-theme=\"light\"])', darkVars, '  ');",
  );
  buffer.writeln("    out.writeln('}');");
  buffer.writeln('    return out.toString();');
  buffer.writeln('  }');
  buffer.writeln();

  buffer.writeln(
    '  /// Converts an elevation level in logical pixels into a CSS `box-shadow`.',
  );
  buffer.writeln('  static String elevationToBoxShadow(double dp) {');
  buffer.writeln("    if (dp <= 0) return 'none';");
  buffer.writeln('    final y1 = (dp * 0.5).toStringAsFixed(1);');
  buffer.writeln('    final b1 = (dp * 1.5).toStringAsFixed(1);');
  buffer.writeln('    final y2 = (dp * 0.25).toStringAsFixed(1);');
  buffer.writeln('    final b2 = (dp * 0.5).toStringAsFixed(1);');
  buffer.writeln(
    "    return '0 \${y1}px \${b1}px rgba(0, 0, 0, 0.14), 0 \${y2}px \${b2}px rgba(0, 0, 0, 0.12)';",
  );
  buffer.writeln('  }');
  buffer.writeln('}');
  buffer.writeln();

  buffer.writeln('String _fmtCssNum(double value) {');
  buffer.writeln('  if (value == value.roundToDouble()) {');
  buffer.writeln('    return value.round().toString();');
  buffer.writeln('  }');
  buffer.writeln('  return value.toString();');
  buffer.writeln('}');

  return buffer.toString();
}

void _emitRoleHelpers(StringBuffer buffer, List<DtcgSemanticToken> tokens) {
  final fields = {for (final t in tokens) t.fieldName};

  String? fallbackFor(DtcgCategory category) {
    for (final token in tokens) {
      if (token.category == category) return token.fieldName;
    }
    return null;
  }

  void writeRoleLookup(
    String methodName,
    String roleType,
    String returnType,
    DtcgCategory category,
    Map<String, String> roleToField,
    String member,
  ) {
    final fallback = fallbackFor(category);
    buffer.writeln(
      '  /// Returns the `${category.key}` token value mapped to [role].',
    );
    buffer.writeln('  $returnType $methodName($roleType role) {');
    buffer.writeln('    return switch (role) {');
    for (final entry in roleToField.entries) {
      final field = fields.contains(entry.value) ? entry.value : fallback!;
      buffer.writeln('      $roleType.${entry.key} => $field.$member,');
    }
    buffer.writeln('    };');
    buffer.writeln('  }');
    buffer.writeln();
  }

  writeRoleLookup(
    'surfaceForRole',
    'FacetdSurfaceRole',
    'String',
    DtcgCategory.surface,
    const {
      'background': 'surfaceBackground',
      'surface': 'surfaceSurface',
      'primary': 'surfacePrimary',
      'onPrimary': 'surfaceOnPrimary',
      'textPrimary': 'surfaceTextPrimary',
      'textSecondary': 'surfaceTextSecondary',
      'error': 'surfaceError',
      'onError': 'surfaceOnError',
      'border': 'surfaceBorder',
    },
    'color',
  );
  writeRoleLookup(
    'spacingForRole',
    'FacetdSpacingRole',
    'double',
    DtcgCategory.spacing,
    const {
      'none': 'spacingNone',
      'sm': 'spacingSm',
      'md': 'spacingMd',
      'lg': 'spacingLg',
      'xl': 'spacingXl',
    },
    'value',
  );
  writeRoleLookup(
    'radiusForRole',
    'FacetdRadiusRole',
    'double',
    DtcgCategory.radius,
    const {
      'small': 'radiusSmall',
      'medium': 'radiusMedium',
      'large': 'radiusLarge',
    },
    'value',
  );
  writeRoleLookup(
    'typographyForRole',
    'FacetdTypographyRole',
    'CssTypography',
    DtcgCategory.typography,
    const {
      'headingLg': 'typographyHeadingLg',
      'headingMd': 'typographyHeadingMd',
      'bodyMd': 'typographyBodyMd',
      'caption': 'typographyCaption',
    },
    'style',
  );
  writeRoleLookup(
    'elevationForRole',
    'FacetdElevationRole',
    'double',
    DtcgCategory.elevation,
    const {
      'none': 'elevationNone',
      'low': 'elevationLow',
      'medium': 'elevationMedium',
      'high': 'elevationHigh',
    },
    'value',
  );
  writeRoleLookup(
    'motionForRole',
    'FacetdMotionRole',
    'Duration',
    DtcgCategory.motion,
    const {
      'fast': 'motionFast',
      'normal': 'motionNormal',
      'slow': 'motionSlow',
    },
    'duration',
  );
}

void _emitCssFromRemoteJson(
  StringBuffer buffer,
  List<DtcgSemanticToken> tokens,
) {
  buffer.writeln(
    '  /// Parses remote W3C DTCG JSON overrides on top of [base] or the baseline palette.',
  );
  buffer.writeln('  factory FacetdCssDesignTokens.fromRemoteJson(');
  buffer.writeln('    Map<String, dynamic> json, {');
  buffer.writeln('    FacetdCssDesignTokens? base,');
  buffer.writeln('    bool parseDark = false,');
  buffer.writeln('  }) {');
  buffer.writeln(
    '    final effectiveBase = base ?? (parseDark ? FacetdCssDesignTokens.dark() : FacetdCssDesignTokens.baseline());',
  );
  buffer.writeln('    String parseCssColor(dynamic v, String fallback) {');
  buffer.writeln('      if (v == null) return fallback;');
  buffer.writeln('      if (v is int) {');
  buffer.writeln('        return DtcgColorValue(v).hexCss;');
  buffer.writeln('      }');
  buffer.writeln("      if (v is String && v.startsWith('#')) {");
  buffer.writeln('        try {');
  buffer.writeln("          return DtcgColorValue.parse(v, 'remote').hexCss;");
  buffer.writeln('        } on DtcgParseException {');
  buffer.writeln('          return fallback;');
  buffer.writeln('        }');
  buffer.writeln('      }');
  buffer.writeln('      return fallback;');
  buffer.writeln('    }');
  buffer.writeln();
  buffer.writeln('    double parseDouble(dynamic v, double fallback) {');
  buffer.writeln('      if (v == null) return fallback;');
  buffer.writeln('      if (v is num) return v.toDouble();');
  buffer.writeln('      if (v is String) {');
  buffer.writeln(
    "        final s = v.endsWith('px') ? v.substring(0, v.length - 2) : v;",
  );
  buffer.writeln('        final d = double.tryParse(s);');
  buffer.writeln('        if (d != null) return d;');
  buffer.writeln('      }');
  buffer.writeln('      return fallback;');
  buffer.writeln('    }');
  buffer.writeln();
  buffer.writeln('    Duration parseDuration(dynamic v, Duration fallback) {');
  buffer.writeln('      if (v == null) return fallback;');
  buffer.writeln('      try {');
  buffer.writeln(
    "        return Duration(microseconds: parseDurationMicros(v, 'remote'));",
  );
  buffer.writeln('      } on DtcgParseException {');
  buffer.writeln('        return fallback;');
  buffer.writeln('      }');
  buffer.writeln('    }');
  buffer.writeln();
  buffer.writeln(
    '    CssTypography parseTypography(dynamic v, CssTypography fallback) {',
  );
  buffer.writeln('      if (v is! Map<Object?, Object?>) return fallback;');
  buffer.writeln(
    '      final map = <String, dynamic>{for (final e in v.entries) e.key.toString(): e.value};',
  );
  buffer.writeln(
    "      final heightRaw = map.containsKey('lineHeight') ? map['lineHeight'] : map['height'];",
  );
  buffer.writeln("      final familyRaw = map['fontFamily'];");
  buffer.writeln('      String? family;');
  buffer.writeln('      List<String>? fallbackFamilies;');
  buffer.writeln(
    '      if (familyRaw is String && familyRaw.trim().isNotEmpty) {',
  );
  buffer.writeln('        family = familyRaw.trim();');
  buffer.writeln(
    '      } else if (familyRaw is List<dynamic> && familyRaw.isNotEmpty) {',
  );
  buffer.writeln('        final stack = <String>[');
  buffer.writeln('          for (final item in familyRaw)');
  buffer.writeln(
    '            if (item is String && item.trim().isNotEmpty) item.trim(),',
  );
  buffer.writeln('        ];');
  buffer.writeln('        if (stack.isNotEmpty) {');
  buffer.writeln('          family = stack.first;');
  buffer.writeln('          fallbackFamilies = stack.skip(1).toList();');
  buffer.writeln('        }');
  buffer.writeln('      }');
  buffer.writeln("      final extraFallbackRaw = map['fontFamilyFallback'];");
  buffer.writeln('      if (extraFallbackRaw is List<dynamic>) {');
  buffer.writeln('        final extra = <String>[');
  buffer.writeln('          for (final item in extraFallbackRaw)');
  buffer.writeln(
    '            if (item is String && item.trim().isNotEmpty) item.trim(),',
  );
  buffer.writeln('        ];');
  buffer.writeln(
    '        fallbackFamilies = <String>[...(fallbackFamilies ?? const <String>[]), ...extra];',
  );
  buffer.writeln('      }');
  buffer.writeln('      int? weight;');
  buffer.writeln("      if (map['fontWeight'] != null) {");
  buffer.writeln('        try {');
  buffer.writeln(
    "          weight = parseFontWeight(map['fontWeight'], 'remote');",
  );
  buffer.writeln('        } on DtcgParseException {');
  buffer.writeln('          weight = null;');
  buffer.writeln('        }');
  buffer.writeln('      }');
  buffer.writeln('      return fallback.copyWith(');
  buffer.writeln(
    "        fontSizePx: map.containsKey('fontSize') ? parseDouble(map['fontSize'], fallback.fontSizePx ?? 14) : null,",
  );
  buffer.writeln('        fontWeight: weight,');
  buffer.writeln(
    '        lineHeight: heightRaw == null ? null : parseDouble(heightRaw, fallback.lineHeight ?? 1),',
  );
  buffer.writeln(
    "        letterSpacingPx: map.containsKey('letterSpacing') ? parseDouble(map['letterSpacing'], fallback.letterSpacingPx ?? 0) : null,",
  );
  buffer.writeln('        fontFamily: family,');
  buffer.writeln(
    '        fontFamilyFallback: fallbackFamilies == null ? null : List<String>.unmodifiable(fallbackFamilies),',
  );
  buffer.writeln('      );');
  buffer.writeln('    }');
  buffer.writeln();
  buffer.writeln('    dynamic findVal(String path) {');
  buffer.writeln('      if (json.containsKey(path)) return json[path];');
  buffer.writeln("      final parts = path.split('.');");
  buffer.writeln('      dynamic cur = json;');
  buffer.writeln('      for (final p in parts) {');
  buffer.writeln(
    '        if (cur is Map<String, dynamic> && cur.containsKey(p)) {',
  );
  buffer.writeln('          cur = cur[p];');
  buffer.writeln('        } else {');
  buffer.writeln('          return null;');
  buffer.writeln('        }');
  buffer.writeln('      }');
  buffer.writeln(
    r"      if (cur is Map<String, dynamic> && cur.containsKey(r'$value')) {",
  );
  buffer.writeln(r"        return cur[r'$value'];");
  buffer.writeln('      }');
  buffer.writeln('      return cur;');
  buffer.writeln('    }');
  buffer.writeln();
  buffer.writeln(
    '    dynamic lookupVal(String semanticKey, String fieldName) {',
  );
  buffer.writeln(
    "      if (parseDark && semanticKey.startsWith('semantic.')) {",
  );
  buffer.writeln(
    "        final darkKey = 'semantic.dark.\${semanticKey.substring('semantic.'.length)}';",
  );
  buffer.writeln('        final darkVal = findVal(darkKey);');
  buffer.writeln('        if (darkVal != null) return darkVal;');
  buffer.writeln('      }');
  buffer.writeln('      return findVal(semanticKey) ?? findVal(fieldName);');
  buffer.writeln('    }');
  buffer.writeln();

  final byField = {for (final t in tokens) t.fieldName: t};
  final textPrimary = byField['surfaceTextPrimary'];
  final background = byField['surfaceBackground'];
  final onPairs = <DtcgSemanticToken, DtcgSemanticToken>{
    if (textPrimary != null && background != null)
      for (final t in tokens)
        if (t.category == DtcgCategory.surface && t.name.startsWith('On'))
          t: ?byField['surface${t.name.substring(2)}'],
  };

  if (onPairs.isNotEmpty) {
    buffer.writeln('    final resolvedTextPrimary = parseCssColor(');
    buffer.writeln(
      "      lookupVal('${textPrimary!.key}', '${textPrimary.fieldName}'),",
    );
    buffer.writeln('      effectiveBase.${textPrimary.fieldName}.color,');
    buffer.writeln('    );');
    buffer.writeln('    final resolvedBackground = parseCssColor(');
    buffer.writeln(
      "      lookupVal('${background!.key}', '${background.fieldName}'),",
    );
    buffer.writeln('      effectiveBase.${background.fieldName}.color,');
    buffer.writeln('    );');
    buffer.writeln('    String contrastingOn(String bgHex) {');
    buffer.writeln('      try {');
    buffer.writeln("        final bg = DtcgColorValue.parse(bgHex, 'bg');");
    buffer.writeln(
      "        final dark = DtcgColorValue.parse(resolvedTextPrimary, 'dark');",
    );
    buffer.writeln(
      "        final light = DtcgColorValue.parse(resolvedBackground, 'light');",
    );
    buffer.writeln(
      '        return dark.contrastRatio(bg) >= light.contrastRatio(bg) ? resolvedTextPrimary : resolvedBackground;',
    );
    buffer.writeln('      } on DtcgParseException {');
    buffer.writeln('        return resolvedTextPrimary;');
    buffer.writeln('      }');
    buffer.writeln('    }');
    buffer.writeln();
    for (final pair in onPairs.values.toSet()) {
      buffer.writeln(
        "    final ${pair.fieldName}Override = lookupVal('${pair.key}', '${pair.fieldName}');",
      );
      buffer.writeln(
        '    final ${pair.fieldName}Remote = parseCssColor(${pair.fieldName}Override, effectiveBase.${pair.fieldName}.color);',
      );
    }
    buffer.writeln();
  }

  buffer.writeln('    var resolvedFontFaces = effectiveBase.fontFaces;');
  buffer.writeln(r"    final rootExtensions = json[r'$extensions'];");
  buffer.writeln('    if (rootExtensions is Map<Object?, Object?>) {');
  buffer.writeln(
    "      final extKey = rootExtensions.containsKey('facetd') ? 'facetd' : 'mfe';",
  );
  buffer.writeln('      final extMap = rootExtensions[extKey];');
  buffer.writeln('      if (extMap is Map<Object?, Object?>) {');
  buffer.writeln("        final facesRaw = extMap['fontFaces'];");
  buffer.writeln('        if (facesRaw is List<dynamic>) {');
  buffer.writeln('          final parsedFaces = <DtcgFontFace>[];');
  buffer.writeln('          for (var i = 0; i < facesRaw.length; i++) {');
  buffer.writeln('            try {');
  buffer.writeln(
    r"              parsedFaces.add(DtcgFontFace.parse(facesRaw[i], 'remote.\$extensions.$extKey.fontFaces[$i]'));",
  );
  buffer.writeln('            } on DtcgParseException {');
  buffer.writeln(
    '              // Ignore malformed remote @font-face entries.',
  );
  buffer.writeln('            }');
  buffer.writeln('          }');
  buffer.writeln(
    '          resolvedFontFaces = List<DtcgFontFace>.unmodifiable(parsedFaces);',
  );
  buffer.writeln('        }');
  buffer.writeln('      }');
  buffer.writeln('    }');
  buffer.writeln();

  buffer.writeln('    return FacetdCssDesignTokens(');
  for (final token in tokens) {
    final parser = switch (token.category) {
      DtcgCategory.surface => 'parseCssColor',
      DtcgCategory.typography => 'parseTypography',
      DtcgCategory.motion => 'parseDuration',
      DtcgCategory.spacing ||
      DtcgCategory.radius ||
      DtcgCategory.elevation => 'parseDouble',
    };
    final pair = onPairs[token];
    final fallback = pair != null
        ? '(${pair.fieldName}Override != null ? contrastingOn(${pair.fieldName}Remote) : effectiveBase.${token.fieldName}.${token.category.member})'
        : 'effectiveBase.${token.fieldName}.${token.category.member}';
    buffer.writeln(
      "      ${token.fieldName}: ${token.cssClassName}($parser(lookupVal('${token.key}', '${token.fieldName}'), $fallback)),",
    );
  }
  buffer.writeln('      fontFaces: resolvedFontFaces,');
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();
}

/// Emits a downstream pure-Dart CSS theme file (`.theme.css_tokens.g.dart`)
/// that inherits default baseline/dark tokens via `copyWith()` from [doc].
String emitCssThemeTokensDart(DtcgTokenDocument doc, {required String prefix}) {
  for (final token in doc.tokens) {
    if (!standardFacetdTokenFields.contains(token.fieldName)) {
      throw DtcgParseException(
        token.key,
        'Unknown semantic token "${token.fieldName}" (${token.key}) in theme preset.',
      );
    }
  }

  final buffer = StringBuffer();
  buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
  buffer.writeln();
  buffer.writeln(
    "import 'package:facetd_tokens_jaspr/facetd_tokens_jaspr.dart';",
  );
  buffer.writeln();

  void emitPreset({
    required String name,
    required String baseFactory,
    required bool dark,
  }) {
    buffer.writeln('FacetdCssDesignTokens $name() {');
    buffer.writeln('  return FacetdCssDesignTokens.$baseFactory().copyWith(');
    for (final token in doc.tokens) {
      final value = dark ? (token.darkValue ?? token.value) : token.value;
      buffer.writeln(
        '    ${token.fieldName}: const ${token.cssClassName}(${_cssDartLiteral(token.category, value)}),',
      );
    }
    if (doc.fontFaces.isNotEmpty) {
      buffer.writeln(
        '    fontFaces: const <DtcgFontFace>[${doc.fontFaces.map(_fontFaceDartLiteral).join(', ')}],',
      );
    }
    buffer.writeln('  );');
    buffer.writeln('}');
    buffer.writeln();
  }

  emitPreset(name: '${prefix}CssTokens', baseFactory: 'baseline', dark: false);
  emitPreset(name: '${prefix}CssDarkTokens', baseFactory: 'dark', dark: true);

  buffer.writeln('String ${prefix}CssTokenStylesheet() =>');
  buffer.writeln(
    '    ${prefix}CssTokens().toCssStylesheet(darkTokens: ${prefix}CssDarkTokens());',
  );

  return buffer.toString();
}

String _cssDartLiteral(DtcgCategory category, Object value) {
  switch (category) {
    case DtcgCategory.surface:
      return "'${_escapeDartString((value as DtcgColorValue).hexCss)}'";
    case DtcgCategory.spacing:
    case DtcgCategory.radius:
    case DtcgCategory.elevation:
      return _formatCssNum(value as double);
    case DtcgCategory.typography:
      final typo = value as DtcgTypographyValue;
      final args = <String>[];
      if (typo.fontFamily != null) {
        args.add("fontFamily: '${_escapeDartString(typo.fontFamily!)}'");
      }
      if (typo.fontFamilyFallback.isNotEmpty) {
        final items = typo.fontFamilyFallback
            .map((f) => "'${_escapeDartString(f)}'")
            .join(', ');
        args.add('fontFamilyFallback: <String>[$items]');
      }
      if (typo.fontSizePx != null) {
        args.add('fontSizePx: ${_formatCssNum(typo.fontSizePx!)}');
      }
      if (typo.fontWeight != null) {
        args.add('fontWeight: ${typo.fontWeight}');
      }
      if (typo.lineHeight != null) {
        args.add('lineHeight: ${_formatCssNum(typo.lineHeight!)}');
      }
      if (typo.letterSpacingPx != null) {
        args.add('letterSpacingPx: ${_formatCssNum(typo.letterSpacingPx!)}');
      }
      return 'CssTypography(${args.join(', ')})';
    case DtcgCategory.motion:
      final micros = value as int;
      if (micros % 1000 == 0) {
        return 'Duration(milliseconds: ${micros ~/ 1000})';
      }
      return 'Duration(microseconds: $micros)';
  }
}

String _fontFaceDartLiteral(DtcgFontFace face) {
  final args = <String>[
    "family: '${_escapeDartString(face.family)}'",
    "src: '${_escapeDartString(face.src)}'",
    if (face.format != null) "format: '${_escapeDartString(face.format!)}'",
    if (face.weight != null) "weight: '${_escapeDartString(face.weight!)}'",
    if (face.style != null) "style: '${_escapeDartString(face.style!)}'",
    if (face.display != 'swap') "display: '${_escapeDartString(face.display)}'",
  ];
  return 'DtcgFontFace(${args.join(', ')})';
}

String _escapeDartString(String value) => value
    .replaceAll('\\', '\\\\')
    .replaceAll("'", "\\'")
    .replaceAll(r'$', r'\$')
    .replaceAll('\r', r'\r')
    .replaceAll('\n', r'\n');

String _formatCssNum(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}
