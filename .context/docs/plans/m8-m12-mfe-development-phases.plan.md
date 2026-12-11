### 1. Goal

Deliver the next five evolutionary milestones (M8–M12) of the `flutter_mfe` workspace by hardening the core runtime (`MicroScope` DI, `MicroContractBus` interceptors/timeouts, subtree-isolated `MicroBoundary` with retry), expanding the W3C DTCG token compiler (typography, elevation, motion, dark mode), introducing a deferred `MicroFederationRegistry` with `MicroTransition` route codegen, shipping an executable `mfe_lint` CLI enforcing all five architectural invariants (`INV-01`–`INV-05`), and proving end-to-end multi-MFE federation with a new `catalog_mfe` UI module and a headless isolate-backed `receipt_mfe` service.

---

### 2. Approach

The roadmap is structured as five sequential, independently verifiable milestones (M8 through M12) tracked in `SAVEPOINT.yaml` that build bottom-up along the monorepo dependency DAG. First, we harden the foundational runtime in `mfe_core` (M8) and expand the W3C token compiler in `design_tokens` (M9), then upgrade `mfe_codegen` and federated routing (M10) alongside an executable AST linter CLI in `mfe_lints` (M11), culminating in a multi-MFE commerce workflow across `catalog_mfe`, `checkout_mfe`, `receipt_mfe`, and `host_shell` (M12). This layered approach ensures every new domain MFE immediately benefits from compile-time lint gates, transition-aware route codegen, child-scoped DI, and full design token coverage without breaking existing M0–M7 tests.

```mermaid
graph TD
  Host[apps/host_shell] --> Reg[MicroFederationRegistry in mfe_core]
  Reg -->|deferred loadLibrary + RouteGuard| CatFed[$CatalogModuleFederation]
  Reg -->|deferred loadLibrary + RouteGuard| ChkFed[$CheckoutModuleFederation]
  CatFed -->|StartCheckoutIntent / OneClickBuyIntent| Bus[MicroContractBus + Interceptors]
  Bus --> ChkFed
  ChkFed -->|PaymentAuthorized Event| Bus
  Bus --> Rec[features/receipt_mfe HeadlessMicroModule]
  Rec -->|TransferableDataEnvelope + Isolate SHA-256| Bus
  Bus -->|ReceiptGeneratedEvent| Host
```

---

### 3. File Changes

| Action | File / Target Location | Responsibility & Planned Changes |
|---|---|---|
| **Modify** | `micro_scope.dart` | Extend `MicroScope` and `DefaultMicroScope` (lines 6–46) with typed DI (`registerSingleton<T>`, `registerLazySingleton<T>`, `registerFactory<T>`, `get<T>`, `maybeGet<T>`) and hierarchical `createChildScope()` with parent fallback lookup and LIFO disposal. |
| **Modify** | `micro_contract_bus.dart` | Update `MicroContractBus` (lines 9–55) to return a disposable `BusSubscription` from `registerIntentHandler`, add `MicroBusInterceptor` hooks, support `Duration? timeout` in `dispatch<I, R>()`, and catch uncaught handler exceptions into `MicroFaulted<R>`. |
| **Modify** | `micro_boundary.dart` | Replace global `ErrorWidget.builder` mutation in `_ErrorBoundaryState` (lines 118–143) with subtree-isolated `_FaultIsolatingElement extends StatelessElement`, add `Localizations.override` support, and add a retry button that resets error state and remounts the child subtree. |
| **Create** | `packages/mfe_core/lib/src/micro_federation_registry.dart` in `mfe_core` | Implement `MfeManifest`, `MicroRouteGuard`, and `MicroFederationRegistry` for lazy deferred module loading, one-time `registerOnBus` initialization, guard evaluation, and unified `onGenerateRoute`. |
| **Modify** | `mfe_core.dart` | Export `src/micro_federation_registry.dart` from the core barrel file. |
| **Modify** | `mfe_core_test.dart` | Add tests for child scope DI resolution, bus interceptors, dispatch timeouts, handler unregistration, `MicroBoundary` retry recovery, and `MicroFederationRegistry` deferred route resolution. |
| **Modify** | `default.tokens.json` | Add primitive and semantic W3C DTCG tokens for `typography` (`headingLg`, `headingMd`, `bodyMd`, `caption`), `elevation` (`none`, `low`, `medium`, `high`), `motion` (`fast`, `normal`, `slow`), and dark mode surface token aliases. |
| **Modify** | `builder.dart` | Update `W3cDesignTokenBuilder` (lines 83–349) to generate `TypographyToken`, `ElevationToken`, and `MotionToken` sealed classes, `MfeDesignTokens.dark()` factory, and `resolveTypography` / `resolveElevation` / `resolveMotion` methods. |
| **Modify** | `default.tokens.g.dart` | Regenerate design token artifact via `build_runner`. |
| **Modify** | `design_tokens_test.dart` | Add unit tests for `TypographyToken`, `ElevationToken`, `MotionToken`, `MfeDesignTokens.dark()`, and `lerp()` transitions across all token categories. |
| **Modify** | `mfe_module_generator.dart` | Update `MicroModuleGenerator` (lines 164–220) to wrap each mounted route in `scope.createChildScope()` and emit transition-aware `Route<dynamic>` implementations matching `MicroTransition` (`native`, `fade`, `modal`, `none`). |
| **Modify** | `mfe_sandbox_generator.dart` | Update `MicroSandboxGenerator` (lines 108–160) to use `MfeDesignTokens.dark()` in dark mode and expose quick route-selector chips for all `@MicroRoute` methods on the module. |
| **Modify** | `mfe_codegen_test.dart` | Add codegen tests asserting `MicroTransition.fade`, `MicroTransition.modal`, `MicroTransition.none` output and `scope.createChildScope()` emission. |
| **Modify** | `lint_rules.dart` | Fix `INV-01` package prefix detection (lines 63–74) so any `package:*_mfe/...` import is caught regardless of filename; add `INV-03` (`sealed` modifier check on `MicroIntent`/`MicroResult` base classes in `contracts/`) and `INV-05` (`MicroBoundary` enforcement in generated/manual route builders). |
| **Create** | `packages/mfe_lints/bin/mfe_lint.dart` in `mfe_lints` | Executable CLI runner scanning `apps/`, `packages/`, `contracts/`, and `features/` and returning exit code `0` (clean) or `1` (violations found). |
| **Modify** | `pubspec.yaml` | Register `executables: mfe_lint: mfe_lint` in `packages/mfe_lints`. |
| **Modify** | `mfe_lints_test.dart` | Add unit tests for `INV-01` non-`_mfe.dart` file imports, `INV-03` unsealed contracts, `INV-05` boundary checks, and workspace-wide zero-violation scan. |
| **Create** | `contracts/catalog_contract/pubspec.yaml` & `contracts/catalog_contract/lib/catalog_contract.dart` in `contracts` | Pure Dart contract package (`INV-02`, `INV-03`) defining sealed `CatalogIntent` (`BrowseCatalogIntent`, `QuickPurchaseIntent`), `CatalogResult` (`ProductSelectedResult`), and `MicroEvent`s (`CartUpdatedEvent`, `ReceiptGeneratedEvent`). |
| **Create** | `features/catalog_mfe/pubspec.yaml`, `features/catalog_mfe/lib/catalog_module.dart`, & `features/catalog_mfe/test/catalog_module_test.dart` in `features` | `@MicroFrontend('catalog')` UI feature module with `@MicroRoute('/catalog', transition: MicroTransition.fade)` and `@MicroRoute('/catalog/item/:sku', transition: MicroTransition.modal)`, projecting state onto `MfeDesignTokens` and dispatching `StartCheckoutIntent` / `OneClickBuyIntent` over `MicroContractBus`. |
| **Create** | `features/receipt_mfe/pubspec.yaml`, `features/receipt_mfe/lib/receipt_module.dart`, & `features/receipt_mfe/test/receipt_module_test.dart` in `features` | Headless MFE (`ReceiptServiceModule extends HeadlessMicroModule`) subscribing to `PaymentAuthorized`, packaging JSON receipt data into `TransferableDataEnvelope`, computing SHA-256 integrity digests on a background isolate via `IsolateManager`, and firing `ReceiptGeneratedEvent`. |
| **Modify** | `checkout_module.dart` | Adopt generated `TypographyToken` and `ElevationToken` in `CheckoutModule` and register `StartCheckoutIntent` directly inside `CheckoutModule.onRegister` so the host shell no longer duplicates checkout business logic. |
| **Modify** | `main.dart` & `pubspec.yaml` | Replace hardcoded `/checkout` route branching (lines 121–142) with `MicroFederationRegistry`, wire deferred loading of `catalog_mfe` and `checkout_mfe`, initialize `ReceiptServiceModule`, and display live receipt SHA-256 verification telemetry in `ShowcaseDashboard`. |
| **Modify** | `federation_integration_test.dart` | Add end-to-end integration tests verifying `CatalogMfe` -> `CheckoutMfe` -> `ReceiptServiceModule` isolate pipeline, `MicroBoundary` retry recovery, and route guard interception. |
| **Modify** | `pubspec.yaml` & `SAVEPOINT.yaml` | Register `contracts/catalog_contract`, `features/catalog_mfe`, and `features/receipt_mfe` in root `workspace:`, add `lint:invariants` and `sandbox:catalog` Melos scripts, and track milestones M8–M12 in `SAVEPOINT.yaml`. |

---

### 4. Implementation Steps

#### Phase 1 (Milestone M8): Runtime Engine Hardening — Typed `MicroScope` DI, Bus Interceptors & Subtree-Isolated `MicroBoundary`
1. **Extend `MicroScope` with Typed Dependency Injection & Child Scopes**:
   - In `micro_scope.dart` (lines 6–46), add `void registerSingleton<T extends Object>(T instance, {FutureOr<void> Function(T)? dispose})`, `void registerLazySingleton<T extends Object>(T Function() factory, {FutureOr<void> Function(T)? dispose})`, `void registerFactory<T extends Object>(T Function() factory)`, `T get<T extends Object>()`, `T? maybeGet<T extends Object>()`, and `MicroScope createChildScope()`.
   - Ensure `DefaultMicroScope` resolves missing types from its optional `_parent` scope and automatically registers singleton `dispose` callbacks into `_disposers` for LIFO teardown.
2. **Add Interceptors, Timeouts, Fault Wrapping & Unregistration to `MicroContractBus`**:
   - In `micro_contract_bus.dart` (lines 9–55), define `abstract class MicroBusInterceptor` with `onIntentDispatch(MicroIntent intent)`, `onIntentResolved(MicroIntent intent, MicroResolution<MicroResult> resolution, Duration elapsed)`, and `onEventFired(MicroEvent event)`.
   - Change `registerIntentHandler<I, R>` to return a `BusSubscription` with a `cancel()` method that removes the handler for `I`.
   - Update `dispatch<I, R>(I intent, {Duration? timeout})` to wrap handler execution in `try / catch`, converting uncaught exceptions or `TimeoutException` into `MicroFaulted<R>(error, stackTrace)` while preserving `StateError` when no handler is registered.
3. **Upgrade `MicroBoundary` with `_FaultIsolatingElement` & Retry Recovery**:
   - In `micro_boundary.dart` (lines 8–149), replace `_ErrorBoundary` / `_ErrorBoundaryState` with a `StatelessWidget` backed by `_FaultIsolatingElement extends StatelessElement` overriding `performRebuild()` to catch synchronous build exceptions within the subtree without mutating global `ErrorWidget.builder`.
   - Add an optional `Locale? localeOverride` parameter wrapped via `Localizations.override` and a `Retry` `ElevatedButton` on the default fallback card that resets `_hasError = false` in `_MicroBoundaryState`.
4. **Verify Phase 1**:
   - Expand `mfe_core_test.dart` and update `SAVEPOINT.yaml` for `M8`.

#### Phase 2 (Milestone M9): Expanded W3C DTCG Design Token System — Typography, Elevation, Motion & Dark Mode
1. **Expand W3C Token Definitions**:
   - In `default.tokens.json`, add `primitive.fontSize`, `primitive.fontWeight`, `primitive.elevation`, `primitive.duration`, and dark palette primitives under `primitive.color`, then map them under `semantic.typography` (`headingLg`, `headingMd`, `bodyMd`, `caption`), `semantic.elevation` (`none`, `low`, `medium`, `high`), `semantic.motion` (`fast`, `normal`, `slow`), and `semantic.dark.surface.*`.
2. **Extend `W3cDesignTokenBuilder` Code Generation**:
   - In `builder.dart` (lines 83–349), emit `sealed class TypographyToken` (`final TextStyle style`), `sealed class ElevationToken` (`final double value`), and `sealed class MotionToken` (`final Duration duration`) with `final class` variants (`INV-03`).
   - Emit `factory MfeDesignTokens.dark()` using the `semantic.dark.*` aliases, add `resolveTypography(TypographyToken)`, `resolveElevation(ElevationToken)`, and `resolveMotion(MotionToken)` with exhaustive `switch` expressions, and include the new fields in `copyWith()`, `lerp()`, and `fromRemoteJson()`.
3. **Regenerate & Test Tokens**:
   - Run `build_runner` to update `default.tokens.g.dart`, add unit tests in `design_tokens_test.dart`, and mark `M9` complete in `SAVEPOINT.yaml`.

#### Phase 3 (Milestone M10): Federated Router Registry, Route Guards & `MicroTransition` Codegen
1. **Implement `MicroFederationRegistry` & `MicroRouteGuard`**:
   - Create `packages/mfe_core/lib/src/micro_federation_registry.dart` inside `mfe_core` and export it in `mfe_core.dart`.
   - Provide `MfeManifest` (`String id`, `List<String> routePrefixes`, `Future<void> Function() loadLibrary`, `MicroAppModule Function(MicroScope) builder`, `List<MicroRouteGuard> guards`), `registerManifest(MfeManifest)`, `Future<void> ensureLoaded(String mfeId)`, and `Route<dynamic>? onGenerateRoute(RouteSettings settings)` which loads the deferred bundle on demand, executes `registerOnBus(bus)` once, evaluates guards, and delegates to the generated federation's `onGenerateRoute`.
2. **Generate Transition-Aware Routes & Per-Route Child Scopes**:
   - In `mfe_module_generator.dart` (lines 181–220), pass `scope: scope.createChildScope()` into `MicroBoundary` so popping a route only disposes route-level resources instead of the module scope.
   - Use `route.transitionIndex` (line 67) in `onGenerateRoute` to emit `MaterialPageRoute` (`0: native`), `PageRouteBuilder` with `FadeTransition` (`1: fade`), `PageRouteBuilder` with bottom-up `SlideTransition` and `fullscreenDialog: true` (`2: modal`), and `PageRouteBuilder` with `Duration.zero` (`3: none`).
3. **Enhance Sandbox Generator & Tests**:
   - Update `mfe_sandbox_generator.dart` (lines 109–125) to switch between `MfeDesignTokens.baseline()` and `MfeDesignTokens.dark()` and render quick-launch route buttons for every `@MicroRoute` in `routePatterns`.
   - Add tests in `mfe_codegen_test.dart` and update `SAVEPOINT.yaml` for `M10`.

#### Phase 4 (Milestone M11): Executable Architectural Linter CLI & Full Invariant Coverage (INV-01 to INV-05)
1. **Complete AST Rules for INV-01, INV-03, and INV-05**:
   - In `lint_rules.dart` (lines 61–74), update `visitImportDirective` so any `package:<pkg>/...` import where `<pkg>` ends with `_mfe` (and differs from the enclosing feature package) triggers `INV-01`, regardless of the imported file's basename.
   - Add `visitClassDeclaration` to enforce `INV-03`: in `contracts/*_contract`, any class directly implementing `MicroIntent` or `MicroResult` must be `sealed` or `final`, and any class extending a sealed contract base class must be `final` or `sealed`.
   - Add `INV-05` enforcement in `features/*_mfe/*.mfe.g.dart` (or custom route definitions): any `handleRoute` / `onGenerateRoute` implementation must instantiate `MicroBoundary`.
2. **Build `bin/mfe_lint.dart` CLI & Melos Integration**:
   - Create `packages/mfe_lints/bin/mfe_lint.dart` inside `mfe_lints` to recursively analyze all `.dart` files under `apps/`, `packages/`, `contracts/`, and `features/`, print a summary table of files scanned and violations per invariant (`INV-01`–`INV-05`), and exit with code `1` if any violations exist.
   - Register `lint:invariants` in `pubspec.yaml` and expand `mfe_lints_test.dart`.

#### Phase 5 (Milestone M12): Multi-MFE Federation Showcase — Catalog MFE, Headless Receipt MFE & Host Orchestration
1. **Create `contracts/catalog_contract`**:
   - Create `contracts/catalog_contract/pubspec.yaml` and `contracts/catalog_contract/lib/catalog_contract.dart` inside `contracts` with pure Dart (`INV-02`, `INV-03`) sealed `CatalogIntent` (`BrowseCatalogIntent`, `InspectProductIntent`), sealed `CatalogResult` (`ProductSelectedResult`), and `MicroEvent`s (`CartUpdatedEvent`, `ReceiptGeneratedEvent` carrying `transactionId`, `sha256Digest`, and `TransferableDataEnvelope`).
2. **Create `features/catalog_mfe`**:
   - Create `features/catalog_mfe/pubspec.yaml`, `features/catalog_mfe/lib/catalog_module.dart`, and `features/catalog_mfe/test/catalog_module_test.dart` inside `features` depending only on `mfe_core`, `mfe_annotations`, `design_tokens`, `catalog_contract`, and `checkout_contract` (`INV-01`).
   - Annotate `CatalogModule` with `@MicroFrontend('catalog')`, define `@MicroRoute('/catalog', transition: MicroTransition.fade)` and `@MicroRoute('/catalog/product/:productId', transition: MicroTransition.modal)`, style exclusively with `context.tokens` (`INV-04`), and trigger `OneClickBuyIntent` or navigate to `/checkout/:cartId` via the bus.
3. **Create `features/receipt_mfe` Headless Service**:
   - Create `features/receipt_mfe/pubspec.yaml`, `features/receipt_mfe/lib/receipt_module.dart`, and `features/receipt_mfe/test/receipt_module_test.dart` inside `features` implementing `ReceiptServiceModule extends HeadlessMicroModule`.
   - On `registerOnBus`, subscribe to `PaymentAuthorized` events from `checkout_contract`, package the receipt payload in a `TransferableDataEnvelope.fromMap(...)`, compute its SHA-256 digest in a background isolate via `runInBackground` / `isolateManager.computeSha256Checksum`, and broadcast `ReceiptGeneratedEvent` onto `MicroContractBus`.
4. **Orchestrate Multi-MFE Flow in `apps/host_shell`**:
   - Update `checkout_module.dart` to register `StartCheckoutIntent` in `CheckoutModule.onRegister` and use `TypographyToken` / `ElevationToken`.
   - Update `main.dart` to configure `MicroFederationRegistry` with deferred loaders for `catalog_mfe` and `checkout_mfe`, initialize `ReceiptServiceModule`, add a "Browse Product Catalog MFE" launcher card and a live "Verified Isolate Receipts" feed in `ShowcaseDashboard`, and add end-to-end tests in `federation_integration_test.dart`.

---

### 5. Acceptance Criteria

1. **M8 Runtime DI, Bus & Boundary (`packages/mfe_core`)**:
   - `DefaultMicroScope` resolves `registerSingleton`, `registerLazySingleton`, and `registerFactory` bindings, falls back to parent scope in `createChildScope()`, and disposes child singletons in LIFO order without disposing parent singletons.
   - `MicroContractBus.dispatch` with `timeout: Duration(milliseconds: 50)` returns `MicroFaulted<R>` containing a `TimeoutException` within `< 100ms` when a handler stalls, and `BusSubscription.cancel()` cleanly removes the handler.
   - `MicroBoundary` catches synchronous subtree build exceptions via `_FaultIsolatingElement` without mutating global `ErrorWidget.builder`, and tapping `Retry` on the error card re-renders the child widget when the fault condition is cleared.
2. **M9 Expanded W3C Design Tokens (`packages/design_tokens`)**:
   - Running `build_runner` on `default.tokens.json` emits exhaustive `sealed class` hierarchies for `SurfaceToken`, `SpacingToken`, `RadiusToken`, `TypographyToken`, `ElevationToken`, and `MotionToken`.
   - `MfeDesignTokens.dark()` and `MfeDesignTokens.baseline()` interpolate smoothly via `lerp()` at `t = 0.5` with zero analyzer warnings.
3. **M10 Federated Router Registry & Transitions (`packages/mfe_codegen` & `packages/mfe_core`)**:
   - `MicroModuleGenerator` emits transition-specific routes (`MaterialPageRoute` for `native`, `FadeTransition` for `fade`, modal slide `PageRouteBuilder` for `modal`, `Duration.zero` for `none`) and passes `scope.createChildScope()` to each `MicroBoundary`.
   - `MicroFederationRegistry` lazy-loads deferred MFE libraries on first route match, invokes `registerOnBus` exactly once per MFE ID, and blocks navigation when a `MicroRouteGuard` returns `false`.
4. **M11 Executable Architectural Linter (`packages/mfe_lints`)**:
   - `MfeLinter.analyzeSource` detects `INV-01` (any cross-`*_mfe` package import), `INV-02` (`package:flutter` or `dart:ui` in `contracts/`), `INV-03` (unsealed `MicroIntent`/`MicroResult` classes in `contracts/`), `INV-04` (raw `Color(...)`/`Colors.*` in `features/`), and `INV-05` (missing `MicroBoundary` in route handlers).
   - Executing `dart run packages/mfe_lints/bin/mfe_lint.dart` across the entire workspace scans 100% of workspace `.dart` files in `< 2s` and exits with code `0`.
5. **M12 Multi-MFE Commerce & Headless Isolate Pipeline (`catalog_mfe`, `receipt_mfe`, `host_shell`)**:
   - `CatalogModule` mounts at `/catalog` (`fade` transition) and `/catalog/product/:productId` (`modal` transition) with zero imports of `checkout_mfe` (`INV-01`) and zero raw `Color` literals (`INV-04`).
   - Completing a purchase in `CatalogModule` or `CheckoutModule` fires `PaymentAuthorized`, triggering `ReceiptServiceModule` to compute a 64-char hex SHA-256 receipt digest on a background isolate and emit `ReceiptGeneratedEvent` displayed in `ShowcaseDashboard`.
   - All workspace packages pass `dart analyze --fatal-infos` with `0` issues and `flutter test` with 100% pass rate.

---

### 6. Verification Steps

```bash
# 1. Resolve workspace dependencies across all 12 packages (existing 9 + catalog_contract, catalog_mfe, receipt_mfe)
dart pub get

# 2. Regenerate design tokens (.tokens.g.dart) and MFE federation/sandbox files (.mfe.g.dart, .sandbox.g.dart)
dart run melos run codegen

# 3. Execute architectural invariant linter CLI (INV-01 through INV-05)
dart run packages/mfe_lints/bin/mfe_lint.dart

# 4. Run strict static analysis across the entire Pub Workspace
dart analyze --fatal-infos

# 5. Run all unit, widget, codegen, concurrency, and multi-MFE integration tests
flutter test
```

- **Edge Cases to Verify in Tests**:
  - Popping a route wrapped in `MicroBoundary` disposes only its child `MicroScope`, leaving the MFE's bus handlers active for subsequent navigations.
  - Dispatching an intent whose handler throws an asynchronous exception resolves to `MicroFaulted<R>` and triggers `MicroBusInterceptor.onIntentResolved` rather than crashing the caller.
  - Attempting to import `package:checkout_mfe/checkout_module.dart` inside `features/catalog_mfe` immediately fails `mfe_lint` with `INV-01`.
  - Materializing a `TransferableDataEnvelope` inside `ReceiptServiceModule` and reading it multiple times in `ShowcaseDashboard` returns the cached `Uint8List` without throwing a double-materialize error.

---

### 7. Risks & Mitigations

- **Risk 1: Disposing shared `MicroScope` on route pop breaks subsequent MFE route mounts**
  - *Context*: Currently in `mfe_module_generator.dart` (lines 181–185), the generated federation passes its single `this.scope` directly into every `MicroBoundary`, which calls `widget.scope.dispose()` when the route pops (`micro_boundary.dart`, lines 41–45).
  - *Mitigation*: Introduce `scope.createChildScope()` in M8 and update `MicroModuleGenerator` in M10 to pass `scope: scope.createChildScope()` per route mount so route teardown only disposes the route's child scope.
- **Risk 2: Subtree error trapping in Flutter widget tests vs. custom `StatelessElement`**
  - *Context*: Flutter's `TestWidgetsFlutterBinding` intercepts `FlutterError.reportError` during `pumpWidget` and fails tests if unhandled exceptions escape `Element.rebuild`.
  - *Mitigation*: In `_FaultIsolatingElement.performRebuild()`, wrap `super.performRebuild()` in a `try / catch` block that captures the exception and stack trace directly and notifies `_MicroBoundaryState._handleError` without calling `FlutterError.reportError`, ensuring clean containment in both production and `flutter test`.
- **Risk 3: Breaking existing generated `.tokens.g.dart` and `.mfe.g.dart` consumers during M9/M10**
  - *Context*: Adding required constructor fields (`typography*`, `elevation*`, `motion*`) to `MfeDesignTokens` requires regenerating `default.tokens.g.dart` before analyzing dependent packages.
  - *Mitigation*: Execute `dart run build_runner build --delete-conflicting-outputs` in `packages/design_tokens` immediately in M9 and across `features/*_mfe` in M10/M12 as part of each milestone's verification gate.