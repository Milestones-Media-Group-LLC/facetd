import 'dart:async';

import 'package:build/build.dart';
import 'package:facetd_tokens_core/facetd_tokens_core.dart';

import 'css_token_emitter.dart';

Builder w3cCssTokenBuilder(BuilderOptions options) => W3cCssTokenBuilder();

Builder w3cCssThemeTokenBuilder(BuilderOptions options) =>
    W3cCssThemeTokenBuilder();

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
    final doc = DtcgTokenDocument.parse(content);
    final generated = emitCssTokensDart(doc);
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
    final doc = DtcgTokenDocument.parse(content);
    final generated = emitCssThemeTokensDart(
      doc,
      prefix: dartIdentifierFromTokenFile(inputId.path),
    );
    final outputPath = inputId.path.replaceFirst(
      RegExp(r'\.theme\.tokens\.json$'),
      '.theme.css_tokens.g.dart',
    );
    final outputId = AssetId(inputId.package, outputPath);
    await buildStep.writeAsString(outputId, generated);
  }
}
