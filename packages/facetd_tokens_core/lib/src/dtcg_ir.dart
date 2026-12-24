import 'dart:convert';
import 'dart:math' as math;

part 'dtcg_roles.dart';
part 'dtcg_values.dart';
part 'dtcg_parsing.dart';
part 'dtcg_contrast.dart';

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
      final extKey = rootExtensions.containsKey('facetd') ? 'facetd' : 'mfe';
      final extObj = rootExtensions[extKey];
      if (extObj != null) {
        if (extObj is! Map<String, dynamic>) {
          throw DtcgParseException(
            '\$.\$extensions.$extKey',
            '\$extensions.$extKey must be a JSON object.',
          );
        }
        if (extObj.containsKey('fontPackage')) {
          docFontPackage = _parseNullableFontPackage(
            extObj['fontPackage'],
            '\$.\$extensions.$extKey.fontPackage',
          );
        }
        final facesRaw = extObj['fontFaces'];
        if (facesRaw != null) {
          if (facesRaw is! List<dynamic>) {
            throw DtcgParseException(
              '\$.\$extensions.$extKey.fontFaces',
              '\$extensions.$extKey.fontFaces must be a JSON list.',
            );
          }
          for (var i = 0; i < facesRaw.length; i++) {
            fontFaces.add(
              DtcgFontFace.parse(
                facesRaw[i],
                '\$extensions.$extKey.fontFaces[$i]',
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
          '--facetd-${category.key}-${parts.skip(2).map(_toKebabCase).join('-')}';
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
      final baseKey =
          'semantic.${entry.key.substring('semantic.dark.'.length)}';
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
