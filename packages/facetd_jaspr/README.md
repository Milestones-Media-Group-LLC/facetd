# facetd_jaspr

[Jaspr](https://pub.dev/packages/jaspr) host runtime for **[Facetd](https://github.com/Milestones-Media-Group-LLC/facetd)** (*Many facets. One experience.*), with server-side rendering and hydration.

The same graph descriptors, contract bus, scope pool, and loader that drive a Flutter host drive a Jaspr host. This package does not depend on Flutter.

## What it provides

- `JasprMicroApp` and `JasprMicroRouter`: match a location against the graph and check capabilities before any deferred library is fetched. A denied route renders a fallback without loading code.
- `JasprMicroBoundary`: contains route build failures, reports them to `MicroFaultReporter`, and disposes the route's scope on unmount. Exception details appear only in debug builds.
- `JasprMicroScopeProvider`, `JasprNavigator`, and `JasprFederationRegistry`.
- Re-exports `facetd_core` and `facetd_runtime` for single-import usage (`package:facetd_jaspr/facetd_jaspr.dart`).

## Installation

```yaml
dependencies:
  facetd_jaspr: ^0.3.0

dev_dependencies:
  build_runner: ^2.4.0
  facetd_jaspr_codegen: ^0.3.0
```

## Usage

Annotate a feature with `@MicroFrontend` and `@MicroRoute`, declare mounts on a host with `@MicroHost`, and mount the generated `$<Host>JasprMicroApp` inside `JasprMicroRouter`:

```dart
final bus = MicroContractBus();
final host = $NotesWebHostJasprMicroApp(
  bus: bus,
  rootScope: DefaultMicroScope(bus: bus),
  providedContracts: const {'notes': notesContractVersion},
);
final location = JasprLocationController('/');

JasprMicroRouter(app: host.app, location: location);
```

Create one bus, root scope, and `JasprMicroApp` per session, and never share a user's scope across server requests. See [`apps/launchpad_jaspr`](https://github.com/Milestones-Media-Group-LLC/facetd/tree/main/apps/launchpad_jaspr) for a complete host.

## License

MIT. See [LICENSE](LICENSE).
