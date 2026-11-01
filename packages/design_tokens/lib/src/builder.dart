import 'dart:async';
import 'dart:convert';
import 'package:build/build.dart';

Builder w3cDesignTokenBuilder(BuilderOptions options) => W3cDesignTokenBuilder();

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

    final buffer = StringBuffer();
    buffer.writeln('// GENERATED CODE - DO NOT MODIFY BY HAND');
    buffer.writeln();
    buffer.writeln("import 'dart:ui' as ui;");
    buffer.writeln("import 'package:flutter/material.dart';");
    buffer.writeln();

    _generateSealedClasses(buffer, resolvedTokens);
    _generateThemeExtension(buffer, resolvedTokens);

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

  Map<String, Map<String, dynamic>> _resolveAliases(Map<String, Map<String, dynamic>> tokens) {
    final resolved = <String, Map<String, dynamic>>{};

    for (final entry in tokens.entries) {
      final key = entry.key;
      final valueMap = Map<String, dynamic>.from(entry.value);

      String val = valueMap['\$value'].toString();
      final visited = <String>{};

      while (val.startsWith('{') && val.endsWith('}')) {
        final aliasKey = val.substring(1, val.length - 1);
        if (visited.contains(aliasKey)) {
          throw Exception('Circular dependency detected for token: $aliasKey');
        }
        visited.add(aliasKey);

        final targetToken = tokens[aliasKey];
        if (targetToken == null) {
          throw Exception('Alias target not found: $aliasKey');
        }
        val = targetToken['\$value'].toString();
      }

      valueMap['\$value'] = val;
      resolved[key] = valueMap;
    }

    return resolved;
  }

  void _generateSealedClasses(StringBuffer buffer, Map<String, Map<String, dynamic>> tokens) {
    buffer.writeln('sealed class SurfaceToken {');
    buffer.writeln('  final Color color;');
    buffer.writeln('  const SurfaceToken(this.color);');
    buffer.writeln('}');
    buffer.writeln();

    buffer.writeln('sealed class SpacingToken {');
    buffer.writeln('  final double value;');
    buffer.writeln('  const SpacingToken(this.value);');
    buffer.writeln('}');
    buffer.writeln();

    buffer.writeln('sealed class RadiusToken {');
    buffer.writeln('  final double value;');
    buffer.writeln('  const RadiusToken(this.value);');
    buffer.writeln('}');
    buffer.writeln();

    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.')) continue;

      final parts = entry.key.split('.');
      final category = parts[1];
      final name = parts.skip(2).map((p) => _capitalize(p)).join('');

      if (category == 'surface') {
        buffer.writeln('final class Surface$name extends SurfaceToken {');
        buffer.writeln('  const Surface$name(super.color);');
        buffer.writeln('}');
      } else if (category == 'spacing') {
        buffer.writeln('final class Spacing$name extends SpacingToken {');
        buffer.writeln('  const Spacing$name(super.value);');
        buffer.writeln('}');
      } else if (category == 'radius') {
        buffer.writeln('final class Radius$name extends RadiusToken {');
        buffer.writeln('  const Radius$name(super.value);');
        buffer.writeln('}');
      }
      buffer.writeln();
    }
  }

  void _generateThemeExtension(StringBuffer buffer, Map<String, Map<String, dynamic>> tokens) {
    buffer.writeln('class MfeDesignTokens extends ThemeExtension<MfeDesignTokens> {');

    final fields = <String, String>{};

    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.')) continue;

      final parts = entry.key.split('.');
      final category = parts[1];
      final name = parts.skip(2).map((p) => _capitalize(p)).join('');
      final fieldName = '${category}${name}';

      if (category == 'surface') {
        fields[fieldName] = 'Surface$name';
        buffer.writeln('  final Surface$name $fieldName;');
      } else if (category == 'spacing') {
        fields[fieldName] = 'Spacing$name';
        buffer.writeln('  final Spacing$name $fieldName;');
      } else if (category == 'radius') {
        fields[fieldName] = 'Radius$name';
        buffer.writeln('  final Radius$name $fieldName;');
      }
    }
    buffer.writeln();

    buffer.writeln('  const MfeDesignTokens({');
    for (final field in fields.keys) {
      buffer.writeln('    required this.$field,');
    }
    buffer.writeln('  });');
    buffer.writeln();

    buffer.writeln('  factory MfeDesignTokens.baseline() {');
    buffer.writeln('    return const MfeDesignTokens(');

    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.')) continue;

      final parts = entry.key.split('.');
      final category = parts[1];
      final name = parts.skip(2).map((p) => _capitalize(p)).join('');
      final fieldName = '${category}${name}';

      final val = entry.value['\$value'].toString();

      if (category == 'surface') {
         buffer.writeln('      $fieldName: Surface$name(${_parseColor(val)}),');
      } else if (category == 'spacing' || category == 'radius') {
         buffer.writeln('      $fieldName: ${_capitalize(category)}$name(${_parseDimension(val)}),');
      }
    }
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln();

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
    buffer.writeln('    return MfeDesignTokens(');
    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.')) continue;
      final parts = entry.key.split('.');
      final category = parts[1];
      final name = parts.skip(2).map((p) => _capitalize(p)).join('');
      final fieldName = '${category}${name}';
      if (category == 'surface') {
        buffer.writeln("      $fieldName: Surface$name(parseColor(findVal('${entry.key}') ?? findVal('$fieldName'), base.$fieldName.color)),");
      } else if (category == 'spacing') {
        buffer.writeln("      $fieldName: Spacing$name(parseDouble(findVal('${entry.key}') ?? findVal('$fieldName'), base.$fieldName.value)),");
      } else if (category == 'radius') {
        buffer.writeln("      $fieldName: Radius$name(parseDouble(findVal('${entry.key}') ?? findVal('$fieldName'), base.$fieldName.value)),");
      }
    }
    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln();

    buffer.writeln('  Color resolveSurface(SurfaceToken token) {');
    buffer.writeln('    return switch (token) {');
    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.surface.')) continue;
      final parts = entry.key.split('.');
      final name = parts.skip(2).map((p) => _capitalize(p)).join('');
      final fieldName = 'surface$name';
      buffer.writeln('      Surface$name() => $fieldName.color,');
    }
    buffer.writeln('    };');
    buffer.writeln('  }');
    buffer.writeln();

    buffer.writeln('  double resolveSpacing(SpacingToken token) {');
    buffer.writeln('    return switch (token) {');
    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.spacing.')) continue;
      final parts = entry.key.split('.');
      final name = parts.skip(2).map((p) => _capitalize(p)).join('');
      final fieldName = 'spacing$name';
      buffer.writeln('      Spacing$name() => $fieldName.value,');
    }
    buffer.writeln('    };');
    buffer.writeln('  }');
    buffer.writeln();

    buffer.writeln('  double resolveRadius(RadiusToken token) {');
    buffer.writeln('    return switch (token) {');
    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.radius.')) continue;
      final parts = entry.key.split('.');
      final name = parts.skip(2).map((p) => _capitalize(p)).join('');
      final fieldName = 'radius$name';
      buffer.writeln('      Radius$name() => $fieldName.value,');
    }
    buffer.writeln('    };');
    buffer.writeln('  }');
    buffer.writeln();

    buffer.writeln('  @override');
    buffer.writeln('  MfeDesignTokens copyWith({');
    for (final field in fields.entries) {
      buffer.writeln('    ${field.value}? ${field.key},');
    }
    buffer.writeln('  }) {');
    buffer.writeln('    return MfeDesignTokens(');
    for (final field in fields.keys) {
      buffer.writeln('      $field: $field ?? this.$field,');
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
    for (final entry in tokens.entries) {
      if (!entry.key.startsWith('semantic.')) continue;
      final parts = entry.key.split('.');
      final category = parts[1];
      final name = parts.skip(2).map((p) => _capitalize(p)).join('');
      final fieldName = '${category}${name}';

      if (category == 'surface') {
         buffer.writeln('      $fieldName: Surface$name(Color.lerp(this.$fieldName.color, other.$fieldName.color, t)!),');
      } else if (category == 'spacing' || category == 'radius') {
         buffer.writeln('      $fieldName: ${_capitalize(category)}$name(ui.lerpDouble(this.$fieldName.value, other.$fieldName.value, t)!),');
      }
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

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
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
