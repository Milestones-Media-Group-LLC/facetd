# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

`AGENTS.md` is the authoritative spec for architectural invariants (INV-01..INV-05) and milestone definitions; this file summarizes what you need to work productively. Where they disagree on file paths, trust the code (e.g. the sandbox lives at `features/checkout_mfe/lib/checkout_module.sandbox.g.dart`, not under `lib/src/`).

## Workflow protocol

- Read `SAVEPOINT.yaml` before starting work to find the active milestone; update it after completing a milestone or hitting a blocker (record exact analyzer/compiler output under `blockers`). A milestone only moves to `completed` once `dart analyze --fatal-infos`, `flutter test` and `dart run melos run lint:invariants` pass with zero errors.
- M0–M12 are complete. The M8–M12 plan (MicroScope DI, bus interceptors/timeouts, subtree-isolated MicroBoundary with retry, token compiler expansion, `MicroFederationRegistry`, `mfe_lint` CLI, `catalog_mfe` + headless `receipt_mfe`) is in `.air/plans/next-5-mfe-development-phases.plan.md`. `agent_handoff_prompt.yaml` holds the original structured specs for M5–M7.

## Commands

Dart 3.9+ Pub Workspace (single root `pubspec.lock`) driven by Melos 8 scripts defined in the root `pubspec.yaml`.

```bash
dart pub get                          # bootstrap/link all workspace packages
dart run melos run codegen            # build_runner build in every package depending on build_runner
dart run melos run codegen:watch
dart analyze --fatal-infos            # strict-casts / strict-inference / strict-raw-types enabled
dart run melos run test:changed       # flutter test in every package
dart run melos run lint:invariants    # mfe_lint CLI: INV-01..INV-05 over apps/ packages/ contracts/ features/ (exit 1 on violations)
dart run packages/mfe_lints/bin/mfe_lint.dart [root] [--quiet]   # same without melos
dart run melos run sandbox:checkout   # run the generated standalone checkout MFE workbench
dart run melos run sandbox:catalog    # same for the catalog MFE

# Single package / single test
cd packages/mfe_core && flutter test test/mfe_core_test.dart
cd packages/mfe_core && flutter test --plain-name "MicroBoundary"
cd packages/mfe_annotations && dart test   # pure-Dart packages (mfe_annotations, mfe_codegen, mfe_lints) use package:test
```

Codegen for a single package: `cd features/checkout_mfe && dart run build_runner build --delete-conflicting-outputs`. Generated files (`*.mfe.g.dart`, `*.sandbox.g.dart`, `*.tokens.g.dart`) are `build_to: source` and committed — regenerate them after changing annotations, generators, or token JSON; never hand-edit. Regenerate `design_tokens` first when token categories change, then every `features/*_mfe`.

## Architecture

Compile-time federated, runtime-isolated microfrontends. Dependency DAG:

- `packages/mfe_annotations` (pure Dart) — marker interfaces `MicroIntent` / `MicroResult` / `MicroEvent`, `sealed MicroResolution<R>` (`MicroCompleted` / `MicroCancelled` / `MicroFaulted`), and annotations `@MicroFrontend`, `@MicroRoute(path, transition:)`, `@PathParam`, `@QueryParam`, `MicroTransition` (`native` / `fade` / `modal` / `none`).
- `contracts/*_contract` (pure Dart, depends only on annotations) — the *only* way MFEs talk to each other: sealed intent/result hierarchies, events and route constants (`CheckoutRoutes`, `CatalogRoutes`). `checkout_contract`: `StartCheckoutIntent`, `OneClickBuyIntent`, `CartModifiedResult`, `PaymentAuthorized`. `catalog_contract`: `BrowseCatalogIntent`, `InspectProductIntent`, `CatalogBrowsedResult`, `ProductSelectedResult`, `CartUpdatedEvent`, `ReceiptGeneratedEvent` (its `receiptEnvelope` is typed `Object` to stay pure Dart; it is a `TransferableDataEnvelope`).
- `packages/mfe_core` (Flutter) —
  - `MicroContractBus`: typed `registerIntentHandler<I,R>` returning a cancellable `BusSubscription`, `dispatch<I,R>(intent, timeout:)` resolving to `MicroResolution<R>` (handler exceptions / timeouts become `MicroFaulted`; no handler → `StateError`), broadcast `on<E>()` / `fireEvent`, `MicroBusInterceptor`s (`onIntentDispatch` / `onIntentResolved` / `onEventFired`), and a `lazyHandlerResolver` hook consulted when a handler is missing.
  - `MicroScope` / `DefaultMicroScope`: typed DI (`registerSingleton` / `registerLazySingleton` / `registerFactory` / `get` / `maybeGet`), `createChildScope()` with parent fallback, LIFO async disposal. `MicroScopeProvider.of(context)` exposes the scope (and thus the bus) to route widgets; `MicroBoundary` installs it.
  - `MicroBoundary<I,R>`: traps subtree build errors in a custom `StatelessElement` (global error hooks are swapped only for the synchronous build and restored in `finally`), renders a fallback card with a `Retry` button, supports `localeOverride` and `fallbackBuilder`, disposes its scope on unmount.
  - `MicroFederationRegistry` + `MfeManifest` + `MicroRouteGuard` / `CallbackRouteGuard`: host-side lazy loading of `deferred as` MFEs — `ensureLoaded(id)` runs `loadLibrary` + `builder(childScope)` + `registerOnBus` exactly once, `onGenerateRoute` evaluates guards then delegates to the federation (or a loading route), `dispatch` loads the MFE owning an intent, and the registry installs itself as the bus `lazyHandlerResolver`.
- `packages/design_tokens` — `W3cDesignTokenBuilder` compiles `lib/tokens/default.tokens.json` (W3C DTCG `$value`/`$type`, `{primitive.*}` aliases incl. inside composite values, cycle detection) into `default.tokens.g.dart`: sealed `SurfaceToken` / `SpacingToken` / `RadiusToken` / `TypographyToken` / `ElevationToken` / `MotionToken`, `MfeDesignTokens extends ThemeExtension` (`baseline()`, `dark()` from `semantic.dark.*`, `fromRemoteJson()`, `resolve*()`, `copyWith`, `lerp`) and the `context.tokens` extension.
- `packages/mfe_codegen` — `source_gen` builders applied to dependents. `MicroModuleGenerator` analyzes `@MicroFrontend` classes and delegates emission to `MfeFederationEmitter` (pure string emitter, unit-tested without build_runner): `$<Class>Federation` as a `part` (`.mfe.g.dart`) with `registerOnBus` (calls the module's static `onRegister(bus)`), `routePatterns` / `routeTransitions`, regex path/query extraction, every route wrapped in `MicroBoundary(scope: scope.createChildScope())`, and transition-aware routes. `MicroSandboxGenerator` emits a standalone `main()` workbench (`.sandbox.g.dart`) with baseline/dark toggle, quick-launch chips per route and bus telemetry.
- `packages/mfe_concurrency` — `IsolateManager` (publicly constructible; `instance` default; `computeSha256Checksum`, `sha256HexSync`), `TransferableDataEnvelope` zero-copy payloads with cached re-reads (and web fallback), `HeadlessMicroModule extends MicroAppModule` for non-UI background MFEs.
- `packages/mfe_lints` — `MfeLinter` AST visitor (unresolved AST) enforcing INV-01..INV-05, `MfeWorkspaceScanner` / `MfeLintReport`, and the `bin/mfe_lint.dart` CLI.
- `features/checkout_mfe` — `@MicroFrontend('checkout')`; owns `StartCheckoutIntent` and `OneClickBuyIntent` handlers in `onRegister`, fires `PaymentAuthorized` when the user authorizes; `?fault=true` throws once per cart to demo `MicroBoundary` retry (`CheckoutModule.resetTransientFaults()` in tests).
- `features/catalog_mfe` — `@MicroFrontend('catalog')`; `/catalog` (fade) and `/catalog/product/:productId` (modal); resolves `CatalogRepository` via `MicroScopeProvider` DI (host override) or demo data; dispatches checkout intents over the bus and navigates via `CheckoutRoutes`.
- `features/receipt_mfe` — headless `ReceiptServiceModule extends HeadlessMicroModule`: `PaymentAuthorized` → JSON `TransferableDataEnvelope` → SHA-256 on `IsolateManager` → `ReceiptGeneratedEvent`; `drain()` awaits in-flight receipts.
- `apps/host_shell` — `buildHostRegistry(bus)` registers `MfeManifest`s for `catalog_mfe` / `checkout_mfe` (both `deferred as`), `startReceiptService(registry)` wires the headless MFE, `ShowcaseHostApp(registry:)` uses `registry.onGenerateRoute`; the dashboard shows token presets (incl. `Dark Baseline`), the catalog launcher, intent dispatch via the registry, interceptor telemetry and a "Verified Isolate Receipts" feed that re-hashes each envelope.

### Invariants (enforce on every change)

- **INV-01** `features/*_mfe` never imports another `features/*_mfe`; cross-MFE communication goes through `contracts/*` over `MicroContractBus`.
- **INV-02** `mfe_annotations` and `contracts/*` must not depend on `flutter` or `dart:ui`.
- **INV-03** Intents, results, `MicroResolution<R>`, and generated semantic tokens are `sealed` hierarchies so switches are exhaustive; contract leaf classes are `final`.
- **INV-04** Feature MFEs (including their tests and generated sandboxes) never use `Color(0x...)` / `Colors.*`; resolve visuals via `context.tokens.resolve*(...)`.
- **INV-05** Every mounted MFE route is wrapped in `MicroBoundary` (generated `handleRoute` / `onGenerateRoute`), and its child `MicroScope` is disposed on route pop while the module scope survives.

Adding a new package means registering it in the root `pubspec.yaml` `workspace:` list and giving it `resolution: workspace`.

## Testing gotchas

- Under `flutter test` fake-async, only the first deferred `loadLibrary()` per isolate completes on its own; host widget tests call `setUpAll(warmUpFederatedLibraries)` before exercising the registry.
- The host dashboard has a perpetual spinner, so `pumpAndSettle` never settles while it is the top route — pump fixed durations instead.
- Awaiting a real isolate (`compute`) from fake-async code deadlocks inside `tester.runAsync`; inject an inline `IsolateManager` subclass (see `federation_integration_test.dart`) or alternate `runAsync(delay)` with `pump()`.
- `find.widgetWithText(ElevatedButton, ...)` does not match `ElevatedButton.icon` (private subclass); use `find.text(...)`.
