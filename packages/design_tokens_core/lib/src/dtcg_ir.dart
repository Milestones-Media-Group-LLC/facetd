import 'dart:convert';
import 'dart:math' as math;

/// Raised when a W3C DTCG `.tokens.json` document has invalid structure,
/// unresolved/cyclic aliases, or unsupported values.
class DtcgParseException implements Exception {
  final String jsonPath;
  final String message;

  const DtcgParseException(this.jsonPath, this.message);

  @override
  String toString() => 'DtcgParseException($jsonPath): $message';
}

/// Supported semantic token categories lowered to sealed Dart hierarchies.
enum DtcgCategory {
  surface('surface', 'color', 'Color', 'String'),
  spacing('spacing', 'value', 'double', 'double'),
  radius('radius', 'value', 'double', 'double'),
  typography('typography', 'style', 'TextStyle', 'CssTypography'),
  elevation('elevation', 'value', 'double', 'double'),
  motion('motion', 'duration', 'Duration', 'Duration');

  final String key;
  final String member;
  final String dartType;
  final String cssDartType;

  const DtcgCategory(this.key, this.member, this.dartType, this.cssDartType);

  String get sealedName => '${capitalizeTokenSegment(key)}Token';
  String get cssSealedName => 'Css${capitalizeTokenSegment(key)}Token';

  static DtcgCategory? tryParse(String key) {
    for (final category in values) {
      if (category.key == key) return category;
    }
    return null;
  }
}

/// Renderer-agnostic surface color roles backed by `semantic.surface.*`.
enum MfeSurfaceRole {
  background('--mfe-surface-background'),
  surface('--mfe-surface-surface'),
  primary('--mfe-surface-primary'),
  onPrimary('--mfe-surface-on-primary'),
  textPrimary('--mfe-surface-text-primary'),
  textSecondary('--mfe-surface-text-secondary'),
  error('--mfe-surface-error'),
  onError('--mfe-surface-on-error'),
  border('--mfe-surface-border');

  final String cssVarName;
  const MfeSurfaceRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic spacing scale roles backed by `semantic.spacing.*`.
enum MfeSpacingRole {
  none('--mfe-spacing-none'),
  sm('--mfe-spacing-sm'),
  md('--mfe-spacing-md'),
  lg('--mfe-spacing-lg'),
  xl('--mfe-spacing-xl');

  final String cssVarName;
  const MfeSpacingRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic corner radius roles backed by `semantic.radius.*`.
enum MfeRadiusRole {
  small('--mfe-radius-small'),
  medium('--mfe-radius-medium'),
  large('--mfe-radius-large');

  final String cssVarName;
  const MfeRadiusRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic typography roles backed by `semantic.typography.*`.
enum MfeTypographyRole {
  headingLg('--mfe-typography-heading-lg', 'mfe-type-heading-lg'),
  headingMd('--mfe-typography-heading-md', 'mfe-type-heading-md'),
  bodyMd('--mfe-typography-body-md', 'mfe-type-body-md'),
  caption('--mfe-typography-caption', 'mfe-type-caption');

  final String cssVarName;
  final String cssClass;
  const MfeTypographyRole(this.cssVarName, this.cssClass);

  String get fontSizeCssVar => 'var($cssVarName-font-size)';
  String get fontWeightCssVar => 'var($cssVarName-font-weight)';
  String get lineHeightCssVar => 'var($cssVarName-line-height)';
}

/// Renderer-agnostic elevation roles backed by `semantic.elevation.*`.
enum MfeElevationRole {
  none('--mfe-elevation-none', 'mfe-elevation-none'),
  low('--mfe-elevation-low', 'mfe-elevation-low'),
  medium('--mfe-elevation-medium', 'mfe-elevation-medium'),
  high('--mfe-elevation-high', 'mfe-elevation-high');

  final String cssVarName;
  final String cssClass;
  const MfeElevationRole(this.cssVarName, this.cssClass);

  String get cssVar => 'var($cssVarName)';
}

/// Renderer-agnostic motion duration roles backed by `semantic.motion.*`.
enum MfeMotionRole {
  fast('--mfe-motion-fast'),
  normal('--mfe-motion-normal'),
  slow('--mfe-motion-slow');

  final String cssVarName;
  const MfeMotionRole(this.cssVarName);

  String get cssVar => 'var($cssVarName)';
}

/// Parsed ARGB color value from a DTCG color token.
final class DtcgColorValue {
  final int argb;

  const DtcgColorValue(this.argb);

  int get alpha => (argb >> 24) & 0xFF;
  int get red => (argb >> 16) & 0xFF;
  int get green => (argb >> 8) & 0xFF;
  int get blue => argb & 0xFF;

  String get hexCss {
    if (alpha == 0xFF) {
      final r = red.toRadixString(16).padLeft(2, '0');
      final g = green.toRadixString(16).padLeft(2, '0');
      final b = blue.toRadixString(16).padLeft(2, '0');
      return '#$r$g$b';
    }
    return 'rgba($red, $green, $blue, ${(alpha / 255.0).toStringAsFixed(3)})';
  }

  String get flutterColorLiteral =>
      'Color(0x${argb.toRadixString(16).padLeft(8, '0').toUpperCase()})';

  double get luminance {
    final r = _linearize(red / 255.0);
    final g = _linearize(green / 255.0);
    final b = _linearize(blue / 255.0);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  double contrastRatio(DtcgColorValue other) {
    final la = luminance;
    final lb = other.luminance;
    final bright = la > lb ? la : lb;
    final dark = la > lb ? lb : la;
    return (bright + 0.05) / (dark + 0.05);
  }

  static double _linearize(double c) {
    if (c < 0.03928) return c / 12.92;
    return math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  static DtcgColorValue parse(Object? raw, String jsonPath) {
    if (raw is int) return DtcgColorValue(raw);
    if (raw is String && raw.startsWith('#')) {
      var hex = raw.substring(1);
      if (hex.length == 6) {
        hex = 'FF$hex';
      }
      if (hex.length == 8) {
        final parsed = int.tryParse(hex, radix: 16);
        if (parsed != null) return DtcgColorValue(parsed);
      }
    }
    throw DtcgParseException(jsonPath, 'Unsupported color value: $raw');
  }
}

/// Renderer-agnostic `@font-face` web font rule declared via `$extensions.mfe.fontFaces`.
final class DtcgFontFace {
  final String family;
  final String src;
  final String? format;
  final String? weight;
  final String? style;
  final String display;

  const DtcgFontFace({
    required this.family,
    required this.src,
    this.format,
    this.weight,
    this.style,
    this.display = 'swap',
  });

  /// Emits a valid CSS `@font-face` declaration block.
  String toCssRule() {
    final buffer = StringBuffer()
      ..writeln('@font-face {')
      ..writeln("  font-family: '${escapeCssString(family)}';");
    if (style != null) {
      buffer.writeln('  font-style: $style;');
    }
    if (weight != null) {
      buffer.writeln('  font-weight: $weight;');
    }
    buffer.writeln('  font-display: $display;');
    final escapedSrc = escapeCssString(src);
    if (format != null) {
      buffer.writeln(
        "  src: url('$escapedSrc') format('${escapeCssString(format!)}');",
      );
    } else {
      buffer.writeln("  src: url('$escapedSrc');");
    }
    buffer.write('}');
    return buffer.toString();
  }

  static DtcgFontFace parse(Object? raw, String jsonPath) {
    if (raw is! Map<Object?, Object?>) {
      throw DtcgParseException(
        jsonPath,
        'Font face entry must be a JSON object, got: $raw',
      );
    }
    final map = <String, Object?>{
      for (final entry in raw.entries) entry.key.toString(): entry.value,
    };
    final family = _requireNonEmptyString(map['family'], '$jsonPath.family');
    final src = _requireNonEmptyString(map['src'], '$jsonPath.src');
    final format = _optionalNonEmptyString(map['format'], '$jsonPath.format');
    final weightRaw = map['weight'];
    final String? weight;
    if (weightRaw == null) {
      weight = null;
    } else if (weightRaw is num) {
      weight = weightRaw.toString();
    } else if (weightRaw is String && weightRaw.trim().isNotEmpty) {
      weight = weightRaw.trim();
    } else {
      throw DtcgParseException(
        '$jsonPath.weight',
        'weight must be a non-empty String or num, got: $weightRaw',
      );
    }
    final style = _optionalNonEmptyString(map['style'], '$jsonPath.style');
    final display =
        _optionalNonEmptyString(map['display'], '$jsonPath.display') ?? 'swap';

    return DtcgFontFace(
      family: family,
      src: src,
      format: format,
      weight: weight,
      style: style,
      display: display,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DtcgFontFace &&
      other.family == family &&
      other.src == src &&
      other.format == format &&
      other.weight == weight &&
      other.style == style &&
      other.display == display;

  @override
  int get hashCode =>
      Object.hash(family, src, format, weight, style, display);
}

/// Parsed composite typography token.
final class DtcgTypographyValue {
  final String? fontFamily;
  final List<String> fontFamilyFallback;
  final String? fontPackage;
  final double? fontSizePx;
  final int? fontWeight;
  final double? letterSpacingPx;
  final double? lineHeight;

  const DtcgTypographyValue({
    this.fontFamily,
    this.fontFamilyFallback = const <String>[],
    this.fontPackage,
    this.fontSizePx,
    this.fontWeight,
    this.letterSpacingPx,
    this.lineHeight,
  });

  static const Map<String, int> fontWeightNames = <String, int>{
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

  static DtcgTypographyValue parse(
    Object? raw,
    String jsonPath, {
    String? defaultFontPackage,
  }) {
    if (raw is! Map<Object?, Object?>) {
      throw DtcgParseException(
        jsonPath,
        'Typography token value must be a composite object, got: $raw',
      );
    }
    final map = <String, Object?>{
      for (final entry in raw.entries) entry.key.toString(): entry.value,
    };

    String? fontFamily;
    final fallbacks = <String>[];

    final familyRaw = map['fontFamily'];
    if (familyRaw != null) {
      if (familyRaw is String) {
        final trimmed = familyRaw.trim();
        if (trimmed.isEmpty) {
          throw DtcgParseException(
            '$jsonPath.fontFamily',
            'fontFamily must not be empty',
          );
        }
        fontFamily = trimmed;
      } else if (familyRaw is List<dynamic>) {
        if (familyRaw.isEmpty) {
          throw DtcgParseException(
            '$jsonPath.fontFamily',
            'fontFamily list must not be empty',
          );
        }
        for (var i = 0; i < familyRaw.length; i++) {
          final item = familyRaw[i];
          if (item is! String || item.trim().isEmpty) {
            throw DtcgParseException(
              '$jsonPath.fontFamily[$i]',
              'fontFamily list entries must be non-empty Strings, got: $item',
            );
          }
          final trimmed = item.trim();
          if (i == 0) {
            fontFamily = trimmed;
          } else {
            fallbacks.add(trimmed);
          }
        }
      } else {
        throw DtcgParseException(
          '$jsonPath.fontFamily',
          'fontFamily must be a String or List<String>, got: $familyRaw',
        );
      }
    }

    final fallbackRaw = map['fontFamilyFallback'];
    if (fallbackRaw != null) {
      if (fallbackRaw is! List<dynamic>) {
        throw DtcgParseException(
          '$jsonPath.fontFamilyFallback',
          'fontFamilyFallback must be a List<String>, got: $fallbackRaw',
        );
      }
      for (var i = 0; i < fallbackRaw.length; i++) {
        final item = fallbackRaw[i];
        if (item is! String || item.trim().isEmpty) {
          throw DtcgParseException(
            '$jsonPath.fontFamilyFallback[$i]',
            'fontFamilyFallback entries must be non-empty Strings, got: $item',
          );
        }
        fallbacks.add(item.trim());
      }
    }

    String? fontPackage;
    var hasExplicitFontPackage = false;
    final tokenExtensions = map[r'$extensions'];
    if (tokenExtensions is Map<Object?, Object?>) {
      final mfe = tokenExtensions['mfe'];
      if (mfe is Map<Object?, Object?> && mfe.containsKey('fontPackage')) {
        hasExplicitFontPackage = true;
        fontPackage = _parseNullableFontPackage(
          mfe['fontPackage'],
          '$jsonPath.\$extensions.mfe.fontPackage',
        );
      }
    }
    if (map.containsKey('fontPackage')) {
      hasExplicitFontPackage = true;
      fontPackage = _parseNullableFontPackage(
        map['fontPackage'],
        '$jsonPath.fontPackage',
      );
    }
    if (!hasExplicitFontPackage && fontFamily != null) {
      fontPackage = defaultFontPackage;
    }

    final fontSize = map.containsKey('fontSize')
        ? parseDimension(map['fontSize'], '$jsonPath.fontSize')
        : null;
    final fontWeight = map.containsKey('fontWeight')
        ? parseFontWeight(map['fontWeight'], '$jsonPath.fontWeight')
        : null;
    final letterSpacing = map.containsKey('letterSpacing')
        ? parseDimension(map['letterSpacing'], '$jsonPath.letterSpacing')
        : null;
    final lineHeightRaw = map.containsKey('lineHeight')
        ? map['lineHeight']
        : map['height'];
    final lineHeight = lineHeightRaw == null
        ? null
        : parseDimension(lineHeightRaw, '$jsonPath.lineHeight');

    return DtcgTypographyValue(
      fontFamily: fontFamily,
      fontFamilyFallback: List<String>.unmodifiable(fallbacks),
      fontPackage: fontPackage,
      fontSizePx: fontSize,
      fontWeight: fontWeight,
      letterSpacingPx: letterSpacing,
      lineHeight: lineHeight,
    );
  }
}

/// One resolved semantic token entry in the DTCG intermediate representation.
final class DtcgSemanticToken {
  final String key;
  final DtcgCategory category;
  final String name;
  final String cssVarName;
  final Object value;
  final Object? darkValue;

  const DtcgSemanticToken({
    required this.key,
    required this.category,
    required this.name,
    required this.cssVarName,
    required this.value,
    this.darkValue,
  });

  String get className => '${capitalizeTokenSegment(category.key)}$name';
  String get cssClassName => 'Css$className';
  String get fieldName => '${category.key}$name';
}

/// Exact set of standard semantic field names defined on `MfeDesignTokens` /
/// `MfeCssDesignTokens`.
const Set<String> standardMfeTokenFields = <String>{
  'surfaceBackground',
  'surfaceSurface',
  'surfacePrimary',
  'surfaceOnPrimary',
  'surfaceTextPrimary',
  'surfaceTextSecondary',
  'surfaceError',
  'surfaceOnError',
  'surfaceBorder',
  'spacingNone',
  'spacingSm',
  'spacingMd',
  'spacingLg',
  'spacingXl',
  'radiusSmall',
  'radiusMedium',
  'radiusLarge',
  'typographyHeadingLg',
  'typographyHeadingMd',
  'typographyBodyMd',
  'typographyCaption',
  'elevationNone',
  'elevationLow',
  'elevationMedium',
  'elevationHigh',
  'motionFast',
  'motionNormal',
  'motionSlow',
};

/// Renderer-independent W3C DTCG intermediate representation.
final class DtcgTokenDocument {
  final List<DtcgSemanticToken> tokens;
  final String? fontPackage;
  final List<DtcgFontFace> fontFaces;

  const DtcgTokenDocument(
    this.tokens, {
    this.fontPackage,
    this.fontFaces = const <DtcgFontFace>[],
  });

  factory DtcgTokenDocument.parse(String jsonSource) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonSource);
    } on FormatException catch (e) {
      throw DtcgParseException(r'$', 'Invalid JSON: ${e.message}');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const DtcgParseException(
        r'$',
        'Top-level tokens document must be a JSON object.',
      );
    }

    String? docFontPackage;
    final fontFaces = <DtcgFontFace>[];
    final rootExtensions = decoded[r'$extensions'];
    if (rootExtensions != null) {
      if (rootExtensions is! Map<String, dynamic>) {
        throw const DtcgParseException(
          r'$.$extensions',
          r'$extensions must be a JSON object.',
        );
      }
      final mfe = rootExtensions['mfe'];
      if (mfe != null) {
        if (mfe is! Map<String, dynamic>) {
          throw const DtcgParseException(
            r'$.$extensions.mfe',
            r'$extensions.mfe must be a JSON object.',
          );
        }
        if (mfe.containsKey('fontPackage')) {
          docFontPackage = _parseNullableFontPackage(
            mfe['fontPackage'],
            r'$.$extensions.mfe.fontPackage',
          );
        }
        final facesRaw = mfe['fontFaces'];
        if (facesRaw != null) {
          if (facesRaw is! List<dynamic>) {
            throw const DtcgParseException(
              r'$.$extensions.mfe.fontFaces',
              r'$extensions.mfe.fontFaces must be a JSON list.',
            );
          }
          for (var i = 0; i < facesRaw.length; i++) {
            fontFaces.add(
              DtcgFontFace.parse(
                facesRaw[i],
                '\$extensions.mfe.fontFaces[$i]',
              ),
            );
          }
        }
      }
    }

    final flat = <String, Map<String, dynamic>>{};
    _flatten(decoded, '', flat);

    final resolved = <String, Object?>{};
    for (final entry in flat.entries) {
      resolved[entry.key] = _resolveValue(
        entry.value[r'$value'],
        flat,
        <String>{},
        entry.key,
      );
    }

    final baseEntries = <_ParsedEntry>[];
    for (final entry in resolved.entries) {
      final parts = entry.key.split('.');
      if (parts.length < 3 || parts[0] != 'semantic' || parts[1] == 'dark') {
        continue;
      }
      final category = DtcgCategory.tryParse(parts[1]);
      if (category == null) continue;
      final name = parts.skip(2).map(capitalizeTokenSegment).join('');
      final cssVarName =
          '--mfe-${category.key}-${parts.skip(2).map(_toKebabCase).join('-')}';
      final typed = _parseTypedValue(
        category,
        entry.value,
        entry.key,
        defaultFontPackage: docFontPackage,
      );
      baseEntries.add(
        _ParsedEntry(
          key: entry.key,
          category: category,
          name: name,
          cssVarName: cssVarName,
          value: typed,
        ),
      );
    }

    final byKey = {for (final entry in baseEntries) entry.key: entry};
    final darkValues = <String, Object>{};
    for (final entry in resolved.entries) {
      if (!entry.key.startsWith('semantic.dark.')) continue;
      final baseKey = 'semantic.${entry.key.substring('semantic.dark.'.length)}';
      final base = byKey[baseKey];
      if (base == null) {
        throw DtcgParseException(
          entry.key,
          'Dark override ${entry.key} has no baseline counterpart $baseKey',
        );
      }
      darkValues[baseKey] = _parseTypedValue(
        base.category,
        entry.value,
        entry.key,
        defaultFontPackage: docFontPackage,
      );
    }

    return DtcgTokenDocument(
      [
        for (final entry in baseEntries)
          DtcgSemanticToken(
            key: entry.key,
            category: entry.category,
            name: entry.name,
            cssVarName: entry.cssVarName,
            value: entry.value,
            darkValue: darkValues[entry.key],
          ),
      ],
      fontPackage: docFontPackage,
      fontFaces: List<DtcgFontFace>.unmodifiable(fontFaces),
    );
  }

  static void _flatten(
    Map<String, dynamic> node,
    String prefix,
    Map<String, Map<String, dynamic>> out,
  ) {
    node.forEach((key, value) {
      if (key.startsWith(r'$')) return;
      if (value is Map<String, dynamic>) {
        if (value.containsKey(r'$value')) {
          out['$prefix$key'] = value;
        } else {
          _flatten(value, '$prefix$key.', out);
        }
      }
    });
  }

  static Object? _resolveValue(
    Object? value,
    Map<String, Map<String, dynamic>> tokens,
    Set<String> visited,
    String jsonPath,
  ) {
    if (value is String && value.startsWith('{') && value.endsWith('}')) {
      final aliasKey = value.substring(1, value.length - 1);
      if (visited.contains(aliasKey)) {
        throw DtcgParseException(
          jsonPath,
          'Circular dependency detected for token: $aliasKey',
        );
      }
      final target = tokens[aliasKey];
      if (target == null) {
        throw DtcgParseException(jsonPath, 'Alias target not found: $aliasKey');
      }
      visited.add(aliasKey);
      final result = _resolveValue(
        target[r'$value'],
        tokens,
        visited,
        aliasKey,
      );
      visited.remove(aliasKey);
      return result;
    }
    if (value is Map<String, dynamic>) {
      return value.map<String, dynamic>(
        (k, v) => MapEntry<String, dynamic>(
          k,
          _resolveValue(v, tokens, visited, '$jsonPath.$k'),
        ),
      );
    }
    if (value is List<dynamic>) {
      return [
        for (var i = 0; i < value.length; i++)
          _resolveValue(value[i], tokens, visited, '$jsonPath[$i]'),
      ];
    }
    return value;
  }

  static Object _parseTypedValue(
    DtcgCategory category,
    Object? raw,
    String jsonPath, {
    String? defaultFontPackage,
  }) {
    return switch (category) {
      DtcgCategory.surface => DtcgColorValue.parse(raw, jsonPath),
      DtcgCategory.spacing ||
      DtcgCategory.radius ||
      DtcgCategory.elevation => parseDimension(raw, jsonPath),
      DtcgCategory.typography => DtcgTypographyValue.parse(
        raw,
        jsonPath,
        defaultFontPackage: defaultFontPackage,
      ),
      DtcgCategory.motion => parseDurationMicros(raw, jsonPath),
    };
  }
}

final class _ParsedEntry {
  final String key;
  final DtcgCategory category;
  final String name;
  final String cssVarName;
  final Object value;

  const _ParsedEntry({
    required this.key,
    required this.category,
    required this.name,
    required this.cssVarName,
    required this.value,
  });
}

const Set<String> _cssGenericFontFamilies = <String>{
  'serif',
  'sans-serif',
  'monospace',
  'cursive',
  'fantasy',
  'system-ui',
  'ui-serif',
  'ui-sans-serif',
  'ui-monospace',
  'ui-rounded',
  'emoji',
  'math',
  'fangsong',
};

/// Formats a CSS `font-family` declaration value, properly quoting multi-word
/// or numeric-token family names (e.g. `'Source Serif 4'`) while leaving CSS
/// generic family keywords (e.g. `serif`, `sans-serif`) unquoted.
String formatCssFontFamily(
  String? fontFamily, [
  List<String> fallback = const <String>[],
]) {
  final formatted = <String>[];

  void addSegment(String raw) {
    final unquoted = _stripOuterQuotes(raw).trim();
    if (unquoted.isEmpty) return;
    final lower = unquoted.toLowerCase();
    if (_cssGenericFontFamilies.contains(lower)) {
      formatted.add(lower);
    } else {
      formatted.add("'${escapeCssString(unquoted)}'");
    }
  }

  if (fontFamily != null) {
    for (final part in _splitUnquotedCommas(fontFamily)) {
      addSegment(part);
    }
  }
  for (final fb in fallback) {
    addSegment(fb);
  }
  return formatted.join(', ');
}

/// Derives a lowerCamelCase Dart identifier prefix from a `.theme.tokens.json`
/// or `.tokens.json` path (e.g. `lib/ministry.theme.tokens.json` -> `ministry`).
String dartIdentifierFromTokenFile(String filePath) {
  final normalized = filePath.replaceAll('\\', '/');
  var name = normalized.split('/').last;
  if (name.endsWith('.theme.tokens.json')) {
    name = name.substring(0, name.length - '.theme.tokens.json'.length);
  } else if (name.endsWith('.tokens.json')) {
    name = name.substring(0, name.length - '.tokens.json'.length);
  } else if (name.endsWith('.json')) {
    name = name.substring(0, name.length - '.json'.length);
  }
  final segments = name
      .split(RegExp(r'[^a-zA-Z0-9]+'))
      .where((s) => s.isNotEmpty)
      .toList();
  if (segments.isEmpty) {
    throw ArgumentError.value(
      filePath,
      'filePath',
      'Cannot derive valid Dart identifier from empty stem',
    );
  }
  final buffer = StringBuffer();
  for (var i = 0; i < segments.length; i++) {
    final seg = segments[i];
    if (i == 0) {
      buffer.write(seg[0].toLowerCase() + seg.substring(1));
    } else {
      buffer.write(seg[0].toUpperCase() + seg.substring(1));
    }
  }
  final identifier = buffer.toString();
  if (!RegExp(r'^[a-zA-Z_$][a-zA-Z0-9_$]*$').hasMatch(identifier)) {
    throw ArgumentError.value(
      filePath,
      'filePath',
      'Derived identifier "$identifier" is not a valid Dart identifier',
    );
  }
  return identifier;
}

/// Escapes a string literal for safe embedding inside single-quoted CSS strings.
String escapeCssString(String value) => value
    .replaceAll('\\', '\\\\')
    .replaceAll("'", "\\'")
    .replaceAll('\r', '')
    .replaceAll('\n', ' ');

String _requireNonEmptyString(Object? raw, String jsonPath) {
  if (raw is! String || raw.trim().isEmpty) {
    throw DtcgParseException(
      jsonPath,
      'Expected non-empty String, got: $raw',
    );
  }
  return raw.trim();
}

String? _optionalNonEmptyString(Object? raw, String jsonPath) {
  if (raw == null) return null;
  return _requireNonEmptyString(raw, jsonPath);
}

String? _parseNullableFontPackage(Object? raw, String jsonPath) {
  if (raw == null) return null;
  if (raw is! String) {
    throw DtcgParseException(
      jsonPath,
      'fontPackage must be a String or null, got: $raw',
    );
  }
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

List<String> _splitUnquotedCommas(String input) {
  final parts = <String>[];
  final current = StringBuffer();
  String? quote;
  var escaped = false;
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    if (escaped) {
      current.write(ch);
      escaped = false;
      continue;
    }
    if (ch == '\\') {
      current.write(ch);
      escaped = true;
      continue;
    }
    if (quote != null) {
      current.write(ch);
      if (ch == quote) quote = null;
      continue;
    }
    if (ch == "'" || ch == '"') {
      quote = ch;
      current.write(ch);
      continue;
    }
    if (ch == ',') {
      parts.add(current.toString());
      current.clear();
      continue;
    }
    current.write(ch);
  }
  parts.add(current.toString());
  return parts;
}

String _stripOuterQuotes(String input) {
  final trimmed = input.trim();
  if (trimmed.length >= 2) {
    final first = trimmed[0];
    final last = trimmed[trimmed.length - 1];
    if ((first == "'" && last == "'") || (first == '"' && last == '"')) {
      return trimmed
          .substring(1, trimmed.length - 1)
          .replaceAll("\\'", "'")
          .replaceAll('\\"', '"')
          .replaceAll('\\\\', '\\');
    }
  }
  return trimmed;
}

double parseDimension(Object? raw, String jsonPath) {
  if (raw is num) return raw.toDouble();
  if (raw is String) {
    final trimmed = raw.trim();
    final cleaned = trimmed.endsWith('px')
        ? trimmed.substring(0, trimmed.length - 2)
        : trimmed;
    final parsed = double.tryParse(cleaned);
    if (parsed != null) return parsed;
  }
  throw DtcgParseException(jsonPath, 'Unsupported numeric dimension: $raw');
}

int parseFontWeight(Object? raw, String jsonPath) {
  int? weight;
  if (raw is num) {
    weight = raw.round();
  } else if (raw is String) {
    final s = raw.trim().toLowerCase();
    weight =
        DtcgTypographyValue.fontWeightNames[s] ??
        int.tryParse(s.startsWith('w') ? s.substring(1) : s);
  }
  if (weight == null || weight < 100 || weight > 900 || weight % 100 != 0) {
    throw DtcgParseException(jsonPath, 'Unsupported fontWeight value: $raw');
  }
  return weight;
}

int parseDurationMicros(Object? raw, String jsonPath) {
  double? ms;
  if (raw is num) {
    ms = raw.toDouble();
  } else if (raw is String) {
    final s = raw.trim().toLowerCase();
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
    throw DtcgParseException(jsonPath, 'Unsupported duration value: $raw');
  }
  return (ms * 1000).round();
}

String capitalizeTokenSegment(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}

String _toKebabCase(String input) {
  final buffer = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final ch = input[i];
    final lower = ch.toLowerCase();
    if (ch != lower && i > 0) {
      buffer.write('-');
    }
    buffer.write(lower);
  }
  return buffer.toString();
}
