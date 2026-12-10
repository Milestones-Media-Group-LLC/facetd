import 'dart:async';
import 'package:build/build.dart';
import 'package:design_tokens_core/design_tokens_core.dart';

Builder w3cDesignTokenBuilder(BuilderOptions options) => W3cDesignTokenBuilder();

/// Builds Flutter `ThemeExtension<MfeDesignTokens>` code from W3C DTCG JSON
/// using the pure-Dart [DtcgTokenDocument] IR in `design_tokens_core`.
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
