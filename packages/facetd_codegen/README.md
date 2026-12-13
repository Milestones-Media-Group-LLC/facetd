# facetd_codegen

`build_runner` generators for **[Facetd](https://github.com/Milestones-Media-Group-LLC/flutter_mfe)** (*Many facets. One experience.*) Flutter microfrontends.

## Generated files

| Annotation | Output | Contents |
| --- | --- | --- |
| `@MicroFrontend` / `@MicroFrontendTarget` | `*.mfe.g.dart` (part) | `$<Class>Federation`: bus registration, route builders wrapped in `MicroBoundary`, path and query parameter parsing, and contract requirements. |
| `@MicroFrontend` / `@MicroFrontendTarget` | `*.descriptor.g.dart` | A const `FacetdGraphDescriptor` that hosts import eagerly without loading the feature's code. |
| `@MicroFrontend` / `@MicroFrontendTarget` | `*.sandbox.g.dart` | A standalone app for developing one MFE: route chips, a light/dark toggle, and a bus event log. |
| `@MicroHost` | `*.host.g.dart` | `$<Host>MicroApp`: deferred imports, loaders, typed builders for host pages, and build-time graph validation. |

The builders apply automatically to packages that depend on `facetd_codegen`.

## Installation

```yaml
dev_dependencies:
  build_runner: ^2.4.0
  facetd_codegen: ^0.1.0
```

Then run:

```bash
dart run build_runner build
```

The sandbox uses `FacetdDesignTokens` when your package can resolve the `tokensImport` library from `@MicroFrontend` (by default the one in [`facetd_tokens_flutter`](https://pub.dev/packages/facetd_tokens_flutter)). Otherwise it falls back to plain Material color schemes.

## License

MIT. See [LICENSE](LICENSE).
