# mfe_core

The Flutter host runtime for [flutter_mfe](https://github.com/Milestones-Media-Group-LLC/flutter_mfe) microfrontends.

## What it provides

- `MicroContractBus`: typed intent dispatch that resolves to `MicroCompleted`, `MicroCancelled`, or `MicroFaulted`, plus broadcast events and interceptors.
- `MicroScope` and `MicroScopeProvider`: hierarchical dependency injection. Every mounted route gets a child scope that is disposed when the route pops.
- `MicroBoundary`: contains build-time crashes to one route, reports them to a `MicroFaultReporter`, and shows a retry screen with a way back. Exception details appear only in debug builds.
- `MicroApp`, `MicroRouterConfig`, and `MicroNavigation`: a `Router` built on the typed navigation graph, with deep links, shell navigators, guards, and capability checks.
- `MfeLoader`: deferred loading with on-demand, eager, and idle-prefetch policies, automatic retry, and an `MfeBundlesPanel` for debugging load states.
- Opt-in tracing (`MicroTraceInterceptor`) and fault reporting (`InMemoryFaultReporter`).

## Installation

```yaml
dependencies:
  mfe_core: ^0.1.0
  mfe_annotations: ^0.1.0

dev_dependencies:
  build_runner: ^2.4.0
  mfe_codegen: ^0.1.0
```

## Usage

Annotate a feature with `@MicroFrontend` and its routes with `@MicroRoute`, and declare mounts on a host class with `@MicroHost`. `mfe_codegen` generates `$<Host>MicroApp`, which you pass to `MicroRouterConfig`:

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

The [flutter_mfe README](https://github.com/Milestones-Media-Group-LLC/flutter_mfe#quick-start) walks through a complete contract, feature, and host.

## License

MIT. See [LICENSE](LICENSE).
