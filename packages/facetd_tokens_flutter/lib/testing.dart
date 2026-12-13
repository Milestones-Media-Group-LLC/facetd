/// Test-only helpers for golden tests. Import from tests
/// (`package:facetd_tokens_flutter/testing.dart`). Uses `dart:io`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'tokens/default.tokens.g.dart';

bool _fontsLoaded = false;

/// Loads bundled Roboto and the SDK MaterialIcons font so goldens render
/// glyphs instead of the Ahem test font. Safe to call repeatedly.
Future<void> loadGoldenFonts() async {
  if (_fontsLoaded) return;
  final fontsDir = await _testFontsDir();
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('${fontsDir.path}Roboto-$weight.ttf').readAsBytesSync();
    roboto.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await roboto.load();

  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (flutterRoot != null && icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
  _fontsLoaded = true;
}

/// Finds the fonts bundled with this package through the nearest
/// `.dart_tool/package_config.json`, so golden tests work whether
/// `facetd_tokens_flutter` comes from a workspace path or the pub cache.
/// (`flutter test` does not support `Isolate.resolvePackageUri`.)
Future<Directory> _testFontsDir() async {
  var dir = Directory.current.absolute;
  while (true) {
    final config = File('${dir.path}/.dart_tool/package_config.json');
    if (config.existsSync()) {
      final json =
          jsonDecode(await config.readAsString()) as Map<String, Object?>;
      final packages = (json['packages']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final entry = packages.firstWhere(
        (p) => p['name'] == 'facetd_tokens_flutter',
      );
      final root = config.uri.resolve('${entry['rootUri']}/');
      final fonts = Directory.fromUri(root.resolve('test_fonts/'));
      if (File('${fonts.path}Roboto-Regular.ttf').existsSync()) return fonts;
      throw StateError(
        'facetd_tokens_flutter test_fonts not found in ${fonts.path}',
      );
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError(
        'No .dart_tool/package_config.json above ${Directory.current.path}; run pub get.',
      );
    }
    dir = parent;
  }
}

/// Host-equivalent theme: token extension plus Roboto, so text styles that
/// omit `fontFamily` still render the bundled face.
ThemeData tokenTheme(FacetdDesignTokens tokens, {required bool dark}) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
    extensions: <ThemeExtension<dynamic>>[tokens],
  );
}

/// Baseline and dark palettes, named for golden file names.
final List<(String, FacetdDesignTokens, bool)> goldenThemes = [
  ('baseline', FacetdDesignTokens.baseline(), false),
  ('dark', FacetdDesignTokens.dark(), true),
];
