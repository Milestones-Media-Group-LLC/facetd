# mfe_tokens_flutter

Flutter design tokens for [flutter_mfe](https://github.com/Milestones-Media-Group-LLC/flutter_mfe), generated from W3C Design Tokens Community Group (DTCG) JSON.

## What it provides

- `MfeDesignTokens`, a `ThemeExtension` with `baseline()` and `dark()` presets, `fromRemoteJson()` for runtime themes, and `lerp` support for animated theme changes.
- Sealed token types (`SurfaceToken`, `SpacingToken`, `RadiusToken`, `TypographyToken`, `ElevationToken`, `MotionToken`) and `context.tokens` to resolve them.
- A `build_runner` builder that compiles any `*.tokens.json` file in your package to a matching `*.tokens.g.dart` (plus `.theme.tokens.json` preset themes).
- `package:mfe_tokens_flutter/testing.dart` with `loadGoldenFonts()` and themes for golden tests.

## Installation

```yaml
dependencies:
  mfe_tokens_flutter: ^0.1.0
```

## Usage

```dart
MaterialApp(
  theme: ThemeData(extensions: [MfeDesignTokens.baseline()]),
  darkTheme: ThemeData(brightness: Brightness.dark, extensions: [MfeDesignTokens.dark()]),
);

// In a widget:
final tokens = context.tokens;
Container(
  color: tokens.resolveSurface(tokens.surfacePrimary),
  padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
);
```

The pure-Dart token parser/IR lives in [`mfe_tokens_core`](https://pub.dev/packages/mfe_tokens_core), and the CSS/Jaspr emitter lives in [`mfe_tokens_jaspr`](https://pub.dev/packages/mfe_tokens_jaspr).

## License

MIT. See [LICENSE](LICENSE). The bundled Roboto test fonts are under the Apache License 2.0; see `test_fonts/LICENSE-Roboto.txt`.
