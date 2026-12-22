# facetd_flutter

The Flutter host runtime for **[Facetd](https://github.com/Milestones-Media-Group-LLC/facetd)** (*Many facets. One experience.*).

![Federated MFE navigation flow across Catalog, Product Modal, and Checkout routes](https://raw.githubusercontent.com/Milestones-Media-Group-LLC/facetd/main/docs/media/mfe_navigation_flow.webp)

## What it provides

- `MicroContractBus`: typed intent dispatch that resolves to `MicroCompleted`, `MicroCancelled`, or `MicroFaulted`, plus broadcast events and interceptors.
- `MicroScope` and `MicroScopeProvider`: hierarchical dependency injection. Every mounted route gets a child scope that is disposed when the route pops.
- `MicroBoundary`: contains build-time crashes to one route, reports them to a `MicroFaultReporter`, and shows a retry screen with a way back. Exception details appear only in debug builds.
- `MicroApp`, `MicroRouterConfig`, and `MicroNavigation`: a `Router` built on the typed navigation graph, with deep links, shell navigators, guards, and capability checks.
- `FacetdLoader`: deferred loading with on-demand, eager, and idle-prefetch policies, automatic retry, and a `FacetdBundlesPanel` for debugging load states.
- Opt-in tracing (`MicroTraceInterceptor`) and fault reporting (`InMemoryFaultReporter`).
- Re-exports `facetd_core` and `facetd_runtime` so Flutter MFEs and hosts only need a single `package:facetd_flutter/facetd_flutter.dart` import.

## Installation

```yaml
dependencies:
  facetd_flutter: ^0.2.0

dev_dependencies:
  build_runner: ^2.4.0
  facetd_codegen: ^0.2.0
```

## Usage

Annotate a feature with `@MicroFrontend` and its routes with `@MicroRoute`, and declare mounts on a host class with `@MicroHost`. [`facetd_codegen`](https://pub.dev/packages/facetd_codegen) generates `$<Host>MicroApp`, which you pass to `MicroRouterConfig`:

```dart
final bus = MicroContractBus();
final host = $NotesHostMicroApp(
  bus: bus,
  rootScope: DefaultMicroScope(bus: bus),
  providedContracts: const {'notes': notesContractVersion},
  homeBuilder: (context, params) => const HomePage(),
);

runApp(MaterialApp.router(routerConfig: MicroRouterConfig(registry: host.app.registry)));
```

The [Facetd README](https://github.com/Milestones-Media-Group-LLC/facetd#quick-start) walks through a complete contract, feature, and host.

## License

MIT. See [LICENSE](LICENSE).
