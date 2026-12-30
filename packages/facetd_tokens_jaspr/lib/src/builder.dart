import 'dart:async';

import 'package:build/build.dart';
import 'package:dart_style/dart_style.dart';
import 'package:facetd_tokens_core/facetd_tokens_core.dart';
import 'package:source_gen/source_gen.dart';

import 'css_token_emitter.dart';

final DartFormatter _formatter = DartFormatter(
  languageVersion: DartFormatter.latestLanguageVersion,
);

Builder w3cCssTokenBuilder(BuilderOptions options) => W3cCssTokenBuilder();

Builder w3cCssThemeTokenBuilder(BuilderOptions options) =>
    W3cCssThemeTokenBuilder();

DtcgTokenDocument _parseCssTokensOrThrow(String content, AssetId inputId) {
  try {
    return DtcgTokenDocument.parse(content);
  } on DtcgParseException catch (e) {
    throw InvalidGenerationSourceError(
      '${inputId.path} (${e.jsonPath}): ${e.message}',
      todo:
          'Fix the W3C DTCG token definition at "${e.jsonPath}" in ${inputId.path}.',
    );
  } on FormatException catch (e) {
    throw InvalidGenerationSourceError(
      '${inputId.path}: invalid JSON (${e.message}).',
      todo: 'Fix the JSON syntax error in ${inputId.path}.',
    );
  }
}

/// Generates `.css_tokens.g.dart` from `.tokens.json` with zero Flutter imports.
class W3cCssTokenBuilder implements Builder {
  @override
  Map<String, List<String>> get buildExtensions => const {
    '.tokens.json': ['.css_tokens.g.dart'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final inputId = buildStep.inputId;
    final content = await buildStep.readAsString(inputId);
    final doc = _parseCssTokensOrThrow(content, inputId);
    final String generated;
    try {
      generated = _formatter.format(emitCssTokensDart(doc));
    } on ArgumentError catch (e) {
      throw InvalidGenerationSourceError(
        '${inputId.path}: ${e.message}',
        todo: 'Fix the invalid token configuration in ${inputId.path}.',
      );
    }
    final outputPath = inputId.path.replaceFirst(
      RegExp(r'\.tokens\.json$'),
      '.css_tokens.g.dart',
    );
    final outputId = AssetId(inputId.package, outputPath);
    await buildStep.writeAsString(outputId, generated);
  }
}

/// Generates downstream `.theme.css_tokens.g.dart` presets from `.theme.tokens.json`
/// with zero Flutter imports.
class W3cCssThemeTokenBuilder implements Builder {
  @override
  Map<String, List<String>> get buildExtensions => const {
    '.theme.tokens.json': ['.theme.css_tokens.g.dart'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final inputId = buildStep.inputId;
    final content = await buildStep.readAsString(inputId);
    final doc = _parseCssTokensOrThrow(content, inputId);
    final String generated;
    try {
      generated = _formatter.format(
        emitCssThemeTokensDart(
          doc,
          prefix: dartIdentifierFromTokenFile(inputId.path),
        ),
      );
    } on ArgumentError catch (e) {
      throw InvalidGenerationSourceError(
        '${inputId.path}: ${e.message}',
        todo: 'Fix the invalid theme token configuration in ${inputId.path}.',
      );
    }
    final outputPath = inputId.path.replaceFirst(
      RegExp(r'\.theme\.tokens\.json$'),
      '.theme.css_tokens.g.dart',
    );
    final outputId = AssetId(inputId.package, outputPath);
    await buildStep.writeAsString(outputId, generated);
  }
}
