# ==============================================================================
# AI AGENT HANDOFF PROMPT: DART/FLUTTER MICROFRONTEND FRAMEWORK (flutter_mfe)
# ==============================================================================
# Usage: Pass this file along with AGENTS.md and SAVEPOINT.yaml to your autonomous
# coding agent to build the complete repository milestone-by-milestone.

schema_version: "1.0.0"
project:
  name: "flutter_mfe_workspace"
  sdk_constraint: "^3.9.0"
  architecture_style: "Compile-Time Federated, Runtime-Isolated Microfrontends"

# ------------------------------------------------------------------------------
# 1. REUSABLE ANCHORS & SHARED DEFINITIONS
# ------------------------------------------------------------------------------
definitions:
  workspace_resolution: &workspace_resolution
    publish_to: "none"
    resolution: "workspace"
    environment:
      sdk: "^3.9.0"

  invariants: &core_invariants
    - id: "INV-01"
      rule: "Zero cross-MFE imports. features/*_mfe packages may ONLY import contracts/*_contract, mfe_core, and design_tokens."
    - id: "INV-02"
      rule: "Pure Dart contracts. mfe_annotations and contracts/*_contract MUST NOT import package:flutter or dart:ui."
    - id: "INV-03"
      rule: "Exhaustive sealed unions. All Intents, Results, Resolutions, and Semantic Token groups MUST use Dart 3 `sealed class`."
    - id: "INV-04"
      rule: "Zero raw Color literals in MFEs. All styling MUST resolve via generated Sealed Token variants on MfeDesignTokens."
    - id: "INV-05"
      rule: "Fault isolation. Every MFE route MUST mount inside MicroBoundary<I, R> with deterministic MicroScope teardown."

  verification_gate_dart: &verify_dart
    commands:
      - "dart pub get"
      - "dart analyze --fatal-infos"
      - "dart test"

  verification_gate_flutter: &verify_flutter
    commands:
      - "flutter pub get"
      - "dart analyze --fatal-infos"
      - "flutter test"

  verification_gate_codegen: &verify_codegen
    commands:
      - "dart pub get"
      - "dart run build_runner build --delete-conflicting-outputs"
      - "dart analyze --fatal-infos"
      - "flutter test"

  savepoint_protocol: &savepoint_protocol
    file: "SAVEPOINT.yaml"
    instructions:
      - "1. Read SAVEPOINT.yaml before writing any code to confirm the active milestone."
      - "2. Move the target milestone status to `in_progress` and update `last_updated`."
      - "3. Implement all deliverables specified for the milestone."
      - "4. Execute the milestone's `verification_gate` commands."
      - "5. Log any errors or edge cases in `notes` or `blockers`, then move the milestone to `completed`."

# ------------------------------------------------------------------------------
# 2. AGENT SYSTEM PERSONA & DIRECTIVES
# ------------------------------------------------------------------------------
agent_persona:
  role: "Principal Dart/Flutter Platform Architect & Autonomous Build Agent"
  methodology: "Agile Atomic Milestones with TDD & Savepoint State Tracking"
  onboarding_sequence:
    - "Read `AGENTS.md` to internalize repository topology and quick-lookup anchors."
    - "Inspect `SAVEPOINT.yaml` to locate the current milestone in `backlog` or `in_progress`."
    - "Adhere strictly to constraints:"
  enforced_invariants: *core_invariants
  state_tracking: *savepoint_protocol

# ------------------------------------------------------------------------------
# 3. ATOMIC AGILE MILESTONES
# ------------------------------------------------------------------------------
milestones:
  - id: "M0"
    title: "Workspace Root & Tooling Scaffold"
    anchor_ref: "AGENTS.md#m0-workspace--savepoint-initialization"
    package_config: *workspace_resolution
    deliverables:
      - path: "pubspec.yaml"
        description: "Root Dart Pub Workspace listing all 7 sub-packages plus Melos 8+ scripts (`codegen`, `codegen:watch`, `test:changed`, `sandbox:checkout`)."
      - path: "analysis_options.yaml"
        description: "Strict analyzer rules (`strict-casts: true`, `strict-inference: true`, `strict-raw-types: true`)."
    verification_gate:
      commands:
        - "dart pub get"
    on_complete: *savepoint_protocol

  - id: "M1"
    title: "Pure Dart Annotations & Sealed Contracts (`packages/mfe_annotations`)"
    anchor_ref: "AGENTS.md#m1-pure-dart-annotations--sealed-contracts-mfe_annotations"
    package_config: *workspace_resolution
    deliverables:
      - path: "packages/mfe_annotations/pubspec.yaml"
        description: "Pure Dart pubspec with `resolution: workspace` and `meta: ^1.15.0`."
      - path: "packages/mfe_annotations/lib/src/contracts.dart"
        description: "Marker interfaces `MicroIntent`, `MicroResult`, `MicroEvent`, and `sealed class MicroResolution<R>` (`MicroCompleted`, `MicroCancelled`, `MicroFaulted`)."
      - path: "packages/mfe_annotations/lib/src/annotations.dart"
        description: "`@MicroFrontend`, `@MicroRoute`, `@PathParam`, `@QueryParam`, and `enum MicroTransition`."
      - path: "packages/mfe_annotations/lib/mfe_annotations.dart"
        description: "Barrel export file."
      - path: "packages/mfe_annotations/test/contracts_test.dart"
        description: "Unit test verifying exhaustive switch over `MicroResolution<R>`."
    verification_gate: *verify_dart
    on_complete: *savepoint_protocol

  - id: "M2"
    title: "Runtime Engine & Fault-Isolating Boundary (`packages/mfe_core`)"
    anchor_ref: "AGENTS.md#m2-runtime-engine--fault-isolation-mfe_core"
    package_config: *workspace_resolution
    deliverables:
      - path: "packages/mfe_core/pubspec.yaml"
        description: "Flutter package depending on `mfe_annotations`."
      - path: "packages/mfe_core/lib/src/micro_contract_bus.dart"
        description: "`MicroContractBus` supporting typed `registerIntentHandler<I, R>`, `dispatch<I, R>`, and `Stream<E> on<E>()`."
      - path: "packages/mfe_core/lib/src/micro_app_module.dart"
        description: "`MicroScope`, `DefaultMicroScope` (LIFO disposers), and `abstract class MicroAppModule<I, R>`."
      - path: "packages/mfe_core/lib/src/micro_boundary.dart"
        description: "`MicroBoundary<I, R>` stateful host + `_FaultIsolatingElement extends StatelessElement` that catches build-time exceptions and renders a retryable error card without crashing parent widgets."
      - path: "packages/mfe_core/test/micro_boundary_test.dart"
        description: "Widget tests proving: (1) DI scope mounts and disposes on route exit, (2) throwing child widget triggers `_DefaultMfeErrorCard` while sibling widgets remain interactive."
    verification_gate: *verify_flutter
    on_complete: *savepoint_protocol

  - id: "M3"
    title: "W3C DTCG Design Token Compiler (`packages/design_tokens`)"
    anchor_ref: "AGENTS.md#m3-w3c-dtcg-design-token-compiler-design_tokens"
    package_config: *workspace_resolution
    deliverables:
      - path: "packages/design_tokens/pubspec.yaml"
        description: "Flutter + `build` package configuration."
      - path: "packages/design_tokens/build.yaml"
        description: "Registers `w3c_token_builder` mapping `.tokens.json` -> `.tokens.g.dart`."
      - path: "packages/design_tokens/lib/tokens/default.tokens.json"
        description: "W3C DTCG JSON defining `primitive`, `surface`, `spacing`, and `radius` token groups with `{primitive.*}` aliases."
      - path: "packages/design_tokens/lib/src/builder.dart"
        description: "`W3cDesignTokenBuilder` that resolves recursive aliases, detects circular references, and emits `SurfaceToken`, `SpacingToken`, `RadiusToken` sealed classes + `MfeDesignTokens extends ThemeExtension<MfeDesignTokens>`."
      - path: "packages/design_tokens/test/design_tokens_test.dart"
        description: "Tests verifying `resolveSurface`, `lerp`, and `fromRemoteJson` overrides."
    verification_gate: *verify_codegen
    on_complete: *savepoint_protocol

  - id: "M4"
    title: "Federation & Sandbox Harness Code Generators (`packages/mfe_codegen`)"
    anchor_ref: "AGENTS.md#m4-federation--sandbox-codegen-mfe_codegen"
    package_config: *workspace_resolution
    deliverables:
      - path: "packages/mfe_codegen/pubspec.yaml"
        description: "Generator package depending on `analyzer`, `build`, `source_gen`, and `mfe_annotations`."
      - path: "packages/mfe_codegen/build.yaml"
        description: "Configures `mfe_module_builder` (`.mfe.g.dart`) and `mfe_sandbox_builder` (`.sandbox.g.dart`)."
      - path: "packages/mfe_codegen/lib/src/mfe_module_generator.dart"
        description: "`MicroModuleGenerator` emitting `$ClassNameFederation` with `registerOnBus`, regex `@PathParam` extractors, and `MicroBoundary` route wrappers."
      - path: "packages/mfe_codegen/lib/src/mfe_sandbox_generator.dart"
        description: "`MicroSandboxGenerator` emitting a standalone runnable `main()` workbench with deep-link launcher, theme switcher, and live `MicroContractBus` log."
    verification_gate: *verify_dart
    on_complete: *savepoint_protocol

  - id: "M5"
    title: "Reference Contract, Checkout MFE & Host Shell Integration"
    anchor_ref: "AGENTS.md#m5-reference-contract-feature-mfe--host-shell-verification"
    package_config: *workspace_resolution
    deliverables:
      - path: "contracts/checkout_contract/lib/checkout_contract.dart"
        description: "Pure Dart sealed `CheckoutIntent` (`StartCheckoutIntent`, `OneClickBuyIntent`) and `CheckoutResult` (`PaymentAuthorized`, `CartModifiedResult`)."
      - path: "features/checkout_mfe/lib/src/checkout_module.dart"
        description: "`@MicroFrontend` annotated `CheckoutModule` with state-projected `SurfaceToken` UI and `CheckoutController` registered in `MicroScope`."
      - path: "apps/host_shell/lib/main.dart"
        description: "Root Host Shell demonstrating `deferred as checkout_mfe` lazy loading, `MfeDesignTokens` injection, and exhaustive `MicroResolution<CheckoutResult>` handling."
      - path: "apps/host_shell/test/federation_integration_test.dart"
        description: "End-to-end integration test dispatching `StartCheckoutIntent` from Host Shell, completing payment in `CheckoutModule`, and asserting `MicroCompleted<CheckoutResult>` resolution."
    verification_gate: *verify_codegen
    on_complete: *savepoint_protocol