import 'dart:async';
import 'dart:convert';
import 'package:build/build.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

Builder w3cDesignTokenBuilder(BuilderOptions options) => W3cDesignTokenBuilder();

/// Describes one semantic token category and how it is lowered to Dart.
///
/// Every category produces a `sealed class <Sealed>Token` with a single
/// `final <dartType> <member>` and one `final class` variant per semantic
/// token in that category (INV-03).
class _Category {
  final String key;
  final String member;
  final String dartType;

  const _Category(this.key, this.member, this.dartType);

  String get sealedName => '${_capitalize(key)}Token';
}

const _categories = <_Category>[
  _Category('color', 'color', 'Color'),
  _Category('spacing', 'value', 'double'),
  _Category('shape', 'value', 'double'),
  _Category('typography', 'style', 'TextStyle'),
  _Category('elevation', 'value', 'double'),
  _Category('motion', 'duration', 'Duration'),
  _Category('easing', 'curve', 'Curve'),
];

/// Material Design 3 color roles generated from `md3.seed`, in Flutter
/// `ColorScheme` order, mapped to their `MaterialDynamicColors` getter.
const _md3ColorRoles = <String, String>{
  'primary': 'primary',
  'onPrimary': 'onPrimary',
  'primaryContainer': 'primaryContainer',
  'onPrimaryContainer': 'onPrimaryContainer',
  'primaryFixed': 'primaryFixed',
  'primaryFixedDim': 'primaryFixedDim',
  'onPrimaryFixed': 'onPrimaryFixed',
  'onPrimaryFixedVariant': 'onPrimaryFixedVariant',
  'secondary': 'secondary',
  'onSecondary': 'onSecondary',
  'secondaryContainer': 'secondaryContainer',
  'onSecondaryContainer': 'onSecondaryContainer',
  'secondaryFixed': 'secondaryFixed',
  'secondaryFixedDim': 'secondaryFixedDim',
  'onSecondaryFixed': 'onSecondaryFixed',
  'onSecondaryFixedVariant': 'onSecondaryFixedVariant',
  'tertiary': 'tertiary',
  'onTertiary': 'onTertiary',
  'tertiaryContainer': 'tertiaryContainer',
  'onTertiaryContainer': 'onTertiaryContainer',
  'tertiaryFixed': 'tertiaryFixed',
  'tertiaryFixedDim': 'tertiaryFixedDim',
  'onTertiaryFixed': 'onTertiaryFixed',
  'onTertiaryFixedVariant': 'onTertiaryFixedVariant',
  'error': 'error',
  'onError': 'onError',
  'errorContainer': 'errorContainer',
  'onErrorContainer': 'onErrorContainer',
  'surface': 'surface',
  'onSurface': 'onSurface',
  'surfaceDim': 'surfaceDim',
  'surfaceBright': 'surfaceBright',
  'surfaceContainerLowest': 'surfaceContainerLowest',
  'surfaceContainerLow': 'surfaceContainerLow',
  'surfaceContainer': 'surfaceContainer',
  'surfaceContainerHigh': 'surfaceContainerHigh',
  'surfaceContainerHighest': 'surfaceContainerHighest',
  'onSurfaceVariant': 'onSurfaceVariant',
  'outline': 'outline',
  'outlineVariant': 'outlineVariant',
  'shadow': 'shadow',
  'scrim': 'scrim',
  'inverseSurface': 'inverseSurface',
  'onInverseSurface': 'inverseOnSurface',
  'inversePrimary': 'inversePrimary',
  // MD3 (and ColorScheme.fromSeed): the surface tint is the primary color.
  'surfaceTint': 'primary',
};

/// MD3 type scale names that map 1:1 onto `TextTheme` fields.
const _md3TextThemeFields = <String>[
  'displayLarge', 'displayMedium', 'displaySmall',
  'headlineLarge', 'headlineMedium', 'headlineSmall',
  'titleLarge', 'titleMedium', 'titleSmall',
  'bodyLarge', 'bodyMedium', 'bodySmall',
  'labelLarge', 'labelMedium', 'labelSmall',
];

/// `DynamicSchemeVariant` names (Flutter) → material_color_utilities scheme.
DynamicScheme _md3Scheme(String variant, Hct source, bool isDark, double contrast) =>
    switch (variant) {
      'tonalSpot' => SchemeTonalSpot(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      'fidelity' => SchemeFidelity(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      'monochrome' => SchemeMonochrome(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      'neutral' => SchemeNeutral(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      'vibrant' => SchemeVibrant(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      'expressive' => SchemeExpressive(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      'content' => SchemeContent(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      'rainbow' => SchemeRainbow(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      'fruitSalad' => SchemeFruitSalad(sourceColorHct: source, isDark: isDark, contrastLevel: contrast),
      _ => throw Exception('Unknown md3.variant "$variant"'),
    };

int _md3RoleArgb(String getter, DynamicScheme scheme) => switch (getter) {
      'primary' => MaterialDynamicColors.primary,
      'onPrimary' => MaterialDynamicColors.onPrimary,
      'primaryContainer' => MaterialDynamicColors.primaryContainer,
      'onPrimaryContainer' => MaterialDynamicColors.onPrimaryContainer,
      'primaryFixed' => MaterialDynamicColors.primaryFixed,
      'primaryFixedDim' => MaterialDynamicColors.primaryFixedDim,
      'onPrimaryFixed' => MaterialDynamicColors.onPrimaryFixed,
      'onPrimaryFixedVariant' => MaterialDynamicColors.onPrimaryFixedVariant,
      'secondary' => MaterialDynamicColors.secondary,
      'onSecondary' => MaterialDynamicColors.onSecondary,
      'secondaryContainer' => MaterialDynamicColors.secondaryContainer,
      'onSecondaryContainer' => MaterialDynamicColors.onSecondaryContainer,
      'secondaryFixed' => MaterialDynamicColors.secondaryFixed,
      'secondaryFixedDim' => MaterialDynamicColors.secondaryFixedDim,
      'onSecondaryFixed' => MaterialDynamicColors.onSecondaryFixed,
      'onSecondaryFixedVariant' => MaterialDynamicColors.onSecondaryFixedVariant,
      'tertiary' => MaterialDynamicColors.tertiary,
      'onTertiary' => MaterialDynamicColors.onTertiary,
      'tertiaryContainer' => MaterialDynamicColors.tertiaryContainer,
      'onTertiaryContainer' => MaterialDynamicColors.onTertiaryContainer,
      'tertiaryFixed' => MaterialDynamicColors.tertiaryFixed,
      'tertiaryFixedDim' => MaterialDynamicColors.tertiaryFixedDim,
      'onTertiaryFixed' => MaterialDynamicColors.onTertiaryFixed,
      'onTertiaryFixedVariant' => MaterialDynamicColors.onTertiaryFixedVariant,
      'error' => MaterialDynamicColors.error,
      'onError' => MaterialDynamicColors.onError,
      'errorContainer' => MaterialDynamicColors.errorContainer,
      'onErrorContainer' => MaterialDynamicColors.onErrorContainer,
      'surface' => MaterialDynamicColors.surface,
      'onSurface' => MaterialDynamicColors.onSurface,
      'surfaceDim' => MaterialDynamicColors.surfaceDim,
      'surfaceBright' => MaterialDynamicColors.surfaceBright,
      'surfaceContainerLowest' => MaterialDynamicColors.surfaceContainerLowest,
      'surfaceContainerLow' => MaterialDynamicColors.surfaceContainerLow,
      'surfaceContainer' => MaterialDynamicColors.surfaceContainer,
      'surfaceContainerHigh' => MaterialDynamicColors.surfaceContainerHigh,
      'surfaceContainerHighest' => MaterialDynamicColors.surfaceContainerHighest,
      'onSurfaceVariant' => MaterialDynamicColors.onSurfaceVariant,
      'outline' => MaterialDynamicColors.outline,
      'outlineVariant' => MaterialDynamicColors.outlineVariant,
      'shadow' => MaterialDynamicColors.shadow,
      'scrim' => MaterialDynamicColors.scrim,
      'inverseSurface' => MaterialDynamicColors.inverseSurface,
      'inverseOnSurface' => MaterialDynamicColors.inverseOnSurface,
      'inversePrimary' => MaterialDynamicColors.inversePrimary,
      'surfaceTint' => MaterialDynamicColors.surfaceTint,
      _ => throw Exception('Unknown MD3 color role getter "$getter"'),
    }.getArgb(scheme);

/// Seed configuration read from the `md3` group of the token file.
class _Md3Config {
  final String seedHex;
  final String variant;
  final double contrastLevel;

  const _Md3Config(this.seedHex, this.variant, this.contrastLevel);

  int get seedArgb {
    var hex = seedHex.substring(1);
    if (hex.length == 6) hex = 'FF$hex';
    return int.parse(hex, radix: 16);
  }
}

/// A `semantic.<category>.<path...>` token after alias resolution.
class _SemanticToken {
  final String key;
  final _Category category;
  final String name;
  final dynamic value;

  const _SemanticToken(this.key, this.category, this.name, this.value);

  String get className => '${_capitalize(category.key)}$name';
  String get fieldName => '${category.key}$name';
}

const _fontWeightNames = <String, int>{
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

class W3cDesignTokenBuilder implements Builder {
  @override
  Map<String, List<String>> get buildExtensions => {
        '.tokens.json': ['.tokens.g.dart']
      };

  @override
  Future<void> build(BuildStep buildStep) async {
    final inputId = buildStep.inputId;
    final content = await buildStep.readAsString(inputId);
    final json = jsonDecode(content) as Map<String, dynamic>;

    final flatTokens = _flattenTokens(json);
    final md3 = _readMd3Config(json);
    final resolvedTokens = _withMd3ColorRoles(_resolveAliases(flatTokens), md3);
    final semanticTokens = _collectSemanticTokens(resolvedTokens);
    final darkOverrides = _collectDarkOverrides(resolvedTokens, semanticTokens);

    final buffer = StringBuffer();
    buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
    buffer.writeln();
    buffer.writeln("import 'dart:ui' as ui;");
    buffer.writeln("import 'package:flutter/material.dart';");
    buffer.writeln(
      "import 'package:material_color_utilities/material_color_utilities.dart' as mcu;",
    );
    buffer.writeln();

    _generateSealedClasses(buffer, semanticTokens);
    _generateThemeExtension(buffer, semanticTokens, darkOverrides, md3);

    final outputId = inputId.changeExtension('.g.dart');
    await buildStep.writeAsString(outputId, buffer.toString());
  }

  _Md3Config _readMd3Config(Map<String, dynamic> json) {
    final md3 = json['md3'];
    if (md3 is! Map<String, dynamic>) {
      throw Exception('Token file needs an "md3" group with a "seed" color.');
    }
    dynamic value(String key) {
      final v = md3[key];
      return v is Map<String, dynamic> ? v['\$value'] : v;
    }

    final seed = value('seed');
    if (seed is! String || !seed.startsWith('#')) {
      throw Exception('md3.seed must be a #RRGGBB color, got: $seed');
    }
    return _Md3Config(
      seed,
      (value('variant') ?? 'tonalSpot').toString(),
      (value('contrastLevel') as num? ?? 0).toDouble(),
    );
  }

  /// Prepends every MD3 color role as `semantic.color.<role>` (light) and
  /// `semantic.dark.color.<role>` (dark), computed from the seed with the
  /// MD3 dynamic color algorithm. Explicit tokens with the same key in the
  /// file win, so brands can pin individual roles.
  Map<String, Map<String, dynamic>> _withMd3ColorRoles(
    Map<String, Map<String, dynamic>> tokens,
    _Md3Config md3,
  ) {
    final source = Hct.fromInt(md3.seedArgb);
    final light = _md3Scheme(md3.variant, source, false, md3.contrastLevel);
    final dark = _md3Scheme(md3.variant, source, true, md3.contrastLevel);
    String hex(int argb) =>
        '#${argb.toRadixString(16).padLeft(8, '0').toUpperCase()}';

    final result = <String, Map<String, dynamic>>{};
    for (final MapEntry(key: role, value: getter) in _md3ColorRoles.entries) {
      final lightKey = 'semantic.color.$role';
      result[lightKey] = tokens[lightKey] ??
          {'\$value': hex(_md3RoleArgb(getter, light)), '\$type': 'color'};
    }
    for (final MapEntry(key: role, value: getter) in _md3ColorRoles.entries) {
      final darkKey = 'semantic.dark.color.$role';
      result[darkKey] = tokens[darkKey] ??
          {'\$value': hex(_md3RoleArgb(getter, dark)), '\$type': 'color'};
    }
    for (final entry in tokens.entries) {
      result.putIfAbsent(entry.key, () => entry.value);
    }
    return result;
  }

  Map<String, Map<String, dynamic>> _flattenTokens(Map<String, dynamic> json, [String prefix = '']) {
    final result = <String, Map<String, dynamic>>{};

    json.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        if (value.containsKey('\$value')) {
          result['$prefix$key'] = value;
        } else {
          result.addAll(_flattenTokens(value, '$prefix$key.'));
        }
      }
    });

    return result;
  }

  /// Resolves `{alias.path}` references, including references nested inside
  /// composite `$value` objects (e.g. typography) and lists.
  Map<String, Map<String, dynamic>> _resolveAliases(Map<String, Map<String, dynamic>> tokens) {
    final resolved = <String, Map<String, dynamic>>{};

    for (final entry in tokens.entries) {
      final valueMap = Map<String, dynamic>.from(entry.value);
      valueMap['\$value'] = _resolveValue(valueMap['\$value'], tokens, <String>{});
      resolved[entry.key] = valueMap;
    }

    return resolved;
  }

  dynamic _resolveValue(dynamic value, Map<String, Map<String, dynamic>> tokens, Set<String> visited) {
    if (value is String) {
      if (!(value.startsWith('{') && value.endsWith('}'))) return value;
      final aliasKey = value.substring(1, value.length - 1);
      if (visited.contains(aliasKey)) {
        throw Exception('Circular dependency detected for token: $aliasKey');
      }
      final targetToken = tokens[aliasKey];
      if (targetToken == null) {
        throw Exception('Alias target not found: $aliasKey');
      }
      visited.add(aliasKey);
      final result = _resolveValue(targetToken['\$value'], tokens, visited);
      visited.remove(aliasKey);
      return result;
    }
    if (value is Map<String, dynamic>) {
      return value.map<String, dynamic>(
        (k, v) => MapEntry<String, dynamic>(k, _resolveValue(v, tokens, visited)),
      );
    }
    if (value is List<dynamic>) {
      return value.map<dynamic>((v) => _resolveValue(v, tokens, visited)).toList();
    }
    return value;
  }

  List<_SemanticToken> _collectSemanticTokens(Map<String, Map<String, dynamic>> tokens) {
    final result = <_SemanticToken>[];
    for (final entry in tokens.entries) {
      final parts = entry.key.split('.');
      if (parts.length < 3 || parts[0] != 'semantic' || parts[1] == 'dark') continue;
      final category = _categoryFor(parts[1]);
      if (category == null) continue;
      final name = parts.skip(2).map(_capitalize).join('');
      result.add(_SemanticToken(entry.key, category, name, entry.value['\$value']));
    }
    return result;
  }

  /// Maps `semantic.dark.<category>.<path>` tokens onto the field name of
  /// their `semantic.<category>.<path>` counterpart. Dark tokens never produce
  /// their own classes or fields; they only feed `MfeDesignTokens.dark()`.
  Map<String, dynamic> _collectDarkOverrides(
    Map<String, Map<String, dynamic>> tokens,
    List<_SemanticToken> semanticTokens,
  ) {
    final byKey = {for (final t in semanticTokens) t.key: t};
    final overrides = <String, dynamic>{};
    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.dark.')) continue;
      final baseKey = 'semantic.${entry.key.substring('semantic.dark.'.length)}';
      final base = byKey[baseKey];
      if (base == null) {
        throw Exception('Dark override ${entry.key} has no baseline counterpart $baseKey');
      }
      overrides[base.fieldName] = entry.value['\$value'];
    }
    return overrides;
  }

  _Category? _categoryFor(String key) {
    for (final c in _categories) {
      if (c.key == key) return c;
    }
    return null;
  }

  void _generateSealedClasses(StringBuffer buffer, List<_SemanticToken> tokens) {
    for (final category in _categories) {
      buffer.writeln('sealed class ${category.sealedName} {');
      buffer.writeln('  final ${category.dartType} ${category.member};');
      buffer.writeln('  const ${category.sealedName}(this.${category.member});');
      buffer.writeln();
      buffer.writeln('  /// Value equality: same token (runtime type) with the same value.');
      buffer.writeln('  @override');
      buffer.writeln('  bool operator ==(Object other) =>');
      buffer.writeln('      other.runtimeType == runtimeType &&');
      buffer.writeln('      other is ${category.sealedName} &&');
      buffer.writeln('      other.${category.member} == ${category.member};');
      buffer.writeln();
      buffer.writeln('  @override');
      buffer.writeln('  int get hashCode => Object.hash(runtimeType, ${category.member});');
      buffer.writeln('}');
      buffer.writeln();
    }

    for (final token in tokens) {
      buffer.writeln('final class ${token.className} extends ${token.category.sealedName} {');
      buffer.writeln('  const ${token.className}(super.${token.category.member});');
      buffer.writeln('}');
      buffer.writeln();
    }
  }

  void _generateThemeExtension(
    StringBuffer buffer,
    List<_SemanticToken> tokens,
    Map<String, dynamic> darkOverrides,
    _Md3Config md3,
  ) {
    buffer.writeln('/// Material Design 3 tokens: color roles generated from [seedColor]');
    buffer.writeln('/// ([defaultVariant]) plus the MD3 type, shape, elevation and motion scales.');
    buffer.writeln('class MfeDesignTokens extends ThemeExtension<MfeDesignTokens> {');
    buffer.writeln('  /// The `md3.seed` every generated color role derives from.');
    buffer.writeln('  static const Color seedColor = ${_parseColor(md3.seedHex)};');
    buffer.writeln('  static const DynamicSchemeVariant defaultVariant = DynamicSchemeVariant.${md3.variant};');
    buffer.writeln('  static const double defaultContrastLevel = ${md3.contrastLevel};');
    buffer.writeln();

    for (final token in tokens) {
      buffer.writeln('  final ${token.className} ${token.fieldName};');
    }
    buffer.writeln();

    buffer.writeln('  const MfeDesignTokens({');
    for (final token in tokens) {
      buffer.writeln('    required this.${token.fieldName},');
    }
    buffer.writeln('  });');
    buffer.writeln();

    buffer.writeln('  factory MfeDesignTokens.baseline() {');
    buffer.writeln('    return const MfeDesignTokens(');
    for (final token in tokens) {
      buffer.writeln('      ${token.fieldName}: ${token.className}(${_literal(token.category, token.value)}),');
    }
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln();

    buffer.writeln('  /// The MD3 dark scheme for [seedColor] (plus any `semantic.dark.*` overrides).');
    buffer.writeln('  factory MfeDesignTokens.dark() {');
    buffer.writeln('    return const MfeDesignTokens(');
    for (final token in tokens) {
      final value = darkOverrides.containsKey(token.fieldName) ? darkOverrides[token.fieldName] : token.value;
      buffer.writeln('      ${token.fieldName}: ${token.className}(${_literal(token.category, value)}),');
    }
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln();

    _generateMd3Api(buffer, tokens);
    _generateFromRemoteJson(buffer, tokens);

    for (final category in _categories) {
      buffer.writeln('  ${category.dartType} resolve${_capitalize(category.key)}(${category.sealedName} token) {');
      buffer.writeln('    return switch (token) {');
      for (final token in tokens) {
        if (token.category != category) continue;
        buffer.writeln('      ${token.className}() => ${token.fieldName}.${category.member},');
      }
      buffer.writeln('    };');
      buffer.writeln('  }');
      buffer.writeln();
    }

    buffer.writeln('  @override');
    buffer.writeln('  MfeDesignTokens copyWith({');
    for (final token in tokens) {
      buffer.writeln('    ${token.className}? ${token.fieldName},');
    }
    buffer.writeln('  }) {');
    buffer.writeln('    return MfeDesignTokens(');
    for (final token in tokens) {
      buffer.writeln('      ${token.fieldName}: ${token.fieldName} ?? this.${token.fieldName},');
    }
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln();

    buffer.writeln('  @override');
    buffer.writeln('  MfeDesignTokens lerp(ThemeExtension<MfeDesignTokens>? other, double t) {');
    buffer.writeln('    if (other is! MfeDesignTokens) {');
    buffer.writeln('      return this;');
    buffer.writeln('    }');
    buffer.writeln('    return MfeDesignTokens(');
    for (final token in tokens) {
      buffer.writeln('      ${token.fieldName}: ${token.className}(${_lerpExpression(token)}),');
    }
    buffer.writeln('    );');
    buffer.writeln('  }');

    buffer.writeln('}');
    buffer.writeln();
    buffer.writeln('extension MfeDesignTokensBuildContext on BuildContext {');
    buffer.writeln('  MfeDesignTokens get tokens =>');
    buffer.writeln('      Theme.of(this).extension<MfeDesignTokens>() ?? MfeDesignTokens.baseline();');
    buffer.writeln('}');
  }

  void _generateMd3Api(StringBuffer buffer, List<_SemanticToken> tokens) {
    final colors = tokens.where((t) => t.category.key == 'color').toList();
    final roleOf = {for (final t in colors) t.fieldName: t.name[0].toLowerCase() + t.name.substring(1)};

    buffer.writeln('  /// Every MD3 color role for [seed] with the MD3 dynamic color algorithm');
    buffer.writeln('  /// (identical to `ColorScheme.fromSeed`); non-color tokens come from [base]');
    buffer.writeln('  /// (default [MfeDesignTokens.baseline]).');
    buffer.writeln('  factory MfeDesignTokens.fromSeed(');
    buffer.writeln('    Color seed, {');
    buffer.writeln('    Brightness brightness = Brightness.light,');
    buffer.writeln('    DynamicSchemeVariant variant = defaultVariant,');
    buffer.writeln('    double contrastLevel = defaultContrastLevel,');
    buffer.writeln('    MfeDesignTokens? base,');
    buffer.writeln('  }) {');
    buffer.writeln('    final scheme = _dynamicScheme(seed, brightness == Brightness.dark, variant, contrastLevel);');
    buffer.writeln('    Color role(mcu.DynamicColor color) => Color(color.getArgb(scheme));');
    buffer.writeln('    return (base ?? MfeDesignTokens.baseline()).copyWith(');
    for (final t in colors) {
      final getter = _md3ColorRoles[roleOf[t.fieldName]];
      if (getter == null) continue;
      buffer.writeln('      ${t.fieldName}: ${t.className}(role(mcu.MaterialDynamicColors.$getter)),');
    }
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln();
    buffer.writeln('  static mcu.DynamicScheme _dynamicScheme(Color seed, bool isDark, DynamicSchemeVariant variant, double contrastLevel) {');
    buffer.writeln('    final source = mcu.Hct.fromInt(seed.toARGB32());');
    buffer.writeln('    return switch (variant) {');
    for (final (name, cls) in [
      ('tonalSpot', 'SchemeTonalSpot'), ('fidelity', 'SchemeFidelity'), ('monochrome', 'SchemeMonochrome'),
      ('neutral', 'SchemeNeutral'), ('vibrant', 'SchemeVibrant'), ('expressive', 'SchemeExpressive'),
      ('content', 'SchemeContent'), ('rainbow', 'SchemeRainbow'), ('fruitSalad', 'SchemeFruitSalad'),
    ]) {
      buffer.writeln('      DynamicSchemeVariant.$name => mcu.$cls(sourceColorHct: source, isDark: isDark, contrastLevel: contrastLevel),');
    }
    buffer.writeln('    };');
    buffer.writeln('  }');
    buffer.writeln();

    final schemeFields = [for (final t in colors) if (_md3ColorRoles.containsKey(roleOf[t.fieldName])) t];
    if (schemeFields.isNotEmpty) {
      buffer.writeln('  /// Brightness implied by the surface role.');
      buffer.writeln('  Brightness get brightness => ThemeData.estimateBrightnessForColor(colorSurface.color);');
      buffer.writeln();
      buffer.writeln('  /// The Material [ColorScheme] for these tokens, so Material widgets and');
      buffer.writeln('  /// token-styled widgets share one source of truth.');
      buffer.writeln('  ColorScheme toColorScheme() => ColorScheme(');
      buffer.writeln('    brightness: brightness,');
      for (final t in schemeFields) {
        buffer.writeln('    ${roleOf[t.fieldName]}: ${t.fieldName}.color,');
      }
      buffer.writeln('  );');
      buffer.writeln();
    }

    final typeByName = {
      for (final t in tokens)
        if (t.category.key == 'typography') t.name[0].toLowerCase() + t.name.substring(1): t,
    };
    final textFields = [for (final f in _md3TextThemeFields) if (typeByName[f] != null) f];
    if (textFields.isNotEmpty) {
      buffer.writeln('  /// The MD3 type scale as a [TextTheme] (colors come from the theme).');
      buffer.writeln('  TextTheme toTextTheme() => TextTheme(');
      for (final f in textFields) {
        buffer.writeln('    $f: ${typeByName[f]!.fieldName}.style,');
      }
      buffer.writeln('  );');
      buffer.writeln();
    }

    buffer.writeln('  /// A Material 3 [ThemeData] built entirely from these tokens (color');
    buffer.writeln('  /// scheme, type scale and this extension).');
    buffer.writeln('  ThemeData toThemeData({String? fontFamily}) => ThemeData(');
    buffer.writeln('    useMaterial3: true,');
    buffer.writeln('    fontFamily: fontFamily,');
    if (schemeFields.isNotEmpty) {
      buffer.writeln('    colorScheme: toColorScheme(),');
      buffer.writeln('    scaffoldBackgroundColor: colorSurface.color,');
    }
    if (textFields.isNotEmpty) buffer.writeln('    textTheme: toTextTheme(),');
    buffer.writeln('    extensions: [this],');
    buffer.writeln('  );');
    buffer.writeln();
  }

  void _generateFromRemoteJson(StringBuffer buffer, List<_SemanticToken> tokens) {
    buffer.writeln('  /// Remote theme: optional `seed` (+ `brightness`, `variant`, `contrastLevel`,');
    buffer.writeln('  /// also accepted under `md3.`) generates every MD3 color role; individual');
    buffer.writeln('  /// tokens (`semantic.<category>.<name>` or camelCase field names) override it.');
    buffer.writeln('  factory MfeDesignTokens.fromRemoteJson(Map<String, dynamic> json) {');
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
    buffer.writeln("        final s = v.endsWith('px') ? v.substring(0, v.length - 2) : v;");
    buffer.writeln('        final d = double.tryParse(s);');
    buffer.writeln('        if (d != null) return d;');
    buffer.writeln('      }');
    buffer.writeln('      return fallback;');
    buffer.writeln('    }');
    buffer.writeln();
    buffer.writeln('    Duration parseDuration(dynamic v, Duration fallback) {');
    buffer.writeln('      if (v == null) return fallback;');
    buffer.writeln('      if (v is num) return Duration(microseconds: (v * 1000).round());');
    buffer.writeln('      if (v is String) {');
    buffer.writeln('        final s = v.trim().toLowerCase();');
    buffer.writeln("        if (s.endsWith('ms')) {");
    buffer.writeln('          final d = double.tryParse(s.substring(0, s.length - 2));');
    buffer.writeln('          if (d != null) return Duration(microseconds: (d * 1000).round());');
    buffer.writeln("        } else if (s.endsWith('s')) {");
    buffer.writeln('          final d = double.tryParse(s.substring(0, s.length - 1));');
    buffer.writeln('          if (d != null) return Duration(microseconds: (d * 1000000).round());');
    buffer.writeln('        } else {');
    buffer.writeln('          final d = double.tryParse(s);');
    buffer.writeln('          if (d != null) return Duration(microseconds: (d * 1000).round());');
    buffer.writeln('        }');
    buffer.writeln('      }');
    buffer.writeln('      return fallback;');
    buffer.writeln('    }');
    buffer.writeln();
    buffer.writeln('    FontWeight? parseFontWeight(dynamic w) {');
    buffer.writeln('      if (w is num) {');
    buffer.writeln('        final index = (w / 100).round() - 1;');
    buffer.writeln('        if (index >= 0 && index < FontWeight.values.length) return FontWeight.values[index];');
    buffer.writeln('        return null;');
    buffer.writeln('      }');
    buffer.writeln('      if (w is String) {');
    buffer.writeln('        final s = w.trim().toLowerCase();');
    buffer.writeln('        const names = <String, int>{');
    for (final entry in _fontWeightNames.entries) {
      buffer.writeln("          '${entry.key}': ${entry.value},");
    }
    buffer.writeln('        };');
    buffer.writeln('        final named = names[s];');
    buffer.writeln('        if (named != null) return parseFontWeight(named);');
    buffer.writeln("        final n = num.tryParse(s.startsWith('w') ? s.substring(1) : s);");
    buffer.writeln('        if (n != null) return parseFontWeight(n);');
    buffer.writeln('      }');
    buffer.writeln('      return null;');
    buffer.writeln('    }');
    buffer.writeln();
    buffer.writeln('    TextStyle parseTextStyle(dynamic v, TextStyle fallback) {');
    buffer.writeln('      if (v is! Map<Object?, Object?>) return fallback;');
    buffer.writeln('      final map = <String, dynamic>{for (final e in v.entries) e.key.toString(): e.value};');
    buffer.writeln("      final heightRaw = map.containsKey('lineHeight') ? map['lineHeight'] : map['height'];");
    buffer.writeln("      final family = map['fontFamily'];");
    buffer.writeln('      return fallback.copyWith(');
    buffer.writeln("        fontSize: map.containsKey('fontSize') ? parseDouble(map['fontSize'], fallback.fontSize ?? 14) : null,");
    buffer.writeln("        fontWeight: parseFontWeight(map['fontWeight']),");
    buffer.writeln('        height: heightRaw == null ? null : parseDouble(heightRaw, fallback.height ?? 1),');
    buffer.writeln("        letterSpacing: map.containsKey('letterSpacing') ? parseDouble(map['letterSpacing'], fallback.letterSpacing ?? 0) : null,");
    buffer.writeln('        fontFamily: family is String ? family : null,');
    buffer.writeln('      );');
    buffer.writeln('    }');
    buffer.writeln();
    buffer.writeln('    dynamic findVal(String path) {');
    buffer.writeln('      if (json.containsKey(path)) return json[path];');
    buffer.writeln("      final parts = path.split('.');");
    buffer.writeln('      dynamic cur = json;');
    buffer.writeln('      for (final p in parts) {');
    buffer.writeln('        if (cur is Map<String, dynamic> && cur.containsKey(p)) {');
    buffer.writeln('          cur = cur[p];');
    buffer.writeln('        } else {');
    buffer.writeln('          return null;');
    buffer.writeln('        }');
    buffer.writeln('      }');
    buffer.writeln("      if (cur is Map<String, dynamic> && cur.containsKey(r'\$value')) {");
    buffer.writeln("        return cur[r'\$value'];");
    buffer.writeln('      }');
    buffer.writeln('      return cur;');
    buffer.writeln('    }');
    buffer.writeln();
    buffer.writeln('    Curve parseCurve(dynamic v, Curve fallback) {');
    buffer.writeln('      if (v is List && v.length == 4 && v.every((e) => e is num)) {');
    buffer.writeln('        final p = [for (final e in v) (e as num).toDouble()];');
    buffer.writeln('        return Cubic(p[0], p[1], p[2], p[3]);');
    buffer.writeln('      }');
    buffer.writeln('      return fallback;');
    buffer.writeln('    }');
    buffer.writeln();
    buffer.writeln("    final isDark = (findVal('brightness') ?? findVal('md3.brightness')) == 'dark';");
    buffer.writeln("    final seed = findVal('seed') ?? findVal('md3.seed');");
    buffer.writeln("    final variantName = findVal('variant') ?? findVal('md3.variant');");
    buffer.writeln('    final base = seed == null');
    buffer.writeln('        ? (isDark ? MfeDesignTokens.dark() : MfeDesignTokens.baseline())');
    buffer.writeln('        : MfeDesignTokens.fromSeed(');
    buffer.writeln('            parseColor(seed, seedColor),');
    buffer.writeln('            brightness: isDark ? Brightness.dark : Brightness.light,');
    buffer.writeln('            variant: DynamicSchemeVariant.values');
    buffer.writeln('                    .where((v) => v.name == variantName)');
    buffer.writeln('                    .firstOrNull ??');
    buffer.writeln('                defaultVariant,');
    buffer.writeln("            contrastLevel: parseDouble(findVal('contrastLevel') ?? findVal('md3.contrastLevel'), defaultContrastLevel),");
    buffer.writeln('          );');
    buffer.writeln();
    String remoteLookup(_SemanticToken token) =>
        "findVal('${token.key}') ?? findVal('${token.fieldName}')";

    // `on<Name>` surface colors (text drawn on `<name>`) that a remote theme
    // omits are derived from the remote `<name>`, so overriding e.g. `primary`
    // alone can never leave baseline text on an unrelated background.
    final byField = {for (final t in tokens) t.fieldName: t};
    final darkText = byField['colorOnSurface'];
    final lightText = byField['colorSurface'];
    final onPairs = <_SemanticToken, _SemanticToken>{
      if (darkText != null && lightText != null)
        for (final t in tokens)
          if (t.category.key == 'color' && t.name.startsWith('On'))
            if (byField['color${t.name.substring(2)}'] case final pair?) t: pair,
    };
    if (onPairs.isNotEmpty) {
      buffer.writeln('    /// Whichever palette text color contrasts more with [background].');
      buffer.writeln('    Color contrastingOn(Color background) {');
      buffer.writeln('      final light = MfeDesignTokens.baseline();');
      buffer.writeln('      final dark = light.${darkText!.fieldName}.color;');
      buffer.writeln('      final bright = light.${lightText!.fieldName}.color;');
      buffer.writeln('      double ratio(Color a, Color b) {');
      buffer.writeln('        final la = a.computeLuminance(), lb = b.computeLuminance();');
      buffer.writeln('        return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);');
      buffer.writeln('      }');
      buffer.writeln('      return ratio(dark, background) >= ratio(bright, background) ? dark : bright;');
      buffer.writeln('    }');
      buffer.writeln();
      for (final pair in onPairs.values.toSet()) {
        buffer.writeln('    final ${pair.fieldName}Remote = ${remoteLookup(pair)};');
      }
      buffer.writeln();
    }

    buffer.writeln('    return MfeDesignTokens(');
    for (final token in tokens) {
      final parser = _remoteParser(token.category);
      final member = token.category.member;
      final pair = onPairs[token];
      // Derive an on-color only when its pair role was overridden without it.
      final fallback = pair != null
          ? '${pair.fieldName}Remote == null ? base.${token.fieldName}.$member : contrastingOn(parseColor(${pair.fieldName}Remote, base.${pair.fieldName}.color))'
          : 'base.${token.fieldName}.$member';
      buffer.writeln(
        "      ${token.fieldName}: ${token.className}($parser(${remoteLookup(token)}, $fallback)),",
      );
    }
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln();
  }

  String _remoteParser(_Category category) {
    switch (category.key) {
      case 'color':
        return 'parseColor';
      case 'typography':
        return 'parseTextStyle';
      case 'motion':
        return 'parseDuration';
      case 'easing':
        return 'parseCurve';
      default:
        return 'parseDouble';
    }
  }

  String _lerpExpression(_SemanticToken token) {
    final f = token.fieldName;
    final m = token.category.member;
    switch (token.category.key) {
      case 'color':
        return 'Color.lerp(this.$f.$m, other.$f.$m, t)!';
      case 'easing':
        return 't < 0.5 ? this.$f.$m : other.$f.$m';
      case 'typography':
        return 'TextStyle.lerp(this.$f.$m, other.$f.$m, t)!';
      case 'motion':
        return 'Duration(microseconds: ui.lerpDouble(this.$f.$m.inMicroseconds, other.$f.$m.inMicroseconds, t)!.round())';
      default:
        return 'ui.lerpDouble(this.$f.$m, other.$f.$m, t)!';
    }
  }

  /// Lowers a resolved token value to a Dart constant expression.
  String _literal(_Category category, dynamic value) {
    switch (category.key) {
      case 'color':
        return _parseColor(value.toString());
      case 'easing':
        return _cubicLiteral(value);
      case 'spacing':
      case 'shape':
      case 'elevation':
        return _parseDimension(value.toString());
      case 'typography':
        return _typographyLiteral(value);
      case 'motion':
        return _durationLiteral(value);
      default:
        throw Exception('Unsupported token category: ${category.key}');
    }
  }

  String _typographyLiteral(dynamic value) {
    if (value is! Map<String, dynamic>) {
      throw Exception('Typography token value must be a composite object, got: $value');
    }
    final args = <String>[];
    if (value.containsKey('fontFamily')) {
      args.add("fontFamily: '${value['fontFamily']}'");
    }
    if (value.containsKey('fontSize')) {
      args.add('fontSize: ${_parseDimension(value['fontSize'].toString())}');
    }
    if (value.containsKey('fontWeight')) {
      args.add('fontWeight: ${_fontWeightLiteral(value['fontWeight'])}');
    }
    if (value.containsKey('letterSpacing')) {
      args.add('letterSpacing: ${_parseDimension(value['letterSpacing'].toString())}');
    }
    final lineHeight = value.containsKey('lineHeight') ? value['lineHeight'] : value['height'];
    if (lineHeight != null) {
      args.add('height: ${_parseDimension(lineHeight.toString())}');
    }
    return 'TextStyle(${args.join(', ')})';
  }

  String _cubicLiteral(dynamic value) {
    if (value is! List || value.length != 4 || !value.every((e) => e is num)) {
      throw Exception('cubicBezier token value must be [x1, y1, x2, y2], got: $value');
    }
    return 'Cubic(${value.map((e) => (e as num).toDouble()).join(', ')})';
  }

  String _fontWeightLiteral(dynamic value) {
    int? weight;
    if (value is num) {
      weight = value.round();
    } else if (value is String) {
      final s = value.trim().toLowerCase();
      weight = _fontWeightNames[s] ?? int.tryParse(s.startsWith('w') ? s.substring(1) : s);
    }
    if (weight == null || weight < 100 || weight > 900 || weight % 100 != 0) {
      throw Exception('Unsupported fontWeight value: $value');
    }
    return 'FontWeight.w$weight';
  }

  String _durationLiteral(dynamic value) {
    double? ms;
    if (value is num) {
      ms = value.toDouble();
    } else if (value is String) {
      final s = value.trim().toLowerCase();
      if (s.endsWith('ms')) {
        ms = double.tryParse(s.substring(0, s.length - 2));
      } else if (s.endsWith('s')) {
        final seconds = double.tryParse(s.substring(0, s.length - 1));
        if (seconds != null) ms = seconds * 1000;
      } else {
        ms = double.tryParse(s);
      }
    }
    if (ms == null) {
      throw Exception('Unsupported duration value: $value');
    }
    final micros = (ms * 1000).round();
    if (micros % 1000 == 0) {
      return 'Duration(milliseconds: ${micros ~/ 1000})';
    }
    return 'Duration(microseconds: $micros)';
  }

  String _parseColor(String val) {
    if (val.startsWith('#')) {
      String hex = val.substring(1);
      if (hex.length == 6) {
        hex = 'FF$hex';
      }
      return 'Color(0x$hex)';
    }
    return 'Color(0x00000000)';
  }

  String _parseDimension(String val) {
    if (val.endsWith('px')) {
      return val.substring(0, val.length - 2);
    }
    return val;
  }
}

String _capitalize(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}
