# AGENTS.md — Dart/Flutter Microfrontend (`flutter_mfe`) Workspace

> ** Quick Context Clues**
> * **Architecture:** Compile-Time Federated, Runtime-Isolated Microfrontends (MFE)
> * **Monorepo Engine:** Dart 3.9+ Pub Workspaces (`resolution: workspace`) + Melos 8+
> * **Core Pillars:** Zero-UI Sealed Contracts (`sealed class`), `source_gen` Codegen, W3C DTCG Design Tokens (`ThemeExtension`), Fault-Isolating `MicroBoundary` (`StatelessElement`)
> * **State Tracker:** **MUST** read and update [`SAVEPOINT.yaml`](./SAVEPOINT.yaml) before and after every atomic milestone.
> * **Current release:** 0.1.0 (M0–M18 complete). See [`CHANGELOG.md`](./CHANGELOG.md).

---

##  Quick-Lookup Navigation

1. [Core Architectural Invariants](#1-core-architectural-invariants)
2. [Monorepo Topology & Dependency DAG](#2-monorepo-topology--dependency-dag)
3. [Savepoint Protocol (`SAVEPOINT.yaml`)](#3-savepoint-protocol-savepointyaml)
4. [Agile Execution Milestones](#4-agile-execution-milestones)
   * [M0: Workspace & Savepoint Initialization](#m0-workspace--savepoint-initialization)
   * [M1: Pure Dart Annotations & Sealed Contracts (`mfe_annotations`)](#m1-pure-dart-annotations--sealed-contracts-mfe_annotations)
   * [M2: Runtime Engine & Fault Isolation (`mfe_core`)](#m2-runtime-engine--fault-isolation-mfe_core)
   * [M3: W3C DTCG Design Token Compiler (`design_tokens`)](#m3-w3c-dtcg-design-token-compiler-design_tokens)
   * [M4: Federation & Sandbox Codegen (`mfe_codegen`)](#m4-federation--sandbox-codegen-mfe_codegen)
   * [M5: Reference Contract, Feature MFE & Host Shell Verification](#m5-reference-contract-feature-mfe--host-shell-verification)
5. [Code & Verification Commands](#5-code--verification-commands)

---

## 1. Core Architectural Invariants

All autonomous agents operating in this repository **MUST** enforce these non-negotiable rules:

* **INV-01 (Strict MFE Isolation):** A package under `features/*_mfe` **MUST NEVER** import another `features/*_mfe` package. All cross-MFE communication occurs strictly via `contracts/*_contract` packages over `MicroContractBus`.
* **INV-02 (Pure Dart Contracts):** Packages in `packages/mfe_annotations` and `contracts/*_contract` **MUST NOT** depend on `flutter` or `dart:ui`. They must remain 100% pure Dart for sub-second analyzer and CLI execution.
* **INV-03 (Exhaustive Sealed Unions):** Every `MicroIntent`, `MicroResult`, `MicroNodeAddress`, `MicroResolution<R>`, and generated Semantic Token (`SurfaceToken`, `SpacingToken`, `RadiusToken`) **MUST** use Dart 3 `sealed class` hierarchies so switch expressions are compile-time exhaustive. Address leaves are `final`, `const`, and declare `static const String nodeId` (part of the INV-06 lock surface).
* **INV-04 (Zero Raw Visual Literals in MFEs):** Feature MFEs **MUST NOT** hardcode `Color(0x...)` or `Colors.*`. Visual properties must project state onto sealed semantic tokens resolved via `context.tokens.resolve*(...)`.
* **INV-05 (Subtree Crash Containment):** Every mounted MFE route **MUST** be wrapped in `MicroBoundary<I, R>` to trap build/layout exceptions inside a custom `StatelessElement` and deterministically dispose `MicroScope` on route pop.
* **INV-06 (Contract Versioning):** Every `contracts/*` library **MUST** declare `@MicroContract(name, version:)` and commit a `contract.lock.json` (`mfe_lint --update-contract-locks`). Breaking public-surface changes **MUST** bump the major version; additive changes **SHOULD** bump the minor version. Hosts **MUST NOT** load an MFE whose `@MicroFrontend(requires:)` constraints are unsatisfied by the linked contract versions. Address `nodeId` values are lock-file constants.
* **INV-07 (Descriptor and Chunk Imports):** `*.descriptor.g.dart` is scanner-literal and may import only `mfe_annotations` and `*_contract`. Duplicate node ids are `IdClash`. A mount `addressId` with no contract `nodeId` is `DanglingAddress`. A UI MFE (one that ships a descriptor) is imported `deferred as` from outside its package; `*.descriptor.g.dart` is the eager exception. `handleRoute` / `onGenerateRoute` on `MicroAppModule` are deprecated and removed in M18.

---

## 2. Monorepo Topology & Dependency DAG

```text
flutter_mfe_workspace/
├── AGENTS.md                          # Agent router & standards (This file)
├── SAVEPOINT.yaml                     # Live Agile Kanban state tracker
├── agent_handoff_prompt.yaml          # Structured YAML prompt & specs
├── pubspec.yaml                       # Root Pub Workspace & Melos 8+ config
├── analysis_options.yaml              # Strict lints & package import boundaries
├── apps/
│   └── host_shell/                    # Imports: mfe_core, design_tokens, *_contract, (deferred) *_mfe
├── packages/
│   ├── mfe_annotations/               # Pure Dart: @MicroFrontend, @MicroRoute, MicroResolution<R>
│   ├── mfe_core/                      # Flutter: MicroAppModule, MicroBoundary, MicroContractBus
│   ├── mfe_codegen/                   # Builders: mfeModuleBuilder, mfeSandboxBuilder
│   └── design_tokens/                 # W3C DTCG JSON Builder + MfeDesignTokens ThemeExtension
├── contracts/
│   └── checkout_contract/             # Pure Dart: CheckoutIntent & CheckoutResult sealed classes
└── features/
    └── checkout_mfe/                  # Autonomous MFE + generated .mfe.g.dart & .sandbox.g.dart
```

---

## 3. Savepoint Protocol (`SAVEPOINT.yaml`)

To prevent context loss across sessions or agent handoffs:
1. **Before starting any task:** Read `SAVEPOINT.yaml` to identify the active milestone in `in_progress` or the next item in `backlog`.
2. **Upon completing a milestone:** Run that milestone's `verification_gate` command. Only move the milestone to `completed` once `dart analyze` and `flutter test` pass with zero errors.
3. **Upon encountering a blocker:** Immediately record the exact compiler/analyzer output under `blockers` in `SAVEPOINT.yaml` with a remediation note before retrying.

---

## 4. Agile Execution Milestones

### M0: Workspace & Savepoint Initialization
* **Context Clue:** `scope: root` | `deps: none`
* **Deliverables:**
  * Create directory skeleton (`apps/`, `packages/`, `contracts/`, `features/`).
  * Create root `pubspec.yaml` with `workspace:` array and `melos:` scripts (`codegen`, `test:changed`).
  * Create strict root `analysis_options.yaml`.
  * Initialize `SAVEPOINT.yaml` marking `M0` complete.

### M1: Pure Dart Annotations & Sealed Contracts (`mfe_annotations`)
* **Context Clue:** `scope: packages/mfe_annotations` | `deps: meta`
* **Deliverables:**
  * Implement `MicroIntent`, `MicroResult`, `MicroEvent` marker interfaces.
  * Implement `sealed class MicroResolution<R extends MicroResult>` with `MicroCompleted<R>`, `MicroCancelled<R>`, and `MicroFaulted<R>`.
  * Implement `@MicroFrontend`, `@MicroRoute`, `@PathParam`, `@QueryParam`, and `MicroTransition`.
  * Write unit tests verifying exhaustive pattern matching on `MicroResolution<R>`.

### M2: Runtime Engine & Fault Isolation (`mfe_core`)
* **Context Clue:** `scope: packages/mfe_core` | `deps: flutter, mfe_annotations`
* **Deliverables:**
  * Implement `MicroContractBus` with typed `registerIntentHandler<I, R>`, `dispatch<I, R>`, and broadcast `Stream<E> on<E>()`.
  * Implement `MicroScope`, `DefaultMicroScope` (LIFO async disposers), and `MicroAppModule<I, R>`.
  * Implement `MicroBoundary<I, R>` using custom `_FaultIsolatingElement extends StatelessElement` to trap build exceptions, inject `Localizations.override`, and run `onMount` / `onUnmount`.
  * Write widget tests proving a throwing child widget inside `MicroBoundary` renders the fallback retry card without crashing the parent `MaterialApp`.

### M3: W3C DTCG Design Token Compiler (`design_tokens`)
* **Context Clue:** `scope: packages/design_tokens` | `deps: flutter, build`
* **Deliverables:**
  * Create `lib/tokens/default.tokens.json` with W3C `$value`, `$type`, and `{primitive.*}` aliases.
  * Implement `W3cDesignTokenBuilder` (`build.yaml` + `lib/src/builder.dart`) that resolves aliases, detects cycles, and emits `.tokens.g.dart`.
  * Verify generated `SurfaceToken`, `SpacingToken`, `RadiusToken` sealed classes and `MfeDesignTokens extends ThemeExtension<MfeDesignTokens>` (`baseline()`, `fromRemoteJson()`, `resolve*()`, `copyWith()`, `lerp()`).

### M4: Federation & Sandbox Codegen (`mfe_codegen`)
* **Context Clue:** `scope: packages/mfe_codegen` | `deps: analyzer, build, source_gen, mfe_annotations`
* **Deliverables:**
  * Implement `MicroModuleGenerator` emitting `$ClassNameFederation` (`.mfe.g.dart`) with `registerOnBus`, regex URL matching for `@PathParam`/`@QueryParam`, and `MicroBoundary` route wrapping.
  * Implement `MicroSandboxGenerator` emitting a standalone runnable workbench (`main()` in `.sandbox.g.dart`) with live bus telemetry and theme mode toggling.

### M5: Reference Contract, Feature MFE & Host Shell Verification
* **Context Clue:** `scope: contracts/*, features/*, apps/host_shell` | `deps: all`
* **Deliverables:**
  * Implement `contracts/checkout_contract` (`StartCheckoutIntent`, `OneClickBuyIntent`, `PaymentAuthorized`, `CartModifiedResult`).
  * Implement `features/checkout_mfe` using `@MicroFrontend`, `@MicroRoute`, and state-projected `SurfaceToken` / `SpacingToken` UI.
  * Run `dart run build_runner build` to generate `checkout_module.mfe.g.dart` and `checkout_module.sandbox.g.dart`.
  * Implement `apps/host_shell` with `deferred as checkout_mfe` lazy loading and end-to-end integration tests.

---

## 5. Code & Verification Commands

```bash
# 1. Bootstrap workspace & link all packages via single root pubspec.lock
dart pub get

# 2. Run code generation across design_tokens and *_mfe packages
dart run melos run codegen

# 3. Run static analysis across all workspace packages
dart analyze --fatal-infos

# 4. Run unit and widget tests (pixel goldens are `test:goldens`, macOS CI only)
dart run melos run test:changed
dart run melos run test:goldens

# 5. Launch isolated MFE Sandbox Harness (Desktop/Mobile/Web)
cd features/checkout_mfe && flutter run -t lib/src/checkout_module.sandbox.g.dart
```