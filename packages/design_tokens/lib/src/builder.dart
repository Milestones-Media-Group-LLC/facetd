import 'dart:async';
import 'dart:convert';
import 'package:build/build.dart';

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
  _Category('surface', 'color', 'Color'),
  _Category('spacing', 'value', 'double'),
  _Category('radius', 'value', 'double'),
  _Category('typography', 'style', 'TextStyle'),
  _Category('elevation', 'value', 'double'),
  _Category('motion', 'duration', 'Duration'),
];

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
    final resolvedTokens = _resolveAliases(flatTokens);
    final semanticTokens = _collectSemanticTokens(resolvedTokens);
    final darkOverrides = _collectDarkOverrides(resolvedTokens, semanticTokens);

    final buffer = StringBuffer();
    buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
    buffer.writeln();
    buffer.writeln("import 'dart:ui' as ui;");
    buffer.writeln("import 'package:flutter/material.dart';");
    buffer.writeln();

    _generateSealedClasses(buffer, semanticTokens);
    _generateThemeExtension(buffer, semanticTokens, darkOverrides);

    final outputId = inputId.changeExtension('.g.dart');
    await buildStep.writeAsString(outputId, buffer.toString());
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
  ) {
    buffer.writeln('class MfeDesignTokens extends ThemeExtension<MfeDesignTokens> {');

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

    buffer.writeln('  /// Baseline tokens with every `semantic.dark.*` override applied.');
    buffer.writeln('  factory MfeDesignTokens.dark() {');
    buffer.writeln('    return const MfeDesignTokens(');
    for (final token in tokens) {
      final value = darkOverrides.containsKey(token.fieldName) ? darkOverrides[token.fieldName] : token.value;
      buffer.writeln('      ${token.fieldName}: ${token.className}(${_literal(token.category, value)}),');
    }
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln();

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

  void _generateFromRemoteJson(StringBuffer buffer, List<_SemanticToken> tokens) {
    buffer.writeln('  factory MfeDesignTokens.fromRemoteJson(Map<String, dynamic> json) {');
    buffer.writeln('    final base = MfeDesignTokens.baseline();');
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
    String remoteLookup(_SemanticToken token) =>
        "findVal('${token.key}') ?? findVal('${token.fieldName}')";

    // `on<Name>` surface colors (text drawn on `<name>`) that a remote theme
    // omits are derived from the remote `<name>`, so overriding e.g. `primary`
    // alone can never leave baseline text on an unrelated background.
    final byField = {for (final t in tokens) t.fieldName: t};
    final darkText = byField['surfaceTextPrimary'];
    final lightText = byField['surfaceBackground'];
    final onPairs = <_SemanticToken, _SemanticToken>{
      if (darkText != null && lightText != null)
        for (final t in tokens)
          if (t.category.key == 'surface' && t.name.startsWith('On'))
            if (byField['surface${t.name.substring(2)}'] case final pair?) t: pair,
    };
    if (onPairs.isNotEmpty) {
      buffer.writeln('    /// Whichever palette text color contrasts more with [background].');
      buffer.writeln('    Color contrastingOn(Color background) {');
      buffer.writeln('      final dark = base.${darkText!.fieldName}.color;');
      buffer.writeln('      final light = base.${lightText!.fieldName}.color;');
      buffer.writeln('      double ratio(Color a, Color b) {');
      buffer.writeln('        final la = a.computeLuminance(), lb = b.computeLuminance();');
      buffer.writeln('        return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);');
      buffer.writeln('      }');
      buffer.writeln('      return ratio(dark, background) >= ratio(light, background) ? dark : light;');
      buffer.writeln('    }');
      buffer.writeln();
      for (final pair in onPairs.values.toSet()) {
        buffer.writeln(
          '    final ${pair.fieldName}Remote = parseColor(${remoteLookup(pair)}, base.${pair.fieldName}.color);',
        );
      }
      buffer.writeln();
    }

    buffer.writeln('    return MfeDesignTokens(');
    for (final token in tokens) {
      final parser = _remoteParser(token.category);
      final member = token.category.member;
      final pair = onPairs[token];
      final fallback = pair != null
          ? 'contrastingOn(${pair.fieldName}Remote)'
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
      case 'surface':
        return 'parseColor';
      case 'typography':
        return 'parseTextStyle';
      case 'motion':
        return 'parseDuration';
      default:
        return 'parseDouble';
    }
  }

  String _lerpExpression(_SemanticToken token) {
    final f = token.fieldName;
    final m = token.category.member;
    switch (token.category.key) {
      case 'surface':
        return 'Color.lerp(this.$f.$m, other.$f.$m, t)!';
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
      case 'surface':
        return _parseColor(value.toString());
      case 'spacing':
      case 'radius':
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
