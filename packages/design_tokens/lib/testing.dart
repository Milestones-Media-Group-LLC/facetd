/// Test-only helpers for golden tests across the workspace. Import from
/// tests only (`package:design_tokens/testing.dart`): it uses `dart:io`.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens/default.tokens.g.dart';

bool _fontsLoaded = false;

/// Loads the bundled Roboto (`test_fonts/`) under Material's default family
/// and the SDK's MaterialIcons, so goldens render real glyphs instead of the
/// Ahem test font and are stable across machines. Safe to call repeatedly.
Future<void> loadGoldenFonts() async {
  if (_fontsLoaded) return;
  final fontsDir = _testFontsDir();
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold']) {
    final bytes = File('${fontsDir.path}/Roboto-$weight.ttf').readAsBytesSync();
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

/// `flutter test` runs from the package under test, so walk up to the
/// workspace and find `packages/design_tokens/test_fonts`.
Directory _testFontsDir() {
  var dir = Directory.current.absolute;
  while (true) {
    for (final candidate in [
      Directory('${dir.path}/test_fonts'),
      Directory('${dir.path}/packages/design_tokens/test_fonts'),
    ]) {
      if (File('${candidate.path}/Roboto-Regular.ttf').existsSync()) {
        return candidate;
      }
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError(
        'packages/design_tokens/test_fonts not found above ${Directory.current.path}',
      );
    }
    dir = parent;
  }
}

/// The host-equivalent theme for [tokens]: Material defaults derive from the
/// token palette, as in `ShowcaseHostApp`.
ThemeData tokenTheme(MfeDesignTokens tokens, {required bool dark}) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: tokens.resolveSurface(tokens.surfacePrimary),
    brightness: dark ? Brightness.dark : Brightness.light,
    surface: tokens.resolveSurface(tokens.surfaceSurface),
  ),
  scaffoldBackgroundColor: tokens.resolveSurface(tokens.surfaceBackground),
  extensions: [tokens],
);

/// Baseline and dark palettes, named for golden file names.
final List<(String, MfeDesignTokens, bool)> goldenThemes = [
  ('baseline', MfeDesignTokens.baseline(), false),
  ('dark', MfeDesignTokens.dark(), true),
];
