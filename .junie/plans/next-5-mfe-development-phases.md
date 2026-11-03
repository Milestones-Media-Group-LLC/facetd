---
sessionId: session-261101-231910-105g
---

# Requirements

### Overview & Goals

With foundation milestones `M0` through `M7` completed in [SAVEPOINT.yaml](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/SAVEPOINT.yaml?type=file&root=%252F), this plan outlines the next **five development phases (Milestones M8–M12)** for the [flutter_mfe](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe?type=folder&root=%252F) workspace. The goal is to mature the compile-time federated, runtime-isolated Microfrontend platform by hardening the core runtime (`MicroScope` DI, `MicroContractBus` middleware/timeouts, true `StatelessElement` fault isolation with retry), expanding the W3C DTCG design token compiler (typography, elevation, motion, dark mode), adding a lazy `MicroFederationRegistry` and transition-aware codegen, shipping an executable `mfe_lint` CLI covering all five invariants (`INV-01`–`INV-05`), and validating multi-MFE federation with a new UI `catalog_mfe` and a headless isolate-backed `receipt_mfe`.

### Scope

#### In Scope
- **Phase 1 (M8 — Core Runtime Hardening)**: Typed dependency injection and child scopes in `MicroScope`, interceptors/timeouts/unregistration in `MicroContractBus`, and `_FaultIsolatingElement extends StatelessElement` with retry recovery and `Localizations.override` in `MicroBoundary`.
- **Phase 2 (M9 — Expanded W3C Design Tokens)**: `TypographyToken`, `ElevationToken`, and `MotionToken` sealed classes, `MfeDesignTokens.dark()` factory, and full `lerp()` / `fromRemoteJson()` support in [design_tokens](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/design_tokens?type=folder&root=%252F).
- **Phase 3 (M10 — Federated Router Registry & Transitions)**: `MicroFederationRegistry` and `MicroRouteGuard` in [mfe_core](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core?type=folder&root=%252F), plus `MicroTransition` (`native`, `fade`, `modal`, `none`) code generation and per-route child scopes in [mfe_codegen](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_codegen?type=folder&root=%252F).
- **Phase 4 (M11 — Executable Invariant Linter)**: Standalone `bin/mfe_lint.dart` CLI, Melos integration, fixed `INV-01` package detection, and new AST rules for `INV-03` (sealed contract unions) and `INV-05` (`MicroBoundary` wrapping) in [mfe_lints](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_lints?type=folder&root=%252F).
- **Phase 5 (M12 — Multi-MFE Federation Showcase)**: New `contracts/catalog_contract`, UI `features/catalog_mfe`, headless `features/receipt_mfe` (`HeadlessMicroModule` + `TransferableDataEnvelope` + `IsolateManager`), and full orchestration in [host_shell](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/apps/host_shell?type=folder&root=%252F).

#### Out of Scope
- External third-party router packages (e.g., `go_router`, `auto_route`) or external DI frameworks (e.g., `get_it`, `riverpod`) so `mfe_core` remains zero-dependency outside Flutter and `mfe_annotations`.
- Remote dynamic code execution (violating iOS App Store / Flutter AOT constraints); federation remains compile-time federated with deferred loading.

### User Stories
- **As a Feature MFE Author**, I want a per-route child `MicroScope` with typed `registerSingleton` / `get<T>()` and transition-aware `@MicroRoute` codegen so my MFE controllers are deterministically disposed on route pop without destroying module-wide state.
- **As a Design Systems Engineer**, I want W3C DTCG typography, elevation, motion, and dark mode tokens compiled into `sealed class` hierarchies so MFEs can style text, shadows, animations, and dark themes without raw literals (`INV-04`).
- **As a Platform Architect**, I want an executable `mfe_lint` CLI gate enforcing `INV-01` through `INV-05` and a `MicroFederationRegistry` managing deferred module loading so cross-MFE isolation is guaranteed in CI.
- **As a Host Shell Integrator**, I want `CatalogMfe`, `CheckoutMfe`, and headless `ReceiptServiceModule` to communicate strictly over `MicroContractBus` and background isolates so a full commerce and cryptographic receipt workflow executes at 60fps.

### Functional Requirements
1. **Hierarchical Scoped DI & Safe Bus Dispatch (M8)**:
   - `MicroScope` must support `registerSingleton<T>`, `registerLazySingleton<T>`, `registerFactory<T>`, `get<T>()`, `maybeGet<T>()`, and `createChildScope()`.
   - `MicroContractBus` must return a cancellable `BusSubscription` from `registerIntentHandler`, invoke registered `MicroBusInterceptor`s, and resolve timed-out or throwing handlers as `MicroFaulted<R>`.
   - `MicroBoundary` must isolate build faults inside `_FaultIsolatingElement extends StatelessElement` without mutating global `ErrorWidget.builder` and provide an interactive retry button.
2. **Extended W3C Token Compiler (M9)**:
   - `W3cDesignTokenBuilder` must emit `TypographyToken`, `ElevationToken`, and `MotionToken` sealed hierarchies and `MfeDesignTokens.dark()`.
3. **Federated Routing & Codegen Transitions (M10)**:
   - `MicroModuleGenerator` must emit transition-specific routes for `MicroTransition.native`, `MicroTransition.fade`, `MicroTransition.modal`, and `MicroTransition.none`, wrapping each route in `scope.createChildScope()`.
   - `MicroFederationRegistry` must lazily load deferred MFE libraries, invoke `registerOnBus` once per module, and enforce `MicroRouteGuard`s.
4. **Workspace Linter CLI (M11)**:
   - `mfe_lint` CLI must verify `INV-01` through `INV-05` across all workspace `.dart` files and return a non-zero exit code on violations.
5. **Multi-MFE Commerce & Headless Isolate Flow (M12)**:
   - `CatalogMfe` must browse items and trigger checkout via `checkout_contract` without importing `checkout_mfe`.
   - `ReceiptServiceModule` must listen for `PaymentAuthorized`, compute a SHA-256 receipt digest in a background isolate using `TransferableDataEnvelope`, and emit `ReceiptGeneratedEvent`.

### Non-Functional Requirements
- **Zero Analyzer Warnings**: `dart analyze --fatal-infos` must report 0 errors, warnings, or infos across all 12 workspace packages.
- **Sub-2s Architectural Lint Gate**: `dart run packages/mfe_lints/bin/mfe_lint.dart` must complete workspace AST analysis in `< 2s`.
- **UI Thread Fluidity**: All cryptographic SHA-256 receipt digests must execute off the main thread via `IsolateManager` and `TransferableDataEnvelope`.

# Technical Design

### Current Implementation

All initial milestones (`M0`–`M7`) in [SAVEPOINT.yaml](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/SAVEPOINT.yaml?type=file&root=%252F) are complete across 9 workspace packages, with the following limitations identified during codebase inspection:
- **Runtime ([mfe_core](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core?type=folder&root=%252F))**:
  - [micro_scope.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core/lib/src/micro_scope.dart?type=file&linesData=%7B%22range%22%3A%7B%22first%22%3A189%2C%22second%22%3A1250%7D%2C%22lines%22%3A%7B%22first%22%3A5%2C%22second%22%3A45%7D%7D&root=%252F) (lines 6–46) only stores `onDispose` callbacks and lacks a typed service locator or child scope hierarchy.
  - [micro_contract_bus.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core/lib/src/micro_contract_bus.dart?type=file&linesData=%7B%22range%22%3A%7B%22first%22%3A280%2C%22second%22%3A1735%7D%2C%22lines%22%3A%7B%22first%22%3A8%2C%22second%22%3A54%7D%7D&root=%252F) (lines 9–55) cannot unregister handlers, has no interceptor pipeline or dispatch timeout, and lets uncaught handler exceptions escape instead of returning `MicroFaulted<R>`.
  - [micro_boundary.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core/lib/src/micro_boundary.dart?type=file&linesData=%7B%22range%22%3A%7B%22first%22%3A2720%2C%22second%22%3A3548%7D%2C%22lines%22%3A%7B%22first%22%3A108%2C%22second%22%3A148%7D%7D&root=%252F) (lines 108–149) mutates global `ErrorWidget.builder` inside `_ErrorBoundaryState.initState` and provides no retry mechanism.
- **Design Tokens ([design_tokens](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/design_tokens?type=folder&root=%252F))**:
  - [builder.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/design_tokens/lib/src/builder.dart?type=file&linesData=%7B%22range%22%3A%7B%22first%22%3A2150%2C%22second%22%3A3348%7D%2C%22lines%22%3A%7B%22first%22%3A82%2C%22second%22%3A124%7D%7D&root=%252F) (lines 83–124) only generates `SurfaceToken`, `SpacingToken`, and `RadiusToken` and only provides `MfeDesignTokens.baseline()`.
- **Codegen ([mfe_codegen](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_codegen?type=folder&root=%252F))**:
  - [mfe_module_generator.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_codegen/lib/src/mfe_module_generator.dart?type=file&linesData=%7B%22range%22%3A%7B%22first%22%3A2250%2C%22second%22%3A7620%7D%2C%22lines%22%3A%7B%22first%22%3A66%2C%22second%22%3A218%7D%7D&root=%252F) parses `transitionIndex` (line 67) but ignores it when emitting `MaterialPageRoute` (line 211), and passes the root `scope` directly to `MicroBoundary` (lines 182, 214), causing route pops to dispose the entire module scope.
- **Linter ([mfe_lints](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_lints?type=folder&root=%252F))**:
  - [lint_rules.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_lints/lib/src/lint_rules.dart?type=file&linesData=%7B%22range%22%3A%7B%22first%22%3A1400%2C%22second%22%3A1895%7D%2C%22lines%22%3A%7B%22first%22%3A61%2C%22second%22%3A74%7D%7D&root=%252F) (line 65) only checks `uri.endsWith('_mfe.dart')` (missing imports like `package:checkout_mfe/checkout_module.dart`), lacks `INV-03` and `INV-05` rules, and has no CLI runner.
- **Host & Features ([host_shell](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/apps/host_shell?type=folder&root=%252F), [checkout_mfe](air-folder://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/features/checkout_mfe?type=folder&root=%252F))**:
  - Only a single feature MFE (`checkout_mfe`) exists, `HeadlessMicroModule` in [headless_micro_module.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_concurrency/lib/src/headless_micro_module.dart?type=file&root=%252F) has no concrete feature implementation, and [main.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/apps/host_shell/lib/main.dart?type=file&linesData=%7B%22range%22%3A%7B%22first%22%3A3700%2C%22second%22%3A4380%7D%2C%22lines%22%3A%7B%22first%22%3A121%2C%22second%22%3A142%7D%7D&root=%252F) hardcodes `/checkout` route checks.

### Key Decisions
1. **Hierarchical Child `MicroScope` per Route**: Each federation holds a module-level `MicroScope`, while each mounted route receives `scope.createChildScope()`. Route disposal tears down route-level controllers without invalidating module-level singletons.
2. **Subtree-Isolated `_FaultIsolatingElement`**: Replacing global `ErrorWidget.builder` mutation with a custom `StatelessElement` subclass overriding `performRebuild()` traps build exceptions strictly inside the offending MFE subtree and allows stateful retry recovery.
3. **Lazy Descriptor `MicroFederationRegistry`**: The host shell registers lightweight `MfeManifest` descriptors (route prefixes, guards, deferred `loadLibrary` callbacks, and federation factories). `MicroFederationRegistry` handles lazy loading, one-time bus registration, and route delegation.
4. **Dedicated `catalog_mfe` + Headless `receipt_mfe` Packages**: Packaging the catalog UI and headless receipt processor as separate workspace packages under `features/` with pure Dart contracts in `contracts/catalog_contract` proves `INV-01` and `INV-02` across UI and non-UI MFEs.

### Proposed Changes

- **Phase 1 (M8 — `packages/mfe_core`)**:
  - Upgrade [micro_scope.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core/lib/src/micro_scope.dart?type=file&root=%252F) with typed registration/resolution and `createChildScope()`.
  - Upgrade [micro_contract_bus.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core/lib/src/micro_contract_bus.dart?type=file&root=%252F) with `BusSubscription`, `MicroBusInterceptor`, dispatch `timeout`, and automatic `MicroFaulted<R>` wrapping.
  - Upgrade [micro_boundary.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core/lib/src/micro_boundary.dart?type=file&root=%252F) with `_FaultIsolatingElement`, `localeOverride`, and retry button support.
- **Phase 2 (M9 — `packages/design_tokens`)**:
  - Add typography, elevation, motion, and dark mode tokens to [default.tokens.json](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/design_tokens/lib/tokens/default.tokens.json?type=file&root=%252F) and update [builder.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/design_tokens/lib/src/builder.dart?type=file&root=%252F) to generate `TypographyToken`, `ElevationToken`, `MotionToken`, and `MfeDesignTokens.dark()`.
- **Phase 3 (M10 — `packages/mfe_core` & `packages/mfe_codegen`)**:
  - Add `MicroFederationRegistry` in `packages/mfe_core/lib/src/micro_federation_registry.dart`.
  - Update [mfe_module_generator.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_codegen/lib/src/mfe_module_generator.dart?type=file&root=%252F) to emit transition-specific `Route` builders (`native`, `fade`, `modal`, `none`) and `scope.createChildScope()`.
  - Update [mfe_sandbox_generator.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_codegen/lib/src/mfe_sandbox_generator.dart?type=file&root=%252F) to use `MfeDesignTokens.dark()` and list all module routes.
- **Phase 4 (M11 — `packages/mfe_lints`)**:
  - Fix `INV-01` package URI matching and add `INV-03` and `INV-05` AST visitors in [lint_rules.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_lints/lib/src/lint_rules.dart?type=file&root=%252F).
  - Add `packages/mfe_lints/bin/mfe_lint.dart` CLI and `lint:invariants` Melos script in [pubspec.yaml](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/pubspec.yaml?type=file&root=%252F).
- **Phase 5 (M12 — `contracts/catalog_contract`, `features/catalog_mfe`, `features/receipt_mfe`, `apps/host_shell`)**:
  - Implement `catalog_contract`, `CatalogModule` (`@MicroFrontend('catalog')`), and `ReceiptServiceModule` (`HeadlessMicroModule`).
  - Refactor [main.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/apps/host_shell/lib/main.dart?type=file&root=%252F) to route via `MicroFederationRegistry` and display end-to-end catalog -> checkout -> isolate receipt telemetry.

### Data Models / Contracts

```dart
// packages/mfe_core/lib/src/micro_scope.dart
abstract class MicroScope {
  MicroContractBus get bus;
  void registerSingleton<T extends Object>(T instance, {FutureOr<void> Function(T)? dispose});
  void registerLazySingleton<T extends Object>(T Function() factory, {FutureOr<void> Function(T)? dispose});
  void registerFactory<T extends Object>(T Function() factory);
  T get<T extends Object>();
  T? maybeGet<T extends Object>();
  MicroScope createChildScope();
  void onDispose(FutureOr<void> Function() callback);
  Future<void> dispose();
}

// packages/mfe_core/lib/src/micro_contract_bus.dart
abstract class MicroBusInterceptor {
  void onIntentDispatch(MicroIntent intent) {}
  void onIntentResolved(MicroIntent intent, MicroResolution<MicroResult> resolution, Duration elapsed) {}
  void onEventFired(MicroEvent event) {}
}

class BusSubscription {
  final void Function() _onCancel;
  bool _isCancelled = false;
  BusSubscription(this._onCancel);
  void cancel() {
    if (!_isCancelled) {
      _isCancelled = true;
      _onCancel();
    }
  }
}

// packages/mfe_core/lib/src/micro_federation_registry.dart
typedef MicroRouteGuard = FutureOr<bool> Function(RouteSettings settings);

class MfeManifest {
  final String mfeId;
  final List<String> routePrefixes;
  final Future<void> Function() loadLibrary;
  final MicroAppModule Function(MicroScope scope) moduleFactory;
  final List<MicroRouteGuard> guards;
  const MfeManifest({
    required this.mfeId,
    required this.routePrefixes,
    required this.loadLibrary,
    required this.moduleFactory,
    this.guards = const [],
  });
}

// contracts/catalog_contract/lib/catalog_contract.dart
sealed class CatalogIntent implements MicroIntent {}
final class BrowseCatalogIntent extends CatalogIntent {
  final String? category;
  BrowseCatalogIntent({this.category});
}
final class SelectProductIntent extends CatalogIntent {
  final String productId;
  SelectProductIntent({required this.productId});
}

sealed class CatalogResult implements MicroResult {}
final class ProductSelectedResult extends CatalogResult {
  final String productId;
  final String cartId;
  ProductSelectedResult({required this.productId, required this.cartId});
}

final class ReceiptGeneratedEvent implements MicroEvent {
  final String transactionId;
  final String sha256Digest;
  final int payloadBytes;
  ReceiptGeneratedEvent({
    required this.transactionId,
    required this.sha256Digest,
    required this.payloadBytes,
  });
}
```

### File Structure

```text
flutter_mfe/
├── pubspec.yaml                                               # Modified: add workspace packages & lint:invariants script
├── SAVEPOINT.yaml                                             # Modified: track milestones M8 through M12
├── packages/
│   ├── mfe_core/
│   │   ├── lib/mfe_core.dart                                  # Modified: export micro_federation_registry.dart
│   │   ├── lib/src/micro_scope.dart                           # Modified: typed DI & createChildScope()
│   │   ├── lib/src/micro_contract_bus.dart                    # Modified: interceptors, timeouts, BusSubscription
│   │   ├── lib/src/micro_boundary.dart                        # Modified: _FaultIsolatingElement, retry, localeOverride
│   │   ├── lib/src/micro_federation_registry.dart             # Created: MfeManifest, MicroRouteGuard, MicroFederationRegistry
│   │   └── test/mfe_core_test.dart                            # Modified: DI, interceptor, retry, and registry tests
│   ├── design_tokens/
│   │   ├── lib/tokens/default.tokens.json                     # Modified: typography, elevation, motion, dark tokens
│   │   ├── lib/src/builder.dart                               # Modified: emit Typography/Elevation/Motion tokens & dark()
│   │   ├── lib/tokens/default.tokens.g.dart                   # Modified: regenerated token artifact
│   │   └── test/design_tokens_test.dart                       # Modified: test new token types & dark theme
│   ├── mfe_codegen/
│   │   ├── lib/src/mfe_module_generator.dart                  # Modified: MicroTransition routes & createChildScope()
│   │   ├── lib/src/mfe_sandbox_generator.dart                 # Modified: dark() tokens & multi-route launcher chips
│   │   └── test/mfe_codegen_test.dart                         # Modified: transition and child scope codegen tests
│   └── mfe_lints/
│       ├── pubspec.yaml                                       # Modified: add executables: mfe_lint
│       ├── bin/mfe_lint.dart                                  # Created: CLI workspace invariant scanner
│       ├── lib/src/lint_rules.dart                            # Modified: fix INV-01, add INV-03 and INV-05 rules
│       └── test/mfe_lints_test.dart                           # Modified: tests for INV-01..INV-05
├── contracts/
│   └── catalog_contract/
│       ├── pubspec.yaml                                       # Created: pure Dart contract package
│       └── lib/catalog_contract.dart                          # Created: sealed CatalogIntent, CatalogResult, ReceiptGeneratedEvent
├── features/
│   ├── checkout_mfe/
│   │   └── lib/checkout_module.dart                           # Modified: register StartCheckoutIntent & use TypographyToken
│   ├── catalog_mfe/
│   │   ├── pubspec.yaml                                       # Created: federated UI feature package
│   │   ├── lib/catalog_module.dart                            # Created: @MicroFrontend('catalog') with fade/modal routes
│   │   └── test/catalog_module_test.dart                      # Created: widget & contract tests for catalog_mfe
│   └── receipt_mfe/
│       ├── pubspec.yaml                                       # Created: headless MFE feature package
│       ├── lib/receipt_module.dart                            # Created: ReceiptServiceModule extends HeadlessMicroModule
│       └── test/receipt_module_test.dart                      # Created: isolate SHA-256 receipt pipeline tests
└── apps/
    └── host_shell/
        ├── pubspec.yaml                                       # Modified: depend on catalog_contract, catalog_mfe, receipt_mfe
        ├── lib/main.dart                                      # Modified: wire MicroFederationRegistry & receipt telemetry
        └── test/federation_integration_test.dart              # Modified: end-to-end multi-MFE integration tests
```

### Architecture Diagram

```mermaid
graph LR
  subgraph Host["apps/host_shell"]
    Shell[ShowcaseHostApp]
    Reg[MicroFederationRegistry]
  end

  subgraph Core["packages/mfe_core"]
    Bus[MicroContractBus + Interceptors]
    Scope[MicroScope + Child DI]
    Bound[MicroBoundary + _FaultIsolatingElement]
  end

  subgraph MFEs["Federated Feature MFEs"]
    Cat[features/catalog_mfe]
    Chk[features/checkout_mfe]
    Rec[features/receipt_mfe Headless]
  end

  Shell --> Reg
  Reg -->|Deferred Load + Child Scope| Cat
  Reg -->|Deferred Load + Child Scope| Chk
  Cat -->|StartCheckoutIntent / OneClickBuyIntent| Bus
  Bus --> Chk
  Chk -->|PaymentAuthorized Event| Bus
  Bus --> Rec
  Rec -->|IsolateManager + TransferableDataEnvelope| Bus
  Bus -->|ReceiptGeneratedEvent| Shell
```

### Risks
- **Shared Scope Premature Disposal**: Generated federations currently pass `this.scope` directly to `MicroBoundary`, which disposes the scope when a route pops. Passing `scope.createChildScope()` in `MicroModuleGenerator` mitigates this so module-level state survives route navigation.
- **Test Harness Error Capture in `flutter test`**: Flutter's `TestWidgetsFlutterBinding` fails a test if an exception reaches `FlutterError.reportError`. `_FaultIsolatingElement.performRebuild()` must catch exceptions before `FlutterError.reportError` is invoked and notify the enclosing `_MicroBoundaryState`.
- **Generated Token Constructor Drift**: Adding `TypographyToken`, `ElevationToken`, and `MotionToken` fields to `MfeDesignTokens` requires running `build_runner` in `packages/design_tokens` before compiling `features/*_mfe` and `apps/host_shell`.

# Testing

### Validation Approach

Each of the five milestones (`M8`–`M12`) enforces a strict verification gate before updating [SAVEPOINT.yaml](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/SAVEPOINT.yaml?type=file&root=%252F):
1. Run `dart pub get` to verify Pub Workspace resolution across all 12 packages.
2. Run `dart run melos run codegen` (`build_runner build --delete-conflicting-outputs`) to verify token and federation/sandbox generation.
3. Run `dart run packages/mfe_lints/bin/mfe_lint.dart` to verify zero architectural invariant violations (`INV-01` through `INV-05`).
4. Run `dart analyze --fatal-infos` across the root workspace to verify zero static analysis issues.
5. Run `flutter test` across all packages to verify unit, widget, codegen, concurrency, and integration test suites.

### Key Scenarios
- **Scoped DI & Child Lifecycle (`mfe_core_test.dart`)**: Register a singleton in a parent `MicroScope`, create a child scope via `createChildScope()`, register a route-scoped controller in the child scope, verify child resolves both bindings, dispose the child scope, and assert only the child binding is disposed in LIFO order.
- **Bus Interceptors & Timeouts (`mfe_core_test.dart`)**: Register a `MicroBusInterceptor`, dispatch an intent with a slow handler and `timeout: Duration(milliseconds: 50)`, and assert `dispatch` resolves to `MicroFaulted<R>` and triggers `onIntentResolved`.
- **Subtree Fault Recovery (`mfe_core_test.dart`)**: Mount a throwing widget inside `MicroBoundary`, verify the fallback card renders without crashing sibling widgets, flip the fault flag, tap `Retry`, and assert the child widget renders normally.
- **Expanded Design Tokens (`design_tokens_test.dart`)**: Verify `MfeDesignTokens.baseline()` and `MfeDesignTokens.dark()` resolve `TypographyToken`, `ElevationToken`, and `MotionToken` exhaustively and interpolate via `lerp(dark, 0.5)`.
- **Transition-Aware Codegen (`mfe_codegen_test.dart`)**: Run `MicroModuleGenerator` on routes annotated with `MicroTransition.fade`, `MicroTransition.modal`, and `MicroTransition.none` and assert the generated `onGenerateRoute` emits the corresponding `PageRouteBuilder` transitions and `scope.createChildScope()`.
- **Multi-MFE Commerce & Isolate Receipt Flow (`federation_integration_test.dart`)**: Launch `ShowcaseHostApp`, navigate to `/catalog`, trigger checkout for a catalog item, complete payment in `CheckoutModule`, and assert `ReceiptServiceModule` computes a 64-character SHA-256 receipt digest in a background isolate and emits `ReceiptGeneratedEvent`.

### Edge Cases
- Unregistering an intent handler via `BusSubscription.cancel()` and re-registering a new handler for the same `MicroIntent` type succeeds without throwing `StateError`.
- Importing `package:checkout_mfe/checkout_module.dart` from `features/catalog_mfe` is caught by `MfeLinter` (`INV-01`), and declaring a non-sealed `MicroIntent` subclass in `contracts/` is caught as `INV-03`.
- Returning `false` from a `MicroRouteGuard` in `MicroFederationRegistry` prevents deferred library route mounting and leaves navigation state intact.

### Test Changes
- Modify [mfe_core_test.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_core/test/mfe_core_test.dart?type=file&root=%252F): Add test groups for `MicroScope DI & Child Scopes`, `MicroContractBus Interceptors & Timeouts`, `MicroBoundary Retry Recovery`, and `MicroFederationRegistry`.
- Modify [design_tokens_test.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/design_tokens/test/design_tokens_test.dart?type=file&root=%252F): Add tests for `TypographyToken`, `ElevationToken`, `MotionToken`, and `MfeDesignTokens.dark()`.
- Modify [mfe_codegen_test.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_codegen/test/mfe_codegen_test.dart?type=file&root=%252F): Add assertions for `MicroTransition` route generation and `scope.createChildScope()`.
- Modify [mfe_lints_test.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/packages/mfe_lints/test/mfe_lints_test.dart?type=file&root=%252F): Add tests for `INV-01` package prefix matching, `INV-03` sealed contract checks, and `INV-05` `MicroBoundary` checks.
- Create `features/catalog_mfe/test/catalog_module_test.dart` and `features/receipt_mfe/test/receipt_module_test.dart`.
- Modify [federation_integration_test.dart](air-file://1lap0meshdt0ap8vg906/Volumes/DevStorage/Projects/flutter_mfe/apps/host_shell/test/federation_integration_test.dart?type=file&root=%252F): Add end-to-end multi-MFE catalog -> checkout -> headless receipt integration test.

# Delivery Steps

###   Step 1: Stage 1 (M8): Harden mfe_core with Typed MicroScope DI, Bus Interceptors, and Subtree-Isolated MicroBoundary
`MicroScope` provides hierarchical typed dependency injection, `MicroContractBus` supports interceptors, timeouts, and handler unregistration, and `MicroBoundary` isolates subtree build faults via a custom `StatelessElement` with retry recovery.

- Update `MicroScope` and `DefaultMicroScope` in `packages/mfe_core/lib/src/micro_scope.dart` to support `registerSingleton<T>`, `registerLazySingleton<T>`, `registerFactory<T>`, `get<T>()`, `maybeGet<T>()`, and `createChildScope()` with parent lookup fallback and LIFO disposal.
- Update `MicroContractBus` in `packages/mfe_core/lib/src/micro_contract_bus.dart` to return a disposable `BusSubscription` from `registerIntentHandler`, add `MicroBusInterceptor` lifecycle hooks, support `Duration? timeout` in `dispatch<I, R>()`, and wrap uncaught handler exceptions into `MicroFaulted<R>`.
- Refactor `MicroBoundary` in `packages/mfe_core/lib/src/micro_boundary.dart` to replace the global `ErrorWidget.builder` mutation with `_FaultIsolatingElement extends StatelessElement`, add optional `Localizations.override`, and add an interactive `Retry` button on the fallback error card.
- Expand unit and widget tests in `packages/mfe_core/test/mfe_core_test.dart` covering child scope DI, bus timeouts/interceptors, and boundary retry recovery, and update `SAVEPOINT.yaml` for milestone `M8`.

###   Step 2: Stage 2 (M9): Expand W3C DTCG Design Token Compiler with Typography, Elevation, Motion, and Dark Mode
`W3cDesignTokenBuilder` compiles typography, elevation, motion, and dark-mode token groups into exhaustive `sealed class` hierarchies and a `MfeDesignTokens.dark()` factory.

- Extend `packages/design_tokens/lib/tokens/default.tokens.json` with W3C DTCG primitive and semantic token definitions for `typography` (`headingLg`, `headingMd`, `bodyMd`, `caption`), `elevation` (`none`, `low`, `medium`, `high`), `motion` (`fast`, `normal`, `slow`), and `semantic.dark.surface.*` aliases.
- Update `W3cDesignTokenBuilder` in `packages/design_tokens/lib/src/builder.dart` to emit `sealed class TypographyToken`, `sealed class ElevationToken`, and `sealed class MotionToken` along with `MfeDesignTokens.dark()`, `resolveTypography()`, `resolveElevation()`, and `resolveMotion()`.
- Regenerate `packages/design_tokens/lib/tokens/default.tokens.g.dart` via `build_runner` and add exhaustive switch, dark-mode, and `lerp()` tests in `packages/design_tokens/test/design_tokens_test.dart`, marking `M9` complete in `SAVEPOINT.yaml`.

###   Step 3: Stage 3 (M10): Implement MicroFederationRegistry, Route Guards, and MicroTransition Codegen
`MicroFederationRegistry` orchestrates lazy deferred MFE loading and route guards while `MicroModuleGenerator` emits transition-specific routes (`native`, `fade`, `modal`, `none`) with per-route child `MicroScope` instances.

- Create `packages/mfe_core/lib/src/micro_federation_registry.dart` and export it in `packages/mfe_core/lib/mfe_core.dart`, implementing `MfeManifest`, `MicroRouteGuard`, `MicroFederationRegistry.ensureLoaded()`, and unified `onGenerateRoute`.
- Update `MicroModuleGenerator` in `packages/mfe_codegen/lib/src/mfe_module_generator.dart` to pass `scope.createChildScope()` to `MicroBoundary` and generate route transitions matching `MicroTransition` (`MaterialPageRoute` for `native`, `FadeTransition` for `fade`, modal `SlideTransition` for `modal`, and zero-duration `PageRouteBuilder` for `none`).
- Update `MicroSandboxGenerator` in `packages/mfe_codegen/lib/src/mfe_sandbox_generator.dart` to toggle `MfeDesignTokens.dark()` and render quick-launch route chips for all `@MicroRoute` declarations.
- Add codegen and registry tests in `packages/mfe_codegen/test/mfe_codegen_test.dart` and `packages/mfe_core/test/mfe_core_test.dart`, and record `M10` in `SAVEPOINT.yaml`.

###   Step 4: Stage 4 (M11): Build Executable mfe_lint CLI and Enforce Invariants INV-01 through INV-05
`mfe_lints` enforces all five architectural invariants (`INV-01` through `INV-05`) and exposes an executable `mfe_lint` CLI integrated into Melos.

- Update `MfeLinter` and `_MfeAstVisitor` in `packages/mfe_lints/lib/src/lint_rules.dart` to detect any cross-`*_mfe` package import regardless of filename (`INV-01`), enforce `sealed`/`final` modifiers on `MicroIntent` and `MicroResult` hierarchies in `contracts/` (`INV-03`), and verify `MicroBoundary` usage in route handlers (`INV-05`).
- Create `packages/mfe_lints/bin/mfe_lint.dart` and register `executables: mfe_lint` in `packages/mfe_lints/pubspec.yaml` to scan `apps/`, `packages/`, `contracts/`, and `features/` and exit with code `1` on any violation.
- Add the `lint:invariants` script to the root `pubspec.yaml`, add AST and CLI tests in `packages/mfe_lints/test/mfe_lints_test.dart`, and mark `M11` complete in `SAVEPOINT.yaml`.

###   Step 5: Stage 5 (M12): Deliver Catalog MFE, Headless Isolate Receipt MFE, and Host Shell Federation Showcase
The workspace demonstrates multi-MFE federation across `catalog_mfe`, `checkout_mfe`, headless isolate-backed `receipt_mfe`, and `host_shell` via `MicroFederationRegistry`.

- Create `contracts/catalog_contract` (`pubspec.yaml` and `lib/catalog_contract.dart`) with pure Dart sealed `CatalogIntent`, `CatalogResult`, and `ReceiptGeneratedEvent`.
- Create `features/catalog_mfe` (`pubspec.yaml`, `lib/catalog_module.dart`, generated `.mfe.g.dart` / `.sandbox.g.dart`, and `test/catalog_module_test.dart`) with `/catalog` (`fade`) and `/catalog/product/:productId` (`modal`) routes that project state onto `MfeDesignTokens` and dispatch checkout intents over `MicroContractBus`.
- Create `features/receipt_mfe` (`pubspec.yaml`, `lib/receipt_module.dart`, and `test/receipt_module_test.dart`) extending `HeadlessMicroModule` to listen for `PaymentAuthorized`, package receipt payloads into `TransferableDataEnvelope`, compute SHA-256 digests via `IsolateManager`, and fire `ReceiptGeneratedEvent`.
- Update `features/checkout_mfe/lib/checkout_module.dart`, `apps/host_shell/lib/main.dart`, and `apps/host_shell/test/federation_integration_test.dart` to wire `MicroFederationRegistry`, display live isolate receipt telemetry, and verify the end-to-end flow, marking `M12` complete in `SAVEPOINT.yaml`.