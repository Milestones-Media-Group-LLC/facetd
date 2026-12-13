# facetd_jaspr_codegen

`build_runner` generators for **[Facetd](https://github.com/Milestones-Media-Group-LLC/flutter_mfe)** (*Many facets. One experience.*) that emit Jaspr component routes (`.jaspr.g.dart`) and a Jaspr host composition (`.jaspr_host.g.dart`).

Descriptors stay in [`facetd_codegen`](https://pub.dev/packages/facetd_codegen) (`*.descriptor.g.dart`). This package only emits the renderer: `JasprMicroBoundary` route builders and a `JasprMicroApp` whose loaders are deferred libraries. It does not import `package:flutter`.

## Installation

```yaml
dev_dependencies:
  build_runner: ^2.4.0
  facetd_jaspr_codegen: ^0.1.0
```

## License

MIT. See [LICENSE](LICENSE).
