import 'dart:async';

import 'package:build/build.dart';
import 'package:facetd_tokens_core/facetd_tokens_core.dart';

import 'flutter_token_emitter.dart';

Builder w3cDesignTokenBuilder(BuilderOptions options) =>
    W3cDesignTokenBuilder();

Builder w3cThemeTokenBuilder(BuilderOptions options) => W3cThemeTokenBuilder();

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
    final doc = DtcgTokenDocument.parse(content);
    final outputId = inputId.changeExtension('.g.dart');
    await buildStep.writeAsString(outputId, emitFlutterTokensDart(doc));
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
    final doc = DtcgTokenDocument.parse(content);
    final generated = emitFlutterThemeTokensDart(
      doc,
      prefix: dartIdentifierFromTokenFile(inputId.path),
    );
    final outputPath = inputId.path.replaceFirst(
      RegExp(r'\.theme\.tokens\.json$'),
      '.theme.tokens.g.dart',
    );
    final outputId = AssetId(inputId.package, outputPath);
    await buildStep.writeAsString(outputId, generated);
  }
}
