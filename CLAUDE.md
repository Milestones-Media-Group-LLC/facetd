# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

`AGENTS.md` is the authoritative spec for architectural invariants (INV-01..INV-06) and milestone definitions; this file summarizes what you need to work productively. Where they disagree on file paths, trust the code (e.g. the sandbox lives at `features/checkout_mfe/lib/checkout_module.sandbox.g.dart`, not under `lib/src/`).

## Workflow protocol

- **GitHub is the source of truth for work state** (see `docs/agent-workflow.md`). Find claimable work with `gh issue list -R Milestones-Media-Group-LLC/flutter_mfe -l state:ready -l type:task`; claim via a `yaml:agent-handoff` CLAIM comment and `state:in-progress`; one `state:*` label per issue; PRs use `Closes #N`; blockers go on the issue as a BLOCKER handoff with exact analyzer/compiler output. Board: https://github.com/orgs/Milestones-Media-Group-LLC/projects/4.
- **Branches:** `integration` is the default branch and working trunk; `main` is release-only. Branch `{user}/{type}/{slug}` off `integration` (type: feature|fix|chore|refactor|docs|test|perf|ci|spike) and PR back into it; `main` accepts only `integration`, `{user}/promote/*` or `{user}/hotfix/*` (squash). Never backmerge — rebase (`gh pr update-branch <n> --rebase`). Both trunks are ruleset-protected (no force-push, linear history, required checks).
- `SAVEPOINT.yaml` is a local mirror (milestone → epic issue, verification notes); update it when a milestone changes state, but trust GitHub when they disagree. A milestone is done only once `dart analyze --fatal-infos`, `dart run melos run test:changed` and `dart run melos run lint:invariants` pass with zero errors.
- M0–M12 are complete (M8–M12 spec: `.air/plans/next-5-mfe-development-phases.plan.md`; M5–M7 specs: `agent_handoff_prompt.yaml`). M13–M16 (CI + codegen drift gate, contract versioning / INV-06, Router API deep links + restoration, observability + goldens + a11y) are specced in `.air/plans/m13-m16-mfe-development-phases.plan.md` and tracked as epics #5–#8 with task sub-issues #9–#27.

## Commands

Dart 3.9+ Pub Workspace (single root `pubspec.lock`) driven by Melos 8 scripts defined in the root `pubspec.yaml`.

```bash
dart pub get                          # bootstrap/link all workspace packages
dart run melos run codegen            # build_runner build in every package depending on build_runner
dart run melos run codegen:watch
dart run melos run codegen:check      # codegen, then exit 1 if any *.g.dart is modified/untracked (commit regenerated files first)
dart analyze --fatal-infos            # strict-casts / strict-inference / strict-raw-types enabled
dart run melos run test:changed       # flutter test in every package (golden-tagged tests excluded)
dart run melos run test:goldens       # pixel goldens (design_tokens, catalog_mfe, checkout_mfe); macOS reference images
dart run melos run test:goldens:update  # regenerate goldens after an intentional visual change (on macOS)
dart run melos run lint:invariants    # mfe_lint CLI: INV-01..INV-06 over apps/ packages/ contracts/ features/ (exit 1 on violations)
dart run packages/mfe_lints/bin/mfe_lint.dart [root] [--quiet]   # same without melos
dart run packages/mfe_lints/bin/mfe_lint.dart --update-contract-locks  # rewrite contracts/*/contract.lock.json after a deliberate contract change + version bump
dart run melos run sandbox:checkout   # run the generated standalone checkout MFE workbench
dart run melos run sandbox:catalog    # same for the catalog MFE

# Single package / single test
cd packages/mfe_core && flutter test test/mfe_core_test.dart
cd packages/mfe_core && flutter test --plain-name "MicroBoundary"
cd packages/mfe_annotations && dart test   # pure-Dart packages (mfe_annotations, mfe_codegen, mfe_lints, contracts/*) use package:test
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
  - Router API (`micro_router.dart`, `micro_page.dart`): `MicroRouteInformationParser` / `MicroRouteConfiguration` (path + query), `MicroRouterDelegate` (page stack via `registry.buildPage`, `hostPageBuilder` for host screens, `stackBuilder` for deep-link back stacks, `push` completing with the pop result), `MicroRouterConfig` for `MaterialApp.router`, and `MicroNavigation.of(context).push(location)` (router when present, else `pushNamed`; use it instead of `Navigator.pushNamed` so URLs stay in sync). Generated federations emit `buildPage` returning a transition-aware `MicroPage`. `MicroRestorableState` (State + `RestorationMixin`, id keyed by the enclosing route) is the hook for MFE state that must survive process death; the host enables it via `restorationScopeId`.
  - Observability (`micro_telemetry.dart`, `micro_fault_reporter.dart`): opt-in `MicroTraceInterceptor` (one `MicroTraceSpan` per dispatch: intent, owner MFE via `registry.ownerOfIntent`, duration, completed/cancelled/faulted/timedOut) fanned out to `MicroTelemetrySink`s (`InMemoryTelemetrySink` ring buffer with p50/p95, `DeveloperTimelineSink` for DevTools); `MicroBoundary` reports each trapped fault once (post-frame) to a `MicroFaultReporter` resolved from its scope chain as `MicroFaultReport(mfeId, route, location, error, stackTrace, retryCount)` — generated boundaries pass `mfeId` and the route pattern.
  - `MicroFederationRegistry` + `MfeManifest` + `MicroRouteGuard` / `CallbackRouteGuard`: host-side lazy loading of `deferred as` MFEs — `ensureLoaded(id)` runs `loadLibrary` + `builder(childScope)` + `registerOnBus` exactly once, `onGenerateRoute` evaluates guards then delegates to the federation (or a loading route), `dispatch` loads the MFE owning an intent, and the registry installs itself as the bus `lazyHandlerResolver`.
- `packages/design_tokens` — Material Design 3 tokens. `W3cDesignTokenBuilder` compiles `lib/tokens/default.tokens.json` (W3C DTCG `$value`/`$type`, `{primitive.*}` aliases incl. inside composite values, cycle detection) into `default.tokens.g.dart`. Color is declared as one `md3.seed` (+ `variant`, `contrastLevel`): the builder runs the MD3 dynamic color algorithm (`material_color_utilities`, identical to `ColorScheme.fromSeed`) and emits every MD3 role for light (`baseline()`) and dark (`dark()`); explicit `semantic.(dark.)color.<role>` tokens pin individual roles. Other categories follow MD3: 15-style type scale (`typographyDisplayLarge`…`typographyLabelSmall`), `shape*` corner scale, `elevationLevel0–5`, `motion*` durations, `easing*` cubic curves, plus `spacing*` on the 4dp grid. Generated: sealed `ColorToken` / `SpacingToken` / `ShapeToken` / `TypographyToken` / `ElevationToken` / `MotionToken` / `EasingToken` (value equality), `MfeDesignTokens extends ThemeExtension` with `fromSeed(seed, brightness:, variant:)`, `fromRemoteJson()` (`seed`/`brightness`/`variant` + per-token overrides; an overridden role without its `on*` role gets a contrasting one), `resolve*()`, `toColorScheme()` / `toTextTheme()` / `toThemeData()` (hosts build their `ThemeData` from tokens), `copyWith`, `lerp`, and the `context.tokens` extension. Use MD3 roles semantically: text on `colorSurface*` is `colorOnSurface` / `colorOnSurfaceVariant`, on `colorPrimary` it is `colorOnPrimary`; borders `colorOutline` (interactive) / `colorOutlineVariant` (decorative).
- `packages/mfe_codegen` — `source_gen` builders applied to dependents. `MicroModuleGenerator` analyzes `@MicroFrontend` classes and delegates emission to `MfeFederationEmitter` (pure string emitter, unit-tested without build_runner): `$<Class>Federation` as a `part` (`.mfe.g.dart`) with `registerOnBus` (calls the module's static `onRegister(bus)`), `routePatterns` / `routeTransitions`, regex path/query extraction, every route wrapped in `MicroBoundary(scope: scope.createChildScope())`, and transition-aware routes. `MicroSandboxGenerator` emits a standalone `main()` workbench (`.sandbox.g.dart`) with baseline/dark toggle, quick-launch chips per route and bus telemetry.
- `packages/mfe_concurrency` — `IsolateManager` (publicly constructible; `instance` default; `computeSha256Checksum`, `sha256HexSync`), `TransferableDataEnvelope` zero-copy payloads with cached re-reads (and web fallback), `HeadlessMicroModule extends MicroAppModule` for non-UI background MFEs.
- `packages/mfe_lints` — `MfeLinter` AST visitor (unresolved AST) enforcing INV-01..INV-05, `ContractSurface` / `ContractDiff` for INV-06, `MfeWorkspaceScanner` / `MfeLintReport`, and the `bin/mfe_lint.dart` CLI.
- `features/checkout_mfe` — `@MicroFrontend('checkout')`; owns `StartCheckoutIntent` and `OneClickBuyIntent` handlers in `onRegister`, fires `PaymentAuthorized` when the user authorizes; `?fault=true` throws once per cart to demo `MicroBoundary` retry (`CheckoutModule.resetTransientFaults()` in tests).
- `features/catalog_mfe` — `@MicroFrontend('catalog')`; `/catalog` (fade) and `/catalog/product/:productId` (modal); resolves `CatalogRepository` via `MicroScopeProvider` DI (host override) or demo data; dispatches checkout intents over the bus and navigates via `CheckoutRoutes`.
- `features/receipt_mfe` — headless `ReceiptServiceModule extends HeadlessMicroModule`: `PaymentAuthorized` → JSON `TransferableDataEnvelope` → SHA-256 on `IsolateManager` → `ReceiptGeneratedEvent`; `drain()` awaits in-flight receipts.
- `apps/host_shell` — `buildHostRegistry(bus)` registers `MfeManifest`s for `catalog_mfe` / `checkout_mfe` (both `deferred as`), `startReceiptService(registry)` wires the headless MFE, `ShowcaseHostApp(registry:, initialRoute:)` runs on `MaterialApp.router` with `hostStackFor` (dashboard → catalog → product) and keeps the legacy `onGenerateRoute` navigator behind `useRouter: false`; `buildHostRegistry` also installs tracing and registers `InMemoryTelemetrySink` / `InMemoryFaultReporter` on `registry.rootScope`; the dashboard shows token presets (incl. `Dark Baseline`), the catalog launcher, intent dispatch via the registry, a span-driven telemetry log with p50/p95 dispatch latency and a fault-report feed, and a "Verified Isolate Receipts" feed that re-hashes each envelope.

### Invariants (enforce on every change)

- **INV-01** `features/*_mfe` never imports another `features/*_mfe`; cross-MFE communication goes through `contracts/*` over `MicroContractBus`.
- **INV-02** `mfe_annotations` and `contracts/*` must not depend on `flutter` or `dart:ui`.
- **INV-03** Intents, results, `MicroResolution<R>`, and generated semantic tokens are `sealed` hierarchies so switches are exhaustive; contract leaf classes are `final`.
- **INV-04** Feature MFEs (including their tests and generated sandboxes) never use `Color(0x...)` / `Colors.*`; resolve visuals via `context.tokens.resolve*(...)`.
- **INV-05** Every mounted MFE route is wrapped in `MicroBoundary` (generated `handleRoute` / `onGenerateRoute`), and its child `MicroScope` is disposed on route pop while the module scope survives.
- **INV-06** Each `contracts/*` library carries `@MicroContract(name, version:)` (mirrored by a `*ContractVersion` const) and a committed `contract.lock.json`. Breaking surface changes (removed/renamed leaf, changed or new required constructor param, new sealed case, removed/changed route constant) need a major bump; additive ones need a minor bump (warning). MFEs declare `@MicroFrontend(requires: {'checkout': '^1.0.0'})`; `MicroFederationRegistry(providedContracts:)` refuses to load an MFE whose `MfeManifest.requires` / `loadedRequires` (the generated `contractRequirements`) are unsatisfied and shows an incompatibility page instead.

Adding a new package means registering it in the root `pubspec.yaml` `workspace:` list and giving it `resolution: workspace`.

## Testing gotchas

- Under `flutter test` fake-async, only the first deferred `loadLibrary()` per isolate completes on its own; host widget tests call `setUpAll(warmUpFederatedLibraries)` before exercising the registry.
- The host dashboard has a perpetual spinner, so `pumpAndSettle` never settles while it is the top route — pump fixed durations instead.
- Awaiting a real isolate (`compute`) from fake-async code deadlocks inside `tester.runAsync`; inject an inline `IsolateManager` subclass (see `federation_integration_test.dart`) or alternate `runAsync(delay)` with `pump()`.
- Golden tests are `@Tags(['golden'])` files under `test/goldens/`; call `setUpAll(loadGoldenFonts)` and use `tokenTheme` / `goldenThemes` from `package:design_tokens/testing.dart` (bundled Roboto in `packages/design_tokens/test_fonts`, MaterialIcons from `FLUTTER_ROOT`). CI runs them only on macOS (`.github/workflows/goldens.yaml`).
- After switching theme presets in a widget test, pump several frames: each `ButtonStyleButton` runs its own `AnimatedTheme` that only starts once the app theme animation has finished.
- `find.widgetWithText(ElevatedButton, ...)` does not match `ElevatedButton.icon` (private subclass); use `find.text(...)`.
