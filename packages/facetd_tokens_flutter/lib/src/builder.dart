import 'dart:async';

import 'package:build/build.dart';
import 'package:dart_style/dart_style.dart';
import 'package:facetd_tokens_core/facetd_tokens_core.dart';
import 'package:source_gen/source_gen.dart';

import 'flutter_token_emitter.dart';

final DartFormatter _formatter = DartFormatter(
  languageVersion: DartFormatter.latestLanguageVersion,
);

Builder w3cDesignTokenBuilder(BuilderOptions options) =>
    W3cDesignTokenBuilder();

Builder w3cThemeTokenBuilder(BuilderOptions options) => W3cThemeTokenBuilder();

DtcgTokenDocument _parseTokensOrThrow(String content, AssetId inputId) {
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

/// Builds Flutter `ThemeExtension<FacetdDesignTokens>` code from W3C DTCG JSON
/// using the pure-Dart [DtcgTokenDocument] IR in `facetd_tokens_core`.
class W3cDesignTokenBuilder implements Builder {
  @override
  Map<String, List<String>> get buildExtensions => const {
    '.tokens.json': ['.tokens.g.dart'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final inputId = buildStep.inputId;
    final content = await buildStep.readAsString(inputId);
    final doc = _parseTokensOrThrow(content, inputId);
    final String generated;
    try {
      generated = _formatter.format(emitFlutterTokensDart(doc));
    } on ArgumentError catch (e) {
      throw InvalidGenerationSourceError(
        '${inputId.path}: ${e.message}',
        todo: 'Fix the invalid token configuration in ${inputId.path}.',
      );
    }
    final outputId = inputId.changeExtension('.g.dart');
    await buildStep.writeAsString(outputId, generated);
  }
}

/// Builds downstream `.theme.tokens.g.dart` presets (`<prefix>Tokens`,
/// `<prefix>DarkTokens`, `<prefix>ThemeData`) from `.theme.tokens.json`.
class W3cThemeTokenBuilder implements Builder {
  @override
  Map<String, List<String>> get buildExtensions => const {
    '.theme.tokens.json': ['.theme.tokens.g.dart'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final inputId = buildStep.inputId;
    final content = await buildStep.readAsString(inputId);
    final doc = _parseTokensOrThrow(content, inputId);
    final String generated;
    try {
      generated = _formatter.format(
        emitFlutterThemeTokensDart(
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
      '.theme.tokens.g.dart',
    );
    final outputId = AssetId(inputId.package, outputPath);
    await buildStep.writeAsString(outputId, generated);
  }
}
