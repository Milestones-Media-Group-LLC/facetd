part of 'dtcg_ir.dart';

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

/// Escapes a string literal for safe embedding inside single-quoted CSS strings,
/// including HTML-sensitive characters that could close an inline `<style>` tag.
String escapeCssString(String value) => value
    .replaceAll('\\', '\\\\')
    .replaceAll('\u0000', '')
    .replaceAll("'", "\\'")
    .replaceAll('/', r'\/')
    .replaceAll('<', r'\3c ')
    .replaceAll('>', r'\3e ')
    .replaceAll('\f', r'\c ')
    .replaceAll('\r', '')
    .replaceAll('\n', ' ');

String _requireNonEmptyString(Object? raw, String jsonPath) {
  if (raw is! String || raw.trim().isEmpty) {
    throw DtcgParseException(jsonPath, 'Expected non-empty String, got: $raw');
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
