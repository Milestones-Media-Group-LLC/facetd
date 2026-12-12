# mfe_jaspr_codegen

Build_runner generators that emit Jaspr component routes (`.jaspr.g.dart`)
and a Jaspr host composition (`.jaspr_host.g.dart`).

Descriptors stay in `mfe_codegen` (`*.descriptor.g.dart`). This package only
emits the renderer: `JasprMicroBoundary` route builders and a `JasprMicroApp`
whose loaders are deferred libraries. It does not import `package:flutter`.

## Installation

```yaml
dev_dependencies:
  build_runner: ^2.4.0
  mfe_jaspr_codegen: ^0.1.0
```

## License

MIT. See [LICENSE](LICENSE).
