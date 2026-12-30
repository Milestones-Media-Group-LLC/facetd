import 'dart:async';
import 'dart:convert';

import 'package:build/build.dart';
import 'package:facetd_tokens_flutter/src/builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:source_gen/source_gen.dart';

class _FakeBuildStep implements BuildStep {
  _FakeBuildStep(this.inputId, this._content);

  @override
  final AssetId inputId;
  final String _content;
  final Map<AssetId, String> written = {};

  @override
  Future<String> readAsString(AssetId id, {Encoding encoding = utf8}) async =>
      _content;

  @override
  Future<void> writeAsString(
    AssetId id,
    FutureOr<String> contents, {
    Encoding encoding = utf8,
  }) async {
    written[id] = await contents;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('W3cDesignTokenBuilder InvalidGenerationSourceError', () {
    test(
      'reports JSON-path-located error on invalid DTCG token value',
      () async {
        final builder = W3cDesignTokenBuilder();
        final step = _FakeBuildStep(
          AssetId('my_pkg', 'lib/design.tokens.json'),
          '''
{
  "semantic": {
    "surface": {
      "primary": {
        "\$type": "color",
        "\$value": "not-a-color"
      }
    }
  }
}
''',
        );

        await expectLater(
          () => builder.build(step),
          throwsA(
            isA<InvalidGenerationSourceError>()
                .having(
                  (e) => e.message,
                  'message',
                  contains('lib/design.tokens.json'),
                )
                .having(
                  (e) => e.message,
                  'message',
                  contains('semantic.surface.primary'),
                )
                .having((e) => e.todo, 'todo', isNotEmpty),
          ),
        );
      },
    );

    test('reports file-located error on malformed JSON syntax', () async {
      final builder = W3cThemeTokenBuilder();
      final step = _FakeBuildStep(
        AssetId('my_pkg', 'lib/brand.theme.tokens.json'),
        '{ invalid json',
      );

      await expectLater(
        () => builder.build(step),
        throwsA(
          isA<InvalidGenerationSourceError>()
              .having(
                (e) => e.message,
                'message',
                contains('lib/brand.theme.tokens.json'),
              )
              .having((e) => e.todo, 'todo', isNotEmpty),
        ),
      );
    });

    test('reports JSON-path-located error on cyclic DTCG alias', () async {
      final builder = W3cDesignTokenBuilder();
      final step = _FakeBuildStep(
        AssetId('my_pkg', 'lib/cyclic.tokens.json'),
        '''
{
  "semantic": {
    "surface": {
      "a": { "\$type": "color", "\$value": "{semantic.surface.b}" },
      "b": { "\$type": "color", "\$value": "{semantic.surface.a}" }
    }
  }
}
''',
      );

      await expectLater(
        () => builder.build(step),
        throwsA(
          isA<InvalidGenerationSourceError>()
              .having(
                (e) => e.message,
                'message',
                contains('lib/cyclic.tokens.json'),
              )
              .having(
                (e) => e.message,
                'message',
                contains('semantic.surface'),
              ),
        ),
      );
    });
  });
}
