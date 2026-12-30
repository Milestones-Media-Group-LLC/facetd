part of 'dtcg_ir.dart';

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
    if (c <= 0.04045) return c / 12.92;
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

/// Renderer-agnostic `@font-face` web font rule declared via `$extensions.facetd.fontFaces`.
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

  static const Set<String> _validDisplays = <String>{
    'auto',
    'block',
    'swap',
    'fallback',
    'optional',
  };

  static final RegExp _weightNumberPattern = RegExp(r'^\d+(?:\.\d+)?$');
  static final RegExp _formatIdentPattern = RegExp(
    r'^[a-zA-Z0-9][a-zA-Z0-9_-]*$',
  );
  static final RegExp _obliqueAnglePattern = RegExp(
    r'^([+-]?(?:\d+(?:\.\d+)?|\.\d+))(deg|grad|rad|turn)$',
  );
  static final RegExp _unsafeSrcCharsPattern = RegExp(
    r'[\x00-\x1F\x7F\s<>\"'
    "'"
    r'\\`]',
  );

  static String _validateFamily(String value, String jsonPath) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw DtcgParseException(jsonPath, 'family must not be empty');
    }
    return trimmed;
  }

  static String _validateDisplay(String value, String jsonPath) {
    final normalized = value.trim().toLowerCase();
    if (!_validDisplays.contains(normalized)) {
      throw DtcgParseException(
        jsonPath,
        'Unsupported font-display value "$value". '
        'Allowed: ${_validDisplays.join(', ')}',
      );
    }
    return normalized;
  }

  static double? _parseObliqueAngleDegrees(String token) {
    final match = _obliqueAnglePattern.firstMatch(token);
    if (match == null) return null;
    final numeric = double.tryParse(match.group(1)!);
    if (numeric == null || !numeric.isFinite) return null;
    final unit = match.group(2)!;
    final degrees = switch (unit) {
      'deg' => numeric,
      'grad' => numeric * 0.9,
      'rad' => numeric * (180.0 / math.pi),
      'turn' => numeric * 360.0,
      _ => double.nan,
    };
    if (!degrees.isFinite || degrees < -90.0 || degrees > 90.0) {
      return null;
    }
    return degrees;
  }

  static String _validateStyle(String value, String jsonPath) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'normal' ||
        normalized == 'italic' ||
        normalized == 'oblique') {
      return normalized;
    }
    final parts = normalized.split(RegExp(r'\s+'));
    if (parts.first == 'oblique' && (parts.length == 2 || parts.length == 3)) {
      final firstDeg = _parseObliqueAngleDegrees(parts[1]);
      if (firstDeg != null) {
        if (parts.length == 2) {
          return 'oblique ${parts[1]}';
        }
        final secondDeg = _parseObliqueAngleDegrees(parts[2]);
        if (secondDeg != null && firstDeg <= secondDeg) {
          return 'oblique ${parts[1]} ${parts[2]}';
        }
      }
    }
    throw DtcgParseException(
      jsonPath,
      'Unsupported font-style value "$value". '
      'Expected normal, italic, or oblique [<angle> [<angle>]]',
    );
  }

  static String _validateWeight(String value, String jsonPath) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'normal' || normalized == 'bold') {
      return normalized;
    }
    final parts = normalized.split(RegExp(r'\s+'));
    if (parts.length == 1 || parts.length == 2) {
      final parsed = <double>[];
      var valid = true;
      for (final part in parts) {
        if (!_weightNumberPattern.hasMatch(part)) {
          valid = false;
          break;
        }
        final number = double.tryParse(part);
        if (number == null || !number.isFinite || number < 1 || number > 1000) {
          valid = false;
          break;
        }
        parsed.add(number);
      }
      if (valid && (parsed.length == 1 || parsed[0] <= parsed[1])) {
        return parts.join(' ');
      }
    }
    throw DtcgParseException(
      jsonPath,
      'Unsupported font-weight value "$value". '
      'Expected normal, bold, or a numeric weight/range between 1 and 1000',
    );
  }

  static String _validateFormat(String value, String jsonPath) {
    final trimmed = value.trim();
    if (!_formatIdentPattern.hasMatch(trimmed)) {
      throw DtcgParseException(
        jsonPath,
        'Unsupported font format identifier "$value"',
      );
    }
    return trimmed;
  }

  static String _validateSrc(String value, String jsonPath) {
    if (value.isEmpty || _unsafeSrcCharsPattern.hasMatch(value)) {
      throw DtcgParseException(
        jsonPath,
        'Unsupported font src "$value": contains disallowed characters',
      );
    }
    final uri = Uri.tryParse(value);
    if (uri == null) {
      throw DtcgParseException(
        jsonPath,
        'Unsupported font src "$value": invalid URI',
      );
    }
    if (uri.hasScheme) {
      final scheme = uri.scheme.toLowerCase();
      if ((scheme != 'http' && scheme != 'https') || uri.host.isEmpty) {
        throw DtcgParseException(
          jsonPath,
          'Unsupported font src scheme "$scheme": only relative paths or http/https URLs are allowed',
        );
      }
    } else if (value.startsWith('//')) {
      throw DtcgParseException(
        jsonPath,
        'Protocol-relative font src "$value" is not allowed',
      );
    }
    return value;
  }

  /// Emits a valid CSS `@font-face` declaration block.
  ///
  /// Defensively validates all descriptors so direct `const DtcgFontFace(...)`
  /// callers cannot bypass [DtcgFontFace.parse].
  String toCssRule() {
    final validFamily = _validateFamily(family, 'DtcgFontFace.family');
    final validSrc = _validateSrc(src, 'DtcgFontFace.src');
    final validDisplay = _validateDisplay(display, 'DtcgFontFace.display');
    final validStyle = style == null
        ? null
        : _validateStyle(style!, 'DtcgFontFace.style');
    final validWeight = weight == null
        ? null
        : _validateWeight(weight!, 'DtcgFontFace.weight');
    final validFormat = format == null
        ? null
        : _validateFormat(format!, 'DtcgFontFace.format');

    final buffer = StringBuffer()
      ..writeln('@font-face {')
      ..writeln("  font-family: '${escapeCssString(validFamily)}';");
    if (validStyle != null) {
      buffer.writeln('  font-style: $validStyle;');
    }
    if (validWeight != null) {
      buffer.writeln('  font-weight: $validWeight;');
    }
    buffer.writeln('  font-display: $validDisplay;');
    final escapedSrc = escapeCssString(validSrc);
    if (validFormat != null) {
      buffer.writeln(
        "  src: url('$escapedSrc') format('${escapeCssString(validFormat)}');",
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
    final family = _validateFamily(
      _requireNonEmptyString(map['family'], '$jsonPath.family'),
      '$jsonPath.family',
    );
    final srcRaw = map['src'];
    if (srcRaw is! String) {
      throw DtcgParseException(
        '$jsonPath.src',
        'Expected non-empty String, got: $srcRaw',
      );
    }
    final src = _validateSrc(srcRaw, '$jsonPath.src');
    final formatRaw = _optionalNonEmptyString(
      map['format'],
      '$jsonPath.format',
    );
    final format = formatRaw == null
        ? null
        : _validateFormat(formatRaw, '$jsonPath.format');
    final weightRaw = map['weight'];
    final String? weight;
    if (weightRaw == null) {
      weight = null;
    } else if (weightRaw is num) {
      weight = _validateWeight(weightRaw.toString(), '$jsonPath.weight');
    } else if (weightRaw is String && weightRaw.trim().isNotEmpty) {
      weight = _validateWeight(weightRaw.trim(), '$jsonPath.weight');
    } else {
      throw DtcgParseException(
        '$jsonPath.weight',
        'weight must be a non-empty String or num, got: $weightRaw',
      );
    }
    final styleRaw = _optionalNonEmptyString(map['style'], '$jsonPath.style');
    final style = styleRaw == null
        ? null
        : _validateStyle(styleRaw, '$jsonPath.style');
    final displayRaw =
        _optionalNonEmptyString(map['display'], '$jsonPath.display') ?? 'swap';
    final display = _validateDisplay(displayRaw, '$jsonPath.display');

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
  int get hashCode => Object.hash(family, src, format, weight, style, display);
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
      final extKey = tokenExtensions.containsKey('facetd') ? 'facetd' : 'mfe';
      final extObj = tokenExtensions[extKey];
      if (extObj is Map<Object?, Object?> &&
          extObj.containsKey('fontPackage')) {
        hasExplicitFontPackage = true;
        fontPackage = _parseNullableFontPackage(
          extObj['fontPackage'],
          '$jsonPath.\$extensions.$extKey.fontPackage',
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

/// Exact set of standard semantic field names defined on `FacetdDesignTokens` /
/// `FacetdCssDesignTokens`.
const Set<String> standardFacetdTokenFields = <String>{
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
