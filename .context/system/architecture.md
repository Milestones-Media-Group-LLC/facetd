# Architecture & Package DAG

Compile-time federated, runtime-isolated Dart/Flutter microfrontends (`flutter_mfe_workspace`). Where any document disagrees with the code on file paths or symbols, **trust the code**.

## Monorepo Dependency DAG

```text
apps/host_shell
  ├── packages/mfe_core
  ├── packages/design_tokens
  ├── packages/mfe_concurrency
  ├── contracts/*_contract
  ├── features/receipt_mfe              (headless, eager)
  ├── features/*_mfe/*.descriptor.g.dart (eager pure-Dart graph descriptors)
  └── deferred as features/*_mfe      (UI MFE modules loaded on demand)

packages/mfe_core       ──► packages/mfe_annotations
packages/mfe_codegen    ──► packages/mfe_annotations
packages/mfe_lints      ──► packages/mfe_annotations
packages/mfe_concurrency──► flutter
contracts/*_contract    ──► packages/mfe_annotations (pure Dart only — INV-02)
```

Adding a new package requires registering it in the root `pubspec.yaml` `workspace:` list and giving it `resolution: workspace`.

## Workspace Packages

- **`packages/mfe_annotations`** (pure Dart) — Marker interfaces (`MicroIntent`, `MicroResult`, `MicroEvent`, `MicroNodeAddress`), `sealed class MicroResolution<R extends MicroResult>` (`MicroCompleted`, `MicroCancelled`, `MicroFaulted`), and annotations (`@MicroFrontend`, `@MicroContract`, `@MicroRoute(path, transition:, id:, parent:, shell:)`, `@PathParam`, `@QueryParam`, `@MicroHost`, `Mount`, `MicroTransition`: `native` / `fade` / `modal` / `none`). Also houses the pure-Dart navigation graph specs (`MfeGraphDescriptor`, sealed `MicroNodeSpec` — `PageNodeSpec`, `GroupNodeSpec`, `ShellNodeSpec`, `MountNodeSpec`, `RedirectNodeSpec`, `PathSegment`, `ParamSegment`, sealed `ParamType`: `StringParam` / `IntegerParam` / `UuidParam` / `RegexParam`), sealed `MatchResult` (`MatchedChain`, `NoMatch`, `RedirectTo`, `MatchBudgetExceeded`), static ACL specs with deny-override (`CapabilityGrants(caps, denied:)`), load policy (`MfeLoadPolicy`), graph engine (`match(..., mostSpecific:, maxStates:)`, `locate(..., via:)`, `pathFor`, `validate` in `lib/src/graph_engine.dart`), and Mermaid graph exporter (`toMermaid` in `lib/src/mermaid.dart`).
- **`contracts/*_contract`** (pure Dart, depends only on `mfe_annotations`) — The *only* communication boundary between MFEs (`INV-01`, `INV-02`). Each contract declares `@MicroContract(name, version:)` mirrored by a `*ContractVersion` constant and committed `contract.lock.json` (`INV-06`), exporting sealed intents/results, events, route helpers, and `MicroNodeAddress` leaves with `static const String nodeId`:
  - `contracts/checkout_contract` (`v1.1.0`): `StartCheckoutIntent`, `OneClickBuyIntent`, `CartModifiedResult`, `PaymentAuthorized`, `CheckoutRoutes`, `CheckoutAddress` / `CheckoutCartAddress` (`checkout.cart`).
  - `contracts/catalog_contract` (`v1.1.0`): `BrowseCatalogIntent`, `InspectProductIntent`, `CatalogBrowsedResult`, `ProductSelectedResult`, `CartUpdatedEvent`, `ReceiptGeneratedEvent` (`receiptEnvelope` typed `Object` to stay pure Dart; runtime value is a `TransferableDataEnvelope`), `CatalogRoutes`, `CatalogAddress` / `CatalogPageAddress` (`catalog.page`) / `CatalogProductAddress` (`catalog.product`).
- **`packages/mfe_core`** (Flutter) —
  - `MicroContractBus`: typed `registerIntentHandler<I, R>` returning a cancellable `BusSubscription`, `dispatch<I, R>(intent, timeout:)` resolving to `MicroResolution<R>` (handler exceptions and timeouts become `MicroFaulted`; unhandled intents throw `StateError`), broadcast `on<E>()` / `fireEvent`, `MicroBusInterceptor` (`onIntentDispatch` / `onIntentResolved` / `onEventFired`), and a `lazyHandlerResolver` hook for on-demand loading.
  - `MicroScope` / `DefaultMicroScope` / `MicroScopeProvider`: typed DI (`registerSingleton`, `registerLazySingleton`, `registerFactory`, `get`, `maybeGet`), `createChildScope()` with parent fallback, and LIFO async disposal. `MicroBoundary` installs `MicroScopeProvider` for route subtrees.
  - `MicroBoundary<I, R>`: traps subtree build exceptions inside a custom `StatelessElement` (`_FaultIsolatingElement` swaps `FlutterError.onError` / `ErrorWidget.builder` only during its synchronous `performRebuild` and restores them in `finally`), renders a fallback retry card, supports `localeOverride` and `fallbackBuilder`, reports trapped faults post-frame to `MicroFaultReporter`, and disposes its child scope on unmount (`INV-05`).
  - Router API (`micro_router.dart`, `micro_page.dart`, `micro_restoration.dart`, `shell_navigator.dart`): `MicroRouteInformationParser`, `MicroRouteConfiguration`, `MicroRouterDelegate` (page stack via `registry.buildPage`, `hostPageBuilder`, `stackBuilder`, `push` completing with pop result, `reevaluateGrants()` for reactive grant updates), `ShellNavigator` (nested `Navigator` + `RestorationMixin` keyed by `ShellNodeSpec` `NodeKey`), `MicroRouterConfig`, `MicroNavigation.of(context).push(location)` (keeps browser/router URLs synchronized), transition-aware `MicroPage`, and `MicroRestorableState`.
  - Host composition & deferred loading (`micro_app.dart`, `mfe_loader.dart`, `mfe_chunk_installer.dart`, `mfe_bundles_panel.dart`, `micro_federation_registry.dart`): `MicroApp` binds `@MicroHost` descriptors, `addressBindings`, `canonicalMounts`, `hostBuilders`, `guards`, deferred `loaders`, `moduleBuilders`, `providedContracts`, and optional `MfeChunkInstaller` (`NoOpChunkInstaller`, `AndroidDeferredComponentInstaller`, `wrapWithChunkInstaller`), running `graph.validate()`, evaluating deny-override ACLs, and installing `MfeLoader` (sealed `MfeLoadState`: `MfeIdle`, `MfeLoading`, `MfeLoaded`, `MfeLoadFailed`; `MfeLoadReport`s; `MfeClock`; `onDemand` / `eager` / `prefetchWhenIdle` with `prefetchNear(k)`, urgent preemption, and retry backoff) plus `MfeBundlesPanel` for observing live bundle load states. `MicroFederationRegistry` registers `MfeBundleRegistration` entries and dispatches routes strictly via `buildPage`.
  - Observability (`micro_telemetry.dart`, `micro_fault_reporter.dart`): opt-in `MicroTraceInterceptor` emitting `MicroTraceSpan`s to `MicroTelemetrySink`s (`InMemoryTelemetrySink` with p50/p95 stats, `DeveloperTimelineSink`) and `InMemoryFaultReporter` recording `MicroFaultReport`s.
- **`packages/design_tokens`** — `W3cDesignTokenBuilder` compiles `lib/tokens/default.tokens.json` (W3C DTCG `$value` / `$type`, `{primitive.*}` aliases including composite values, cycle detection) into `lib/tokens/default.tokens.g.dart`: sealed `SurfaceToken`, `SpacingToken`, `RadiusToken`, `TypographyToken`, `ElevationToken`, and `MotionToken`; `MfeDesignTokens extends ThemeExtension<MfeDesignTokens>` (`baseline()`, `dark()` from `semantic.dark.*`, `fromRemoteJson()`, `resolve*()`, `copyWith()`, `lerp()`); and `context.tokens` extension. Also exports `package:design_tokens/testing.dart` (`loadGoldenFonts`, `tokenTheme`, `goldenThemes`).
- **`packages/mfe_codegen`** — `source_gen` builders applied to dependent packages:
  - `MicroModuleGenerator` (via `MfeModuleReader` + `MfeFederationEmitter`) → `*.mfe.g.dart` (`$<Class>Federation` part with `registerOnBus` calling `onRegister(bus)`, `routePatterns`, `routeTransitions`, `builders` map, `contractRequirements`, regex/param extractors, and `MicroBoundary(scope: scope.createChildScope())` wrapping).
  - `MicroDescriptorGenerator` (via `MfeDescriptorEmitter`) → `*.descriptor.g.dart` (eagerly importable `const MfeGraphDescriptor`, scanner-literal, imports restricted to `mfe_annotations` and `*_contract`).
  - `MicroHostGenerator` (via `MfeHostEmitter`) → `*.host.g.dart` (deferred imports, loaders, `$<Host>MicroApp` wrapping `MicroApp`, build-time `validate()`, `warmUpFederatedLibraries()`).
  - `MicroSandboxGenerator` → `*.sandbox.g.dart` (standalone `main()` workbench with light/dark token toggle, quick-launch route chips, and bus telemetry).
- **`packages/mfe_concurrency`** — `IsolateManager` (publicly constructible; `IsolateManager.instance` default; `computeSha256Checksum`, `sha256HexSync`), `TransferableDataEnvelope` (zero-copy payloads with cached re-reads and web runtime fallback), and `HeadlessMicroModule extends MicroAppModule` for non-UI background MFEs.
- **`packages/mfe_lints`** — Unresolved-AST `MfeLinter` enforcing `INV-01..INV-07`, `ContractSurface` / `ContractDiff` for `INV-06`, `GraphDescriptorSurface` for `INV-07`, `MfeWorkspaceScanner` / `MfeLintReport`, and the `bin/mfe_lint.dart` CLI.
- **`features/checkout_mfe`** — `@MicroFrontend('checkout')`; owns `StartCheckoutIntent` and `OneClickBuyIntent` in `CheckoutModule.onRegister`; fires `PaymentAuthorized` on authorization; `?fault=true` throws once per cart (`CheckoutModule.resetTransientFaults()` in tests) to demonstrate `MicroBoundary` retry recovery.
- **`features/catalog_mfe`** — `@MicroFrontend('catalog', requires: {'checkout': '^1.0.0'})`; `/catalog` (fade) and `/catalog/product/:productId` (modal); resolves `CatalogRepository` via `MicroScopeProvider` DI or demo catalog; dispatches checkout intents over `MicroContractBus` and navigates via `CheckoutRoutes`.
- **`features/receipt_mfe`** — Headless `ReceiptServiceModule extends HeadlessMicroModule`: consumes `PaymentAuthorized` → packages JSON inside `TransferableDataEnvelope` → computes SHA-256 on `IsolateManager` → broadcasts `ReceiptGeneratedEvent`; `drain()` awaits in-flight receipts.
- **`apps/host_shell`** — `@MicroHost` in `lib/app.dart` compiles `lib/app.host.g.dart` (`$ShowcaseAppMicroApp`); `buildHostRegistry(bus)` in `lib/main.dart` wires `providedContracts`, tracing (`MicroTraceInterceptor` + `InMemoryTelemetrySink` + `DeveloperTimelineSink`), and `InMemoryFaultReporter`; `startReceiptService(registry)` starts the headless receipt service; `ShowcaseHostApp` runs `MaterialApp.router` with live theme preset swapping (incl. `Dark Baseline`), catalog launcher, span telemetry with p50/p95 latency, fault-report feed, and Verified Isolate Receipts verification.
