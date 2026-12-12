# mfe_codegen

`build_runner` generators for [flutter_mfe](https://github.com/Milestones-Media-Group-LLC/flutter_mfe) Flutter microfrontends.

## Generated files

| Annotation | Output | Contents |
| --- | --- | --- |
| `@MicroFrontend` / `@MicroFrontendTarget` | `*.mfe.g.dart` (part) | `$<Class>Federation`: bus registration, route builders wrapped in `MicroBoundary`, path and query parameter parsing, and contract requirements. |
| `@MicroFrontend` / `@MicroFrontendTarget` | `*.descriptor.g.dart` | A const `MfeGraphDescriptor` that hosts import eagerly without loading the feature's code. |
| `@MicroFrontend` / `@MicroFrontendTarget` | `*.sandbox.g.dart` | A standalone app for developing one MFE: route chips, a light/dark toggle, and a bus event log. |
| `@MicroHost` | `*.host.g.dart` | `$<Host>MicroApp`: deferred imports, loaders, typed builders for host pages, and build-time graph validation. |

The builders apply automatically to packages that depend on `mfe_codegen`.

## Installation

```yaml
dev_dependencies:
  build_runner: ^2.4.0
  mfe_codegen: ^0.1.0
```

Then run:

```bash
dart run build_runner build
```

The sandbox uses `MfeDesignTokens` when your package can resolve the `tokensImport` library from `@MicroFrontend` (by default the one in `design_tokens_flutter`). Otherwise it falls back to plain Material color schemes.

## License

MIT. See [LICENSE](LICENSE).
