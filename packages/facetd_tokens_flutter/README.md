# facetd_tokens_flutter

Flutter design tokens for **[Facetd](https://github.com/Milestones-Media-Group-LLC/facetd)** (*Many facets. One experience.*), generated from W3C Design Tokens Community Group (DTCG) JSON.

![Animated light and dark W3C DTCG design token transition](https://raw.githubusercontent.com/Milestones-Media-Group-LLC/facetd/main/docs/media/tokens_theme_toggle.webp)

## What it provides

- `FacetdDesignTokens`, a `ThemeExtension` with `baseline()` and `dark()` presets, `fromRemoteJson()` for runtime themes, and `lerp` support for animated theme changes.
- Sealed token types (`SurfaceToken`, `SpacingToken`, `RadiusToken`, `TypographyToken`, `ElevationToken`, `MotionToken`) and `context.tokens` to resolve them.
- A `build_runner` builder that compiles any `*.tokens.json` file in your package to a matching `*.tokens.g.dart` (plus `.theme.tokens.json` preset themes).
- `package:facetd_tokens_flutter/testing.dart` with `loadGoldenFonts()` and themes for golden tests.

## Installation

```yaml
dependencies:
  facetd_tokens_flutter: ^0.3.0
```

## Usage

```dart
MaterialApp(
  theme: ThemeData(extensions: [FacetdDesignTokens.baseline()]),
  darkTheme: ThemeData(brightness: Brightness.dark, extensions: [FacetdDesignTokens.dark()]),
);

// In a widget:
final tokens = context.tokens;
Container(
  color: tokens.resolveSurface(tokens.surfacePrimary),
  padding: EdgeInsets.all(tokens.resolveSpacing(tokens.spacingMd)),
);
```

The pure-Dart token parser/IR lives in [`facetd_tokens_core`](https://pub.dev/packages/facetd_tokens_core), and the CSS/Jaspr emitter lives in [`facetd_tokens_jaspr`](https://pub.dev/packages/facetd_tokens_jaspr).

## License

MIT. See [LICENSE](LICENSE). The bundled Roboto test fonts are under the Apache License 2.0; see `test_fonts/LICENSE-Roboto.txt`.
