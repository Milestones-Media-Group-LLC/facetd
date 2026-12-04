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

/// Parsed composite typography token.
final class DtcgTypographyValue {
  final String? fontFamily;
  final double? fontSizePx;
  final int? fontWeight;
  final double? letterSpacingPx;
  final double? lineHeight;

  const DtcgTypographyValue({
    this.fontFamily,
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

  static DtcgTypographyValue parse(Object? raw, String jsonPath) {
    if (raw is! Map<String, dynamic>) {
      throw DtcgParseException(
        jsonPath,
        'Typography token value must be a composite object, got: $raw',
      );
    }
    final family = raw['fontFamily'];
    if (family != null && family is! String) {
      throw DtcgParseException(
        '$jsonPath.fontFamily',
        'fontFamily must be a String, got: $family',
      );
    }
    final fontSize = raw.containsKey('fontSize')
        ? parseDimension(raw['fontSize'], '$jsonPath.fontSize')
        : null;
    final fontWeight = raw.containsKey('fontWeight')
        ? parseFontWeight(raw['fontWeight'], '$jsonPath.fontWeight')
        : null;
    final letterSpacing = raw.containsKey('letterSpacing')
        ? parseDimension(raw['letterSpacing'], '$jsonPath.letterSpacing')
        : null;
    final lineHeightRaw = raw.containsKey('lineHeight')
        ? raw['lineHeight']
        : raw['height'];
    final lineHeight = lineHeightRaw == null
        ? null
        : parseDimension(lineHeightRaw, '$jsonPath.lineHeight');

    return DtcgTypographyValue(
      fontFamily: family as String?,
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

/// Renderer-independent W3C DTCG intermediate representation.
final class DtcgTokenDocument {
  final List<DtcgSemanticToken> tokens;

  const DtcgTokenDocument(this.tokens);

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
      final typed = _parseTypedValue(category, entry.value, entry.key);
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
      );
    }

    return DtcgTokenDocument([
      for (final entry in baseEntries)
        DtcgSemanticToken(
          key: entry.key,
          category: entry.category,
          name: entry.name,
          cssVarName: entry.cssVarName,
          value: entry.value,
          darkValue: darkValues[entry.key],
        ),
    ]);
  }

  static void _flatten(
    Map<String, dynamic> node,
    String prefix,
    Map<String, Map<String, dynamic>> out,
  ) {
    node.forEach((key, value) {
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
    String jsonPath,
  ) {
    return switch (category) {
      DtcgCategory.surface => DtcgColorValue.parse(raw, jsonPath),
      DtcgCategory.spacing ||
      DtcgCategory.radius ||
      DtcgCategory.elevation => parseDimension(raw, jsonPath),
      DtcgCategory.typography => DtcgTypographyValue.parse(raw, jsonPath),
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
