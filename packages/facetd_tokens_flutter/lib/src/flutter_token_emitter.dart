import 'package:facetd_tokens_core/ir.dart';

/// Emits Flutter `ThemeExtension<FacetdDesignTokens>` Dart source from a parsed
/// [DtcgTokenDocument].
String emitFlutterTokensDart(DtcgTokenDocument doc) {
  final tokens = doc.tokens;
  final buffer = StringBuffer();
  buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
  buffer.writeln();
  buffer.writeln(
    '/// Generated Flutter `ThemeExtension` tokens compiled from W3C DTCG JSON.',
  );
  buffer.writeln('library;');
  buffer.writeln();
  buffer.writeln("import 'dart:ui' as ui;");
  buffer.writeln("import 'package:material_ui/material_ui.dart';");
  buffer.writeln();

  for (final category in DtcgCategory.values) {
    buffer.writeln(
      '/// Sealed base type for generated `${category.key}` design tokens.',
    );
    buffer.writeln('sealed class ${category.sealedName} {');
    buffer.writeln('  /// Resolved `${category.key}` value for this token.');
    buffer.writeln('  final ${category.dartType} ${category.member};');
    buffer.writeln();
    buffer.writeln(
      '  /// Creates a `${category.key}` token wrapping [${category.member}].',
    );
    buffer.writeln('  const ${category.sealedName}(this.${category.member});');
    buffer.writeln('}');
    buffer.writeln();
  }

  for (final token in tokens) {
    buffer.writeln(
      '/// Semantic `${token.key}` token of type [${token.category.sealedName}].',
    );
    buffer.writeln(
      'final class ${token.className} extends ${token.category.sealedName} {',
    );
    buffer.writeln('  /// Creates a `${token.key}` token.');
    buffer.writeln(
      '  const ${token.className}(super.${token.category.member});',
    );
    buffer.writeln('}');
    buffer.writeln();
  }

  buffer.writeln(
    '/// Flutter `ThemeExtension` holding all generated semantic design tokens.',
  );
  buffer.writeln(
    'class FacetdDesignTokens extends ThemeExtension<FacetdDesignTokens> {',
  );
  for (final token in tokens) {
    buffer.writeln('  /// Token value for `${token.key}`.');
    buffer.writeln('  final ${token.className} ${token.fieldName};');
  }
  buffer.writeln();

  buffer.writeln('  /// Creates a [FacetdDesignTokens] instance.');
  buffer.writeln('  const FacetdDesignTokens({');
  for (final token in tokens) {
    buffer.writeln('    required this.${token.fieldName},');
  }
  buffer.writeln('  });');
  buffer.writeln();

  buffer.writeln('  /// Baseline light-mode design tokens.');
  buffer.writeln('  factory FacetdDesignTokens.baseline() {');
  buffer.writeln('    return const FacetdDesignTokens(');
  for (final token in tokens) {
    buffer.writeln(
      '      ${token.fieldName}: ${token.className}(${_flutterLiteral(token.category, token.value)}),',
    );
  }
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();

  buffer.writeln(
    '  /// Baseline tokens with every `semantic.dark.*` override applied.',
  );
  buffer.writeln('  factory FacetdDesignTokens.dark() {');
  buffer.writeln('    return const FacetdDesignTokens(');
  for (final token in tokens) {
    final val = token.darkValue ?? token.value;
    buffer.writeln(
      '      ${token.fieldName}: ${token.className}(${_flutterLiteral(token.category, val)}),',
    );
  }
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();

  _emitFromRemoteJson(buffer, tokens);

  for (final category in DtcgCategory.values) {
    buffer.writeln(
      '  /// Resolves a [${category.sealedName}] to its concrete [${category.dartType}] value.',
    );
    buffer.writeln(
      '  ${category.dartType} resolve${capitalizeTokenSegment(category.key)}(${category.sealedName} token) {',
    );
    buffer.writeln('    return switch (token) {');
    for (final token in tokens) {
      if (token.category != category) continue;
      buffer.writeln(
        '      ${token.className}() => ${token.fieldName}.${category.member},',
      );
    }
    buffer.writeln('    };');
    buffer.writeln('  }');
    buffer.writeln();
  }

  buffer.writeln('  @override');
  buffer.writeln('  FacetdDesignTokens copyWith({');
  for (final token in tokens) {
    buffer.writeln('    ${token.className}? ${token.fieldName},');
  }
  buffer.writeln('  }) {');
  buffer.writeln('    return FacetdDesignTokens(');
  for (final token in tokens) {
    buffer.writeln(
      '      ${token.fieldName}: ${token.fieldName} ?? this.${token.fieldName},',
    );
  }
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();

  buffer.writeln('  @override');
  buffer.writeln(
    '  FacetdDesignTokens lerp(ThemeExtension<FacetdDesignTokens>? other, double t) {',
  );
  buffer.writeln('    if (other is! FacetdDesignTokens) {');
  buffer.writeln('      return this;');
  buffer.writeln('    }');
  buffer.writeln('    return FacetdDesignTokens(');
  for (final token in tokens) {
    buffer.writeln(
      '      ${token.fieldName}: ${token.className}(${_lerpExpression(token)}),',
    );
  }
  buffer.writeln('    );');
  buffer.writeln('  }');
  const requiredForTheme = <String>{
    'surfaceBackground',
    'surfaceSurface',
    'surfacePrimary',
    'surfaceOnPrimary',
    'surfaceTextPrimary',
    'surfaceTextSecondary',
    'surfaceError',
    'surfaceOnError',
    'surfaceBorder',
    'radiusMedium',
    'typographyHeadingLg',
    'typographyHeadingMd',
    'typographyBodyMd',
    'typographyCaption',
  };
  final tokenFieldNames = <String>{for (final t in tokens) t.fieldName};
  if (requiredForTheme.every(tokenFieldNames.contains)) {
    buffer.writeln();
    _emitToThemeData(buffer);
  }
  buffer.writeln('}');
  buffer.writeln();

  buffer.writeln(
    '/// Convenience getter for reading [FacetdDesignTokens] from [BuildContext].',
  );
  buffer.writeln('extension FacetdDesignTokensBuildContext on BuildContext {');
  buffer.writeln(
    '  /// Active [FacetdDesignTokens] extension, falling back to [FacetdDesignTokens.baseline].',
  );
  buffer.writeln('  FacetdDesignTokens get tokens =>');
  buffer.writeln(
    '      Theme.of(this).extension<FacetdDesignTokens>() ?? FacetdDesignTokens.baseline();',
  );
  buffer.writeln('}');

  return buffer.toString();
}

void _emitToThemeData(StringBuffer buffer) {
  buffer.writeln(
    '  /// Builds a Material 3 [ThemeData] derived strictly from these semantic tokens.',
  );
  buffer.writeln(
    '  ThemeData toThemeData({Brightness brightness = Brightness.light}) {',
  );
  buffer.writeln('    final primary = resolveSurface(surfacePrimary);');
  buffer.writeln('    final onPrimary = resolveSurface(surfaceOnPrimary);');
  buffer.writeln('    final background = resolveSurface(surfaceBackground);');
  buffer.writeln('    final surface = resolveSurface(surfaceSurface);');
  buffer.writeln('    final ink = resolveSurface(surfaceTextPrimary);');
  buffer.writeln('    final muted = resolveSurface(surfaceTextSecondary);');
  buffer.writeln('    final error = resolveSurface(surfaceError);');
  buffer.writeln('    final onError = resolveSurface(surfaceOnError);');
  buffer.writeln('    final border = resolveSurface(surfaceBorder);');
  buffer.writeln('    final radius = resolveRadius(radiusMedium);');
  buffer.writeln('    final display = resolveTypography(typographyHeadingLg);');
  buffer.writeln('    final title = resolveTypography(typographyHeadingMd);');
  buffer.writeln('    final body = resolveTypography(typographyBodyMd);');
  buffer.writeln('    final caption = resolveTypography(typographyCaption);');
  buffer.writeln(
    '    final buttonText = body.copyWith(fontWeight: FontWeight.w500);',
  );
  buffer.writeln('    final buttonShape = RoundedRectangleBorder(');
  buffer.writeln('      borderRadius: BorderRadius.circular(radius),');
  buffer.writeln('    );');
  buffer.writeln();
  buffer.writeln('    return ThemeData(');
  buffer.writeln('      useMaterial3: true,');
  buffer.writeln('      colorScheme: ColorScheme(');
  buffer.writeln('        brightness: brightness,');
  buffer.writeln('        primary: primary,');
  buffer.writeln('        onPrimary: onPrimary,');
  buffer.writeln('        secondary: primary,');
  buffer.writeln('        onSecondary: onPrimary,');
  buffer.writeln('        error: error,');
  buffer.writeln('        onError: onError,');
  buffer.writeln('        surface: background,');
  buffer.writeln('        surfaceContainerHighest: surface,');
  buffer.writeln('        onSurface: ink,');
  buffer.writeln('        onSurfaceVariant: muted,');
  buffer.writeln('        outline: border,');
  buffer.writeln('      ),');
  buffer.writeln('      scaffoldBackgroundColor: background,');
  buffer.writeln('      dividerColor: border,');
  buffer.writeln('      textTheme: TextTheme(');
  buffer.writeln('        displayLarge: display.copyWith(color: ink),');
  buffer.writeln('        displayMedium: title.copyWith(color: ink),');
  buffer.writeln('        displaySmall: title.copyWith(color: ink),');
  buffer.writeln('        headlineLarge: display.copyWith(color: ink),');
  buffer.writeln('        headlineMedium: title.copyWith(color: ink),');
  buffer.writeln('        headlineSmall: title.copyWith(color: ink),');
  buffer.writeln('        titleLarge: title.copyWith(color: ink),');
  buffer.writeln(
    '        titleMedium: body.copyWith(fontWeight: FontWeight.w600, color: ink),',
  );
  buffer.writeln(
    '        titleSmall: caption.copyWith(fontWeight: FontWeight.w600, color: ink),',
  );
  buffer.writeln('        bodyLarge: body.copyWith(color: ink),');
  buffer.writeln('        bodyMedium: body.copyWith(color: ink),');
  buffer.writeln('        bodySmall: caption.copyWith(color: muted),');
  buffer.writeln('        labelLarge: buttonText.copyWith(color: ink),');
  buffer.writeln('        labelMedium: caption.copyWith(color: ink),');
  buffer.writeln('        labelSmall: caption.copyWith(color: muted),');
  buffer.writeln('      ),');
  buffer.writeln('      appBarTheme: AppBarTheme(');
  buffer.writeln('        backgroundColor: surface,');
  buffer.writeln('        foregroundColor: ink,');
  buffer.writeln('        titleTextStyle: title.copyWith(color: ink),');
  buffer.writeln('        elevation: 0,');
  buffer.writeln('        scrolledUnderElevation: 0,');
  buffer.writeln('      ),');
  buffer.writeln('      filledButtonTheme: FilledButtonThemeData(');
  buffer.writeln('        style: FilledButton.styleFrom(');
  buffer.writeln('          backgroundColor: primary,');
  buffer.writeln('          foregroundColor: onPrimary,');
  buffer.writeln('          minimumSize: const Size(64, 48),');
  buffer.writeln('          shape: buttonShape,');
  buffer.writeln('          textStyle: buttonText,');
  buffer.writeln('        ),');
  buffer.writeln('      ),');
  buffer.writeln('      outlinedButtonTheme: OutlinedButtonThemeData(');
  buffer.writeln('        style: OutlinedButton.styleFrom(');
  buffer.writeln('          foregroundColor: primary,');
  buffer.writeln('          side: BorderSide(color: border),');
  buffer.writeln('          minimumSize: const Size(64, 48),');
  buffer.writeln('          shape: buttonShape,');
  buffer.writeln('          textStyle: buttonText,');
  buffer.writeln('        ),');
  buffer.writeln('      ),');
  buffer.writeln('      textButtonTheme: TextButtonThemeData(');
  buffer.writeln('        style: TextButton.styleFrom(');
  buffer.writeln('          foregroundColor: primary,');
  buffer.writeln('          minimumSize: const Size(64, 48),');
  buffer.writeln('          shape: buttonShape,');
  buffer.writeln('          textStyle: buttonText,');
  buffer.writeln('        ),');
  buffer.writeln('      ),');
  buffer.writeln('      navigationBarTheme: NavigationBarThemeData(');
  buffer.writeln('        backgroundColor: surface,');
  buffer.writeln('        indicatorColor: primary.withValues(alpha: 0.16),');
  buffer.writeln('        labelTextStyle: WidgetStatePropertyAll<TextStyle>(');
  buffer.writeln('          caption.copyWith(color: ink),');
  buffer.writeln('        ),');
  buffer.writeln('      ),');
  buffer.writeln('      extensions: <ThemeExtension<dynamic>>[this],');
  buffer.writeln('    );');
  buffer.writeln('  }');
}

void _emitFromRemoteJson(StringBuffer buffer, List<DtcgSemanticToken> tokens) {
  buffer.writeln(
    '  /// Parses remote W3C DTCG JSON overrides on top of [base] or the baseline palette.',
  );
  buffer.writeln('  factory FacetdDesignTokens.fromRemoteJson(');
  buffer.writeln('    Map<String, dynamic> json, {');
  buffer.writeln('    FacetdDesignTokens? base,');
  buffer.writeln('    bool parseDark = false,');
  buffer.writeln('    String? fontPackage,');
  buffer.writeln('  }) {');
  buffer.writeln(
    '    final effectiveBase = base ?? (parseDark ? FacetdDesignTokens.dark() : FacetdDesignTokens.baseline());',
  );
  buffer.writeln('    String? resolvedDocFontPackage = fontPackage;');
  buffer.writeln('    if (resolvedDocFontPackage == null) {');
  buffer.writeln(r"      final rootExt = json[r'$extensions'];");
  buffer.writeln('      if (rootExt is Map<Object?, Object?>) {');
  buffer.writeln("        final extMap = rootExt['facetd'] ?? rootExt['mfe'];");
  buffer.writeln('        if (extMap is Map<Object?, Object?>) {');
  buffer.writeln("          final rawPkg = extMap['fontPackage'];");
  buffer.writeln(
    '          if (rawPkg is String && rawPkg.trim().isNotEmpty) {',
  );
  buffer.writeln('            resolvedDocFontPackage = rawPkg.trim();');
  buffer.writeln('          }');
  buffer.writeln('        }');
  buffer.writeln('      }');
  buffer.writeln('    } else if (resolvedDocFontPackage.trim().isEmpty) {');
  buffer.writeln('      resolvedDocFontPackage = null;');
  buffer.writeln('    } else {');
  buffer.writeln(
    '      resolvedDocFontPackage = resolvedDocFontPackage.trim();',
  );
  buffer.writeln('    }');
  buffer.writeln('    Color parseColor(dynamic v, Color fallback) {');
  buffer.writeln('      if (v == null) return fallback;');
  buffer.writeln('      if (v is int) return Color(v);');
  buffer.writeln("      if (v is String && v.startsWith('#')) {");
  buffer.writeln('        var hex = v.substring(1);');
  buffer.writeln("        if (hex.length == 6) hex = 'FF\$hex';");
  buffer.writeln('        final val = int.tryParse(hex, radix: 16);');
  buffer.writeln('        if (val != null) return Color(val);');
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
  buffer.writeln(
    '      if (v is num) return Duration(microseconds: (v * 1000).round());',
  );
  buffer.writeln('      if (v is String) {');
  buffer.writeln('        final s = v.trim().toLowerCase();');
  buffer.writeln("        if (s.endsWith('ms')) {");
  buffer.writeln(
    '          final d = double.tryParse(s.substring(0, s.length - 2));',
  );
  buffer.writeln(
    '          if (d != null) return Duration(microseconds: (d * 1000).round());',
  );
  buffer.writeln("        } else if (s.endsWith('s')) {");
  buffer.writeln(
    '          final d = double.tryParse(s.substring(0, s.length - 1));',
  );
  buffer.writeln(
    '          if (d != null) return Duration(microseconds: (d * 1000000).round());',
  );
  buffer.writeln('        } else {');
  buffer.writeln('          final d = double.tryParse(s);');
  buffer.writeln(
    '          if (d != null) return Duration(microseconds: (d * 1000).round());',
  );
  buffer.writeln('        }');
  buffer.writeln('      }');
  buffer.writeln('      return fallback;');
  buffer.writeln('    }');
  buffer.writeln();
  buffer.writeln('    FontWeight? parseFontWeight(dynamic w) {');
  buffer.writeln('      if (w is num) {');
  buffer.writeln('        final index = (w / 100).round() - 1;');
  buffer.writeln(
    '        if (index >= 0 && index < FontWeight.values.length) {',
  );
  buffer.writeln('          return FontWeight.values[index];');
  buffer.writeln('        }');
  buffer.writeln('        return null;');
  buffer.writeln('      }');
  buffer.writeln('      if (w is String) {');
  buffer.writeln('        final s = w.trim().toLowerCase();');
  buffer.writeln('        const names = <String, int>{');
  for (final entry in DtcgTypographyValue.fontWeightNames.entries) {
    buffer.writeln("          '${entry.key}': ${entry.value},");
  }
  buffer.writeln('        };');
  buffer.writeln('        final named = names[s];');
  buffer.writeln('        if (named != null) return parseFontWeight(named);');
  buffer.writeln(
    "        final n = num.tryParse(s.startsWith('w') ? s.substring(1) : s);",
  );
  buffer.writeln('        if (n != null) return parseFontWeight(n);');
  buffer.writeln('      }');
  buffer.writeln('      return null;');
  buffer.writeln('    }');
  buffer.writeln();
  buffer.writeln(
    '    TextStyle parseTextStyle(dynamic v, TextStyle fallback) {',
  );
  buffer.writeln('      if (v is! Map<Object?, Object?>) return fallback;');
  buffer.writeln(
    '      final map = <String, dynamic>{for (final e in v.entries) e.key.toString(): e.value};',
  );
  buffer.writeln(
    "      final heightRaw = map.containsKey('lineHeight') ? map['lineHeight'] : map['height'];",
  );
  buffer.writeln("      final familyRaw = map['fontFamily'];");
  buffer.writeln('      String? parsedFamily;');
  buffer.writeln('      List<String>? parsedFallback;');
  buffer.writeln(
    '      if (familyRaw is String && familyRaw.trim().isNotEmpty) {',
  );
  buffer.writeln('        parsedFamily = familyRaw.trim();');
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
  buffer.writeln('          parsedFamily = stack.first;');
  buffer.writeln('          parsedFallback = stack.skip(1).toList();');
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
    '        parsedFallback = <String>[...(parsedFallback ?? const <String>[]), ...extra];',
  );
  buffer.writeln('      }');
  buffer.writeln('      var hasExplicitPkg = false;');
  buffer.writeln('      String? tokenPkg;');
  buffer.writeln(r"      final extRaw = map[r'$extensions'];");
  buffer.writeln('      if (extRaw is Map<Object?, Object?>) {');
  buffer.writeln("        final extMap = extRaw['facetd'] ?? extRaw['mfe'];");
  buffer.writeln(
    "        if (extMap is Map<Object?, Object?> && extMap.containsKey('fontPackage')) {",
  );
  buffer.writeln('          hasExplicitPkg = true;');
  buffer.writeln("          final p = extMap['fontPackage'];");
  buffer.writeln(
    '          tokenPkg = (p is String && p.trim().isNotEmpty) ? p.trim() : null;',
  );
  buffer.writeln('        }');
  buffer.writeln('      }');
  buffer.writeln("      if (map.containsKey('fontPackage')) {");
  buffer.writeln('        hasExplicitPkg = true;');
  buffer.writeln("        final p = map['fontPackage'];");
  buffer.writeln(
    '        tokenPkg = (p is String && p.trim().isNotEmpty) ? p.trim() : null;',
  );
  buffer.writeln('      }');
  buffer.writeln(
    '      final resolvedPkg = hasExplicitPkg ? tokenPkg : resolvedDocFontPackage;',
  );
  buffer.writeln(
    '      final rawFamily = parsedFamily ?? fallback.fontFamily;',
  );
  buffer.writeln(
    "      final qualifiedFamily = (resolvedPkg != null && rawFamily != null && !rawFamily.startsWith('packages/'))",
  );
  buffer.writeln("          ? 'packages/\$resolvedPkg/\$rawFamily'");
  buffer.writeln('          : parsedFamily;');
  buffer.writeln(
    "      final effectiveSize = map.containsKey('fontSize') ? parseDouble(map['fontSize'], fallback.fontSize ?? 14) : fallback.fontSize;",
  );
  buffer.writeln(
    "      final effectiveWeight = parseFontWeight(map['fontWeight']) ?? fallback.fontWeight;",
  );
  buffer.writeln(
    '      final effectiveHeight = heightRaw == null ? fallback.height : parseDouble(heightRaw, fallback.height ?? 1);',
  );
  buffer.writeln(
    "      final effectiveLetterSpacing = map.containsKey('letterSpacing') ? parseDouble(map['letterSpacing'], fallback.letterSpacing ?? 0) : fallback.letterSpacing;",
  );
  buffer.writeln(
    '      final effectiveFallback = parsedFallback == null ? fallback.fontFamilyFallback : List<String>.unmodifiable(parsedFallback);',
  );
  buffer.writeln('      return fallback.copyWith(');
  buffer.writeln('        fontSize: effectiveSize,');
  buffer.writeln('        fontWeight: effectiveWeight,');
  buffer.writeln('        height: effectiveHeight,');
  buffer.writeln('        letterSpacing: effectiveLetterSpacing,');
  buffer.writeln('        fontFamily: qualifiedFamily,');
  buffer.writeln('        fontFamilyFallback: effectiveFallback,');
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
    buffer.writeln('    final resolvedTextPrimary = parseColor(');
    buffer.writeln(
      "      lookupVal('${textPrimary!.key}', '${textPrimary.fieldName}'),",
    );
    buffer.writeln('      effectiveBase.${textPrimary.fieldName}.color,');
    buffer.writeln('    );');
    buffer.writeln('    final resolvedBackground = parseColor(');
    buffer.writeln(
      "      lookupVal('${background!.key}', '${background.fieldName}'),",
    );
    buffer.writeln('      effectiveBase.${background.fieldName}.color,');
    buffer.writeln('    );');
    buffer.writeln();
    buffer.writeln(
      '    /// Whichever resolved palette text/surface color contrasts more with [background].',
    );
    buffer.writeln('    Color contrastingOn(Color background) {');
    buffer.writeln('      double ratio(Color a, Color b) {');
    buffer.writeln(
      '        final la = a.computeLuminance(), lb = b.computeLuminance();',
    );
    buffer.writeln(
      '        return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);',
    );
    buffer.writeln('      }');
    buffer.writeln(
      '      return ratio(resolvedTextPrimary, background) >= ratio(resolvedBackground, background)',
    );
    buffer.writeln('          ? resolvedTextPrimary');
    buffer.writeln('          : resolvedBackground;');
    buffer.writeln('    }');
    buffer.writeln();
    for (final pair in onPairs.values.toSet()) {
      buffer.writeln(
        "    final ${pair.fieldName}Override = lookupVal('${pair.key}', '${pair.fieldName}');",
      );
      buffer.writeln(
        '    final ${pair.fieldName}Remote = parseColor(${pair.fieldName}Override, effectiveBase.${pair.fieldName}.color);',
      );
    }
    buffer.writeln();
  }

  buffer.writeln('    return FacetdDesignTokens(');
  for (final token in tokens) {
    final parser = _remoteParser(token.category);
    final pair = onPairs[token];
    final fallback = pair != null
        ? '(${pair.fieldName}Override != null ? contrastingOn(${pair.fieldName}Remote) : effectiveBase.${token.fieldName}.${token.category.member})'
        : 'effectiveBase.${token.fieldName}.${token.category.member}';
    buffer.writeln(
      "      ${token.fieldName}: ${token.className}($parser(lookupVal('${token.key}', '${token.fieldName}'), $fallback)),",
    );
  }
  buffer.writeln('    );');
  buffer.writeln('  }');
  buffer.writeln();
}

/// Emits a downstream Flutter theme file (`.theme.tokens.g.dart`) that inherits
/// default baseline/dark tokens via `copyWith()` from [doc] and builds matching
/// Material 3 [ThemeData].
String emitFlutterThemeTokensDart(
  DtcgTokenDocument doc, {
  required String prefix,
}) {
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
    "import 'package:facetd_tokens_flutter/facetd_tokens_flutter.dart';",
  );
  buffer.writeln("import 'package:material_ui/material_ui.dart';");
  buffer.writeln();

  void emitPreset({
    required String name,
    required String baseFactory,
    required bool dark,
  }) {
    buffer.writeln('FacetdDesignTokens $name() {');
    buffer.writeln('  return FacetdDesignTokens.$baseFactory().copyWith(');
    for (final token in doc.tokens) {
      final value = dark ? (token.darkValue ?? token.value) : token.value;
      buffer.writeln(
        '    ${token.fieldName}: const ${token.className}(${_flutterLiteral(token.category, value)}),',
      );
    }
    buffer.writeln('  );');
    buffer.writeln('}');
    buffer.writeln();
  }

  emitPreset(name: '${prefix}Tokens', baseFactory: 'baseline', dark: false);
  emitPreset(name: '${prefix}DarkTokens', baseFactory: 'dark', dark: true);

  buffer.writeln(
    'ThemeData ${prefix}ThemeData({Brightness brightness = Brightness.light}) {',
  );
  buffer.writeln('  final tokens = brightness == Brightness.dark');
  buffer.writeln('      ? ${prefix}DarkTokens()');
  buffer.writeln('      : ${prefix}Tokens();');
  buffer.writeln('  return tokens.toThemeData(brightness: brightness);');
  buffer.writeln('}');

  return buffer.toString();
}

String _remoteParser(DtcgCategory category) => switch (category) {
  DtcgCategory.surface => 'parseColor',
  DtcgCategory.typography => 'parseTextStyle',
  DtcgCategory.motion => 'parseDuration',
  DtcgCategory.spacing ||
  DtcgCategory.radius ||
  DtcgCategory.elevation => 'parseDouble',
};

String _lerpExpression(DtcgSemanticToken token) {
  final f = token.fieldName;
  final m = token.category.member;
  return switch (token.category) {
    DtcgCategory.surface => 'Color.lerp(this.$f.$m, other.$f.$m, t)!',
    DtcgCategory.typography => 'TextStyle.lerp(this.$f.$m, other.$f.$m, t)!',
    DtcgCategory.motion =>
      'Duration(microseconds: ui.lerpDouble(this.$f.$m.inMicroseconds, other.$f.$m.inMicroseconds, t)!.round())',
    DtcgCategory.spacing ||
    DtcgCategory.radius ||
    DtcgCategory.elevation => 'ui.lerpDouble(this.$f.$m, other.$f.$m, t)!',
  };
}

String _flutterLiteral(DtcgCategory category, Object value) {
  switch (category) {
    case DtcgCategory.surface:
      return (value as DtcgColorValue).flutterColorLiteral;
    case DtcgCategory.spacing:
    case DtcgCategory.radius:
    case DtcgCategory.elevation:
      return _formatNum(value as double);
    case DtcgCategory.typography:
      final typo = value as DtcgTypographyValue;
      final args = <String>[];
      if (typo.fontFamily != null) {
        final qualifiedFamily =
            (typo.fontPackage != null &&
                !typo.fontFamily!.startsWith('packages/'))
            ? 'packages/${typo.fontPackage!}/${typo.fontFamily!}'
            : typo.fontFamily!;
        args.add("fontFamily: '${_escapeFlutterDartString(qualifiedFamily)}'");
      }
      if (typo.fontFamilyFallback.isNotEmpty) {
        final items = typo.fontFamilyFallback
            .map((f) => "'${_escapeFlutterDartString(f)}'")
            .join(', ');
        args.add('fontFamilyFallback: <String>[$items]');
      }
      if (typo.fontSizePx != null) {
        args.add('fontSize: ${_formatNum(typo.fontSizePx!)}');
      }
      if (typo.fontWeight != null) {
        args.add('fontWeight: FontWeight.w${typo.fontWeight}');
      }
      if (typo.letterSpacingPx != null) {
        args.add('letterSpacing: ${_formatNum(typo.letterSpacingPx!)}');
      }
      if (typo.lineHeight != null) {
        args.add('height: ${_formatNum(typo.lineHeight!)}');
      }
      return 'TextStyle(${args.join(', ')})';
    case DtcgCategory.motion:
      final micros = value as int;
      if (micros % 1000 == 0) {
        return 'Duration(milliseconds: ${micros ~/ 1000})';
      }
      return 'Duration(microseconds: $micros)';
  }
}

String _escapeFlutterDartString(String value) => value
    .replaceAll('\\', '\\\\')
    .replaceAll("'", "\\'")
    .replaceAll(r'$', r'\$')
    .replaceAll('\r', r'\r')
    .replaceAll('\n', r'\n');

String _formatNum(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}
