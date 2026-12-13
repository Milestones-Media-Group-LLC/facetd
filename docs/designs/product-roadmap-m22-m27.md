# `flutter_mfe` Product Viability Assessment & Roadmap (`M22`–`M27`)

> **Status:** Post-M21 Synthesis (`VERSION` `0.1.0`; `M20`–`M21` merged via PR `#94`) → **Target:** `v1.0.0` GA across **5 Core Milestones (`M22`–`M26`)** + **Post-`v1.0` Jaspr Extension (`M27`, `v1.1.0`)**
> **GitHub Tracking:** [Project #4 (`flutter_mfe — Delivery`)](https://github.com/orgs/Milestones-Media-Group-LLC/projects/4) · Milestones [#8](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/milestone/8)–[#13](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/milestone/13) · Issues `#95`–`#125`

---

## 1. Executive Summary & Current-State Diagnosis

`flutter_mfe` already possesses an unusually strong **runtime and architectural core** (`M0`–`M21`):
- Compile-time MFE isolation (`INV-01`), pure-Dart sealed contracts (`INV-02`, `INV-03`), semantic design token projection (`INV-04`), synchronous build-fault isolation via `MicroBoundary` (`INV-05`), contract semver lock enforcement (`INV-06`), and scanner-literal deferred descriptors (`INV-07`).
- A memoized parent-linked navigation DAG engine ([`graph_engine.dart`](../../packages/mfe_annotations/lib/src/graph_engine.dart) running diamond DAGs in sub-millisecond p95), persistent `ShellNavigator` scopes, reactive `CapabilityGrantController` ACLs, `MfeLoader` prefetching, `DagScopePool` DAG-scoped DI (`M21`), and CI Web JS byte budgets ([`tool/check_byte_budgets.dart`](../../tool/check_byte_budgets.dart)).

**The core viability gap is not the runtime engine—it is productization.** Today, `flutter_mfe` behaves like an **internal architectural showcase**, not an adoptable product:
1. **Unpublishable & undocumented:** All packages set `publish_to: "none"`, there is **no `LICENSE`** and **no root `README.md`**, [`packages/mfe_annotations/pubspec.yaml`](../../packages/mfe_annotations/pubspec.yaml) is `1.0.0` while all sibling packages are `0.1.0`, internal emitters/demo panels leak from public barrels, and `@MicroHost` codegen silently drops `grantController`/`revocationStrategy` wiring.
2. **Hostile End-User & Developer UX:** `MicroBoundary` falls back to hardcoded `Colors.red`, forced `TextDirection.ltr`, and raw `error.toString()`; `MfeLoader` lacks per-attempt timeouts, progress streams, and flaky-network recovery; `melos run codegen:watch` hangs sequentially on the first package; and Flutter Hot Reload serves stale widget trees (`_CachedRouteBuilderWidgetState` never hooks `reassemble()`).
3. **Maintainer-Only Agent Experience (AX):** [`.context/`](../../.context/README.md) and `.agents/plugins/flutter-mfe-egm/` are built exclusively for maintaining this 12-package repo, while external AI agents (Cursor, Claude Code, Codex, Antigravity, Gemini CLI) hit undocumented test deadlocks ([`testing-gotchas.md`](../../.context/system/testing-gotchas.md)), zero JSON/MCP graph introspection, plain-text CLI lints without `dart fix`, and manual 7-file MFE boilerplate.
4. **Web-Only Delivery & Missing Ecosystem Bridges:** No Android Play Feature Delivery end-to-end sample/CI check, no Riverpod/Bloc adapters around `CompositeMicroScope`, and no production OpenTelemetry/Sentry/Crashlytics sinks.

---

## 2. Strategic Positioning & Ideal Customer Profile (ICP)

Pitching `flutter_mfe` as "another Flutter router" loses immediately to `GoRouter` + `Riverpod`/`Bloc` + `Melos` modular monoliths, which carry far less ceremony for 1–3 squad apps.

### Who `flutter_mfe` Is Built For
1. **Multi-Squad Enterprise Super-Apps (5–30+ squads):** Fintech, retail, healthcare, and telecom apps needing **hard compile-time boundaries** (`INV-01`), **contract semver gates across teams** (`INV-06`), **pre-download capability ACLs** (`evaluateAcl`), and **blast-radius crash containment** (`MicroBoundary`).
2. **Large Flutter Web & Android Play Feature Delivery Apps:** Teams enforcing strict main-bundle and deferred-chunk byte budgets (`INV-07`, `MfeLoader`, `check_byte_budgets`).
3. **Agent-Native & Regulated Engineering Orgs:** Teams where AI coding agents author feature verticals at high velocity and require deterministic static invariants (`mfe_lints`), machine-readable DAG/contract introspection, and contract-first scaffolding to prevent architectural drift.

### Key Positioning Shifts Required
- Position `MicroScope` / `CompositeMicroScope` / `DagScopePool` as the **federation & lifecycle shell** that *hosts* `Riverpod` (`ProviderContainer`) or `Bloc` (`BlocProvider`)—never as a forced state-management replacement.
- Provide a **brownfield incremental adoption path** (embedding one `MicroApp` inside an existing `GoRouter` or `Navigator 2.0` app) and make `mfe_tokens_flutter` / `INV-04` **opt-in / configurable** rather than forcing existing apps to rip out their `ThemeData`.

---

## 3. What's Needed to Make `flutter_mfe` Viable (4 Product Pillars)

### Pillar A: End-User UX
| Gap Found in Codebase | Root Cause Evidence | Product Requirement |
| --- | --- | --- |
| **Hostile, unthemed, unlocalized fault UI** | [`micro_boundary.dart`](../../packages/mfe_core/lib/src/micro_boundary.dart#L136-L186) hardcodes `Colors.red`, `TextDirection.ltr`, raw `error.toString()`, no `AppBar`/Back escape, no retry limit, reuses corrupted `scope`; codegen never forwards `fallbackBuilder`. | Ambient `ThemeData.colorScheme` styling, `MfeLocalizations`, back/dismiss hatch, max-retry circuit breaker, optional scope reset, async error-zone capture, and codegen `fallbackBuilder` forwarding. |
| **Blank/flashy chunk loading & premature exhaustion** | [`mfe_loader.dart`](../../packages/mfe_core/lib/src/mfe_loader.dart#L130-L136) exhausts in `1.4s` (`[200, 400, 800]ms`) without per-attempt timeout; `MfeRetryPage` ignores `nextRetryAt` and hides `Retry` during armed backoff; `_DeferredMfeRoute` ignores `progressOf`. | Per-route `loadingBuilder(context, settings, MfeLoadState, MfeChunkInstallProgress?)`, grace delay before spinner flash, countdown + immediate `retryNow()` + Back button, and real byte/progress wiring. |
| **Raw shell nesting & platform transition rigidity** | [`micro_router.dart`](../../packages/mfe_core/lib/src/micro_router.dart#L605-L635) nests `Navigator` without chrome builder; [`micro_page.dart`](../../packages/mfe_core/lib/src/micro_page.dart#L26-L63) ignores Cupertino swipe-back, token motion durations, and `disableAnimationsOf`; `popRoute()` skips 1-page inner `PopScope`; colliding `restorationId`s. | `ShellBuilder` for persistent tabs/rails, adaptive `MicroTransition.native`, reduced-motion compliance, inner-first `PopScope` fix, and collision-free `restorationId`s. |
| **Accessibility gaps on failure/loader/panel surfaces** | [`mfe_bundles_panel.dart`](../../packages/mfe_core/lib/src/mfe_bundles_panel.dart#L78-L90) shrinks `Retry` below `48x48dp`; zero `FocusScopeNode` transfer or `Semantics(liveRegion: true)` on deferred/fault/denial transitions. | `>=48x48dp` targets, semantic live-region announcements, focus transfer on route/fault/denial transitions, and expanded `accessibility_test.dart` coverage. |
| **Remote dark-mode & semantic token gaps** | [`default.tokens.g.dart`](../../packages/mfe_tokens_flutter/lib/tokens/default.tokens.g.dart#L252-L401) `fromRemoteJson` defaults to light `baseline()` and skips `semantic.dark.*`; missing `error`/`warning`/`border` tokens. | `fromRemoteJson(json, {base, parseDark})`, contrast checks against resolved surfaces, and semantic `error`/`warning`/`border`/`disabled` tokens. |

### Pillar B: Developer Experience (DX)
| Gap Found in Codebase | Root Cause Evidence | Product Requirement |
| --- | --- | --- |
| **Zero onboarding funnel** | No root `README.md`; [`apps/host_shell/lib/main.dart`](../../apps/host_shell/lib/main.dart) is a showcase app; adding 1 MFE requires 7+ manual file edits & ordered codegen. | Concise root + package READMEs, minimal starter template separated from showcase, and `mfe` CLI (`init`, `create`, `mount`, `check`, `sandbox`). |
| **Broken watch loop, stale Hot Reload & silent codegen bugs** | [`pubspec.yaml`](../../pubspec.yaml#L42) `codegen:watch` hangs on `-c 1`; `_CachedRouteBuilderWidgetState` lacks `reassemble()`; `MfeFederationEmitter._coerceParam` drops `Uuid`; `@MicroRoute` `:name?`/`*name` & `pattern:` crash `MfeDescriptorEmitter` with raw `ArgumentError`. | Parallel/topological `mfe watch`, `reassemble()` cache + bus re-bind on Hot Reload, full `@MicroRoute` parity (incl. `demoPath` & `Uuid`), and spanned `InvalidGenerationSourceError`s. |
| **Sandbox cannot test real bus/router flows** | [`mfe_sandbox_generator.dart`](../../packages/mfe_codegen/lib/src/mfe_sandbox_generator.dart) runs on raw `DefaultMicroScope` without mock `MicroIntent` responders (`StateError` on Buy Now), bypasses `MicroRouterDelegate`, and hides `@QueryParam` controls. | Sandbox v2 powered by `MicroRouterConfig` with typed param editors, mock `MicroIntent` responder presets, `MicroScope` overrides, fault/latency simulator, and full payload log. |
| **CLI-only linter & no Visual DevTools** | No `analysis_server_plugin` / `dart fix`; [`workspace_scanner.dart`](../../packages/mfe_lints/lib/src/workspace_scanner.dart) hardcodes `line: 1` on `INV-06`; no DevTools extension for DAG/bus/scopes. | IDE squiggles + quick fixes + Flutter DevTools Extension backed by debug `ext.mfe.*` VM-Service RPCs. |

### Pillar C: Agent Experience (AX) — *First-Class Product Differentiator*
External engineering teams increasingly rely on AI coding agents (Cursor, Claude Code, Codex, Antigravity, Gemini CLI) to scaffold and maintain feature verticals. AX must make `flutter_mfe` **deterministic and one-shot verifiable** for agents:

1. **Machine-Readable Static & Live Introspection (`mfe inspect --json` & `mfe mcp`):**
   - Expose `ContractSurface`, `GraphDescriptorSurface`, `graph_engine`, and `toMermaid` over structured JSON CLI (`mfe inspect graph|contracts|capabilities|tokens --json`) and a lightweight **`flutter_mfe` MCP server** (`mfe mcp`), eliminating hand-maintained YAML/JSON triple-sync ([`knowledge_graph.yaml`](../../.context/graph/knowledge_graph.yaml) + [`registry.yaml`](../../.context/contracts/registry.yaml) + `.agents/plugins/flutter-mfe-egm/resources/context-graph.json`).
   - Add debug-only `dart:developer` `registerExtension('ext.mfe.*')` RPCs in `mfe_core` so agents can query active `MicroRouterDelegate` stacks, `DagScopePool` leases, `MfeLoader` states, `AclDecision` traces, and `MicroTraceSpan` ring buffers.
2. **Deterministic, Self-Healing Diagnostics (`--json`, SARIF & `dart fix`):**
   - Upgrade `mfe_lint` with `--json` / `--sarif`, granular sub-codes (e.g., `INV-07-DANGLING-ADDRESS`, `INV-07-NON-DEFERRED-IMPORT`), exact `line`/`column`/`length`, and structured `remediation` payloads (listing valid `nodeId`s, matching `context.tokens.resolve*` calls, or exact `contract.lock.json` bump steps).
   - Detect `Navigator.pushNamed` violations alongside `INV-01..INV-07`, and cross-check `@MicroHost` `providedContracts` against `mount.descriptor.requires` at build time instead of failing at runtime.
3. **Agent-Safe Testing (`packages/mfe_test`):**
   - Eliminate every deadlock documented in [`testing-gotchas.md`](../../.context/system/testing-gotchas.md) via first-class primitives: `warmUpAndTest`, `InlineIsolateManager` (avoiding `compute()` deadlocks inside `tester.runAsync`), `pumpMfeRoute` / ticker-safe settling (avoiding perpetual animation `pumpAndSettle` hangs), `MockMicroContractBus`, `FakeMfeClock` (moved out of production `mfe_core`), and `Isolate.resolvePackageUri` golden font loading in [`mfe_tokens_flutter/lib/testing.dart`](../../packages/mfe_tokens_flutter/lib/testing.dart).
4. **Guarded One-Shot Workflows (`mfe create` & `mfe verify --json`):**
   - Contract-first CLI generation that scaffolds contract + lockfile + MFE + `mfe_test` stub + host mount, updates `pubspec.yaml`, runs ordered codegen (`mfe_tokens_flutter` / `mfe_tokens_jaspr` → MFEs → host), and returns one structured JSON verification verdict (`mfe verify --json`).
5. **Portable Adopter Context Packs (`mfe context sync`):**
   - Decouple internal repo contributor harness ([`.context/`](../../.context/README.md) & `.agents/plugins/flutter-mfe-egm/`) from an AST-generated, ultra-compact (`< 2 KB`) **Adopter Agent Pack** emitting `AGENTS.md`, `CLAUDE.md`, `.cursor/rules/flutter_mfe.mdc`, and tool-agnostic `SKILL.md`s tailored to the adopter's actual packages and contracts.

### Pillar D: Platform, Distribution & Ecosystem Viability
- **pub.dev Hygiene & Semver:** Add OSS `LICENSE` (BSD-3-Clause/MIT), populate `description`/`repository`/`issue_tracker`, replace `path:`/`any` deps with caret bounds, trim internal emitters (`mfe_codegen.dart`) and showcase widgets (`MfeBundlesPanel`) out of core barrels, reconcile `mfe_annotations` `1.0.0` vs. `0.1.0` skew, enforce `>= 80%` dartdoc + `dart pub publish --dry-run` in CI, and align `INV-06` AST contract versions with `pubspec.yaml`.
- **Security & Auth/ACL Completeness:** Fix `emitHostLibrary` ([`mfe_host_emitter.dart`](../../packages/mfe_codegen/lib/src/mfe_host_emitter.dart#L229)) dropping `grantController`/`revocationStrategy`/`initialLocation`, add `@MicroRoute(requiredCaps:)`, wire `CapabilityBusInterceptor` + `MicroEvent` source/ACL policy, strip internal cap names from default `CapabilityDeniedPage` (`deniedBuilder`), and ship an `AuthCapabilityAdapter` recipe with logout scope teardown.
- **State-Management Interop & Production Telemetry:** Thin, zero-core-bloat companion packages (`mfe_riverpod`, `mfe_bloc`, `mfe_otel`, `mfe_sentry`, `mfe_crashlytics`), non-minified/correlated `MicroTraceSpan` (`traceId`, `spanId`, PII scrubbing), and global `FlutterError` / `PlatformDispatcher.onError` fault routing.
- **Multi-Platform Deferred Delivery:** End-to-end Android Play Feature Delivery (`deferred-components:` + Gradle dynamic feature sample & `appbundle` CI smoke build), Web chunk-hash skew reload detection, documented `IsolateManager` Web behavior & iOS/Desktop monolithic semantics, and multi-target `check_byte_budgets` (JS, WASM, AAB, IPA).
- **OSS vs. Commercial Boundary:** Keep the entire compile-time + runtime framework (`mfe_annotations`, `mfe_core`, `mfe_codegen`, `mfe_lints`, `mfe_concurrency`, `mfe_cli`, `mfe_test`, `mfe_tokens_core`, `mfe_tokens_flutter`, `mfe_tokens_jaspr`, adapters) **permissive OSS**; reserve monetization for optional enterprise fleet governance (hosted bundle CDN/canary rollouts, cross-squad contract governance SaaS, SLA support).

---

## 4. Product Roadmap: 5 Core Milestones (`M22`–`M26` → `v1.0.0`) + Jaspr Extension (`M27`)

### Milestone 1 ([`M22`](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/milestone/8) / `v0.2.0` — Epic [#95](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/95)): Publishable Foundation, Correctness/Security Fixes & Machine-Readable Core
**Why Now (Viability Unlock):** Nothing external can adopt `flutter_mfe` until packages are legally licensed, cleanly exported, publish-validated, and free of silent codegen/ACL bugs.

- **UX & DX Deliverables:**
  - Author root `README.md` (ICP, "When NOT to use `flutter_mfe`", comparison vs. `GoRouter`+`Melos`, 5-minute tour) and per-package `README.md`s ([#96](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/96)).
  - Fix `codegen:watch` sequential hang in root [`pubspec.yaml`](../../pubspec.yaml#L42) (`mfe watch` / concurrent runner) and add `reassemble()` hot-reload invalidation to `_CachedRouteBuilderWidgetState` + module `BusSubscription` re-binding ([#98](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/98)).
  - Fix `@MicroRoute` parity across `MfeModuleReader`, `MfeFederationEmitter`, and `MfeDescriptorEmitter` (`:name?`, `*name`, `@PathParam(pattern:)` → `RegexParam`, `Uuid` coercion, `demoPath` typed-param generation so sandboxes stop 404ing) ([#97](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/97)).
  - Upgrade `W3cDesignTokenBuilder`: add `lib/mfe_tokens_flutter.dart` barrel (decoupled from showcase `default.tokens.g.dart`), keep parsed W3C DTCG IR decoupled from Flutter code emission (enabling CSS/Jaspr emission in `M27.2`), `fromRemoteJson(..., base:, parseDark:)`, `contrastingOn` against resolved surfaces, and semantic `error`/`warning`/`border` tokens ([#99](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/99)).
- **AX Deliverables:**
  - Upgrade `mfe_lints` with `--json`, `--sarif`, granular sub-codes (`INV-07-*`), `column`/`length` spans (fixing `line: 1` on `INV-06`), and deterministic `remediation` hints; add `Navigator.pushNamed` lint ([#100](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/100)).
  - Convert raw `ArgumentError`/`Exception` throws in `MfeDescriptorEmitter` and `W3cDesignTokenBuilder` into source/JSON-path-located errors; enforce build-time `providedContracts` vs. `mount.descriptor.requires` checks in `MicroHostGenerator` ([#97](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/97), [#100](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/100)).
  - Expose core AST introspection library/JSON schema (`ContractSurface` + `GraphDescriptorSurface` + `toMermaid`) ([#100](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/100)).
- **Platform & Core Deliverables:**
  - Add OSS `LICENSE` (MIT/BSD-3-Clause), populate `pubspec.yaml` metadata, convert `path:`/`any` deps to caret ranges, audit `analyzer` bounds, reconcile `mfe_annotations` `1.0.0` vs. `0.1.0` skew, separate internal emitters (`mfe_codegen`) and `MfeBundlesPanel` out of core barrels, preserve clean pure-Dart runtime seams inside `mfe_core` (`MicroContractBus`, `MicroScope`, `DagScopePool`, `MfeLoader`) for future `M27.1` `mfe_runtime` extraction, and add `dart pub publish --dry-run` in CI ([#96](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/96)).
  - **Fix P0 ACL codegen drop:** forward `grantController`, `revocationStrategy`, and `initialLocation` in `emitHostLibrary` (`$<App>MicroApp`) and add `@MicroRoute(requiredCaps:)` emission ([#97](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/97)).
  - Align `INV-06` (`ContractSurface`) with `pubspec.yaml` version checks and cross-file `export`s/`typedef`s ([#100](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/100)).
- **Exit Criteria & Metrics:**
  - `100%` of publishable packages (`mfe_annotations`, `mfe_core`, `mfe_codegen`, `mfe_lints`, `mfe_concurrency`, `mfe_tokens_core`, `mfe_tokens_flutter`) pass `dart pub publish --dry-run` in CI.
  - Zero runtime `TypeError`s or silent ACL drops on codegen `@MicroHost` / `@MicroRoute` flows; Hot Reload updates `@MicroRoute` UI in `< 1s` without restarting.

---

### Milestone 2 ([`M23`](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/milestone/9) / `v0.3.0` — Epic [#101](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/101)): First-Run UX & AX — Resilient Boundaries, `mfe_test` & Onboarding CLI
**Why Now (Viability Unlock):** Once packages are consumable, external humans and AI agents need a `< 5 minute` first-run success path with production-safe fault/loading UX and deadlock-free tests.

- **UX & DX Deliverables:**
  - Overhaul `MicroBoundary`, `MfeRetryPage`, and `CapabilityDeniedPage`: style via ambient `Theme.of(context).colorScheme` (no `mfe_core` → `mfe_tokens_flutter` coupling) with codegen `fallbackBuilder` & `deniedBuilder` forwarding; add `MfeLocalizations`, RTL safety, Back/Dismiss escape hatch, max-retry circuit breaker, optional scope reset on retry, and async error-zone capture ([#102](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/102)).
  - Upgrade `MfeLoader` & `_DeferredMfeRoute`: per-attempt timeouts, configurable grace delay (no spinner flash), per-route `loadingBuilder(context, settings, MfeLoadState, MfeChunkInstallProgress?)`, live countdown + immediate `retryNow()` + Back button on `MfeRetryPage`, and real progress plumbing ([#103](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/103)).
  - Accessibility pass: `>= 48x48dp` targets in `MfeBundlesPanel`, `Semantics(liveRegion: true)` announcements, `FocusScopeNode` transfer on deferred/fault/denial transitions, and `accessibility_test.dart` expansion ([#103](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/103)).
  - Extract a **minimal starter template** (separate from the `apps/host_shell` showcase) and ship `mfe_cli` v1 (`mfe init` + `mfe doctor` + `mfe sandbox <mfe>`) ([#105](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/105)).
- **AX Deliverables:**
  - Ship `packages/mfe_test`: `pumpMicroApp`, `pumpMfeRoute`, `warmUpAndTest`, `InlineIsolateManager`, `FakeMfeClock` (removed from prod `mfe_core`), `MockMicroContractBus`, ticker-safe settling (solving perpetual spinner hangs), and `expectTokenSurface` / `expectFaultIsolated` ([#104](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/104)).
  - Fix [`mfe_tokens_flutter/lib/testing.dart`](../../packages/mfe_tokens_flutter/lib/testing.dart) `loadGoldenFonts()` using `Isolate.resolvePackageUri` for external consumers ([#104](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/104)).
  - Ship `mfe inspect <graph|contracts|capabilities|tokens> --json` and `mfe verify --json` in `mfe_cli` discovering packages via `pubspec.yaml` + AST (no hardcoded `apps/`/`features/` layout assumption), and have `mfe init` generate a starter `AGENTS.md` ([#105](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/105)).
- **Platform & Core Deliverables:**
  - Publish `mfe_cli` and `mfe_test` (`0.3.0`) alongside core packages; keep `mfe_core` web bundle strictly within [`tool/byte_budgets.yaml`](../../tool/byte_budgets.yaml) caps.
- **Exit Criteria & Metrics:**
  - Time from `dart pub global activate mfe_cli && mfe init` to running app + passing `mfe verify --json` is **`< 5 minutes`**.
  - `0` required manual workarounds from [`testing-gotchas.md`](../../.context/system/testing-gotchas.md) in starter/adopter tests; `100%` of `MicroBoundary`/`MfeRetryPage`/`CapabilityDeniedPage`/`MfeBundlesPanel` pass Flutter accessibility guidelines.

---

### Milestone 3 ([`M24`](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/milestone/10) / `v0.4.0` — Epic [#106](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/106)): Brownfield & Agent Portability — Config-Driven Layout, State Interop & Adopter AX Packs
**Why Now (Viability Unlock):** Real enterprise teams have existing repos, existing design systems, existing Riverpod/Bloc code, and diverse AI coding tools—`flutter_mfe` must meet them where they are.

- **UX & DX Deliverables:**
  - Add `ShellBuilder` on `ShellNodeSpec` / `MicroApp` for persistent tabs, rails, and master-detail chrome; upgrade `MicroPage` for adaptive Cupertino swipe-back, `MfeDesignTokens.motion*` durations, `MediaQuery.disableAnimationsOf`, inner-first `PopScope` on 1-page shells, `MicroNavigation.pop`, and collision-free `restorationId`s ([#108](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/108)).
  - Ship **Brownfield Embedding Guide & Adapter**: mount an isolated `MicroApp`/`MicroBoundary` vertical inside an existing `GoRouter` or `Navigator 2.0` app without rewriting the root shell ([#108](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/108)).
  - Ship `mfe create contract|mfe|host` & `mfe mount` (auto-wiring `pubspec.yaml`, contract + lockfile, MFE + `mfe_test`, and host mount in one command, plus auto-deriving `providedContracts` in codegen) ([#110](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/110)).
- **AX Deliverables:**
  - Launch **Portable Adopter Agent Pack** (`mfe context sync` / `mfe agent init`): generates ultra-compact (`< 2 KB`) AST-derived `AGENTS.md`, `CLAUDE.md`, `.cursor/rules/flutter_mfe.mdc`, and tool-agnostic `SKILL.md`s directly from adopter code—eliminating manual YAML/JSON triple-sync ([#110](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/110)).
  - Ship portable pre-commit / Claude Code / Cursor guard recipes built on `mfe verify --json` (complementing internal Antigravity plugin hooks) ([#110](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/110)).
  - Deliver **contract-first one-shot generation** (`mfe.yaml` declarative spec → compliant contract + MFE + host + tests passing `INV-01..INV-07` out of the box) ([#107](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/107), [#110](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/110)).
- **Platform & Core Deliverables:**
  - Introduce `mfe.yaml` workspace config so `MfeWorkspaceScanner` supports **arbitrary monorepo and multi-repo layouts** (package globs, `path`/`git`/`hosted` deps) and makes `INV-04` (`mfe_tokens_flutter` vs. custom `ThemeData`) configurable/opt-in ([#107](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/107)).
  - Publish thin state-management interop packages: **`mfe_riverpod`** (`DagProviderContainerScope` mirroring `CompositeMicroScope` precedence) and **`mfe_bloc`** (`MicroBlocScope` + `MicroBlocObserver`), with documented async disposal guarantees on `DagScopePool` / `MicroBoundary` ([#109](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/109)).
  - Ship **`AuthCapabilityAdapter`** (JWT/OIDC claims + feature flags → `CapabilityGrantController`), auto-wire `CapabilityBusInterceptor` + `MicroEvent` ACL policy on `@MicroHost`, and add session-reset / scope-teardown on logout ([#109](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/109)).
- **Exit Criteria & Metrics:**
  - An existing brownfield monorepo using custom directory names, `ThemeData`, and `Riverpod` or `Bloc` embeds 1 MFE and passes `mfe verify --json` with **zero directory restructuring**.
  - Adopter AI agents scaffold a new contract + MFE + passing `mfe_test` suite in **1 CLI/codegen cycle** (`0` `INV-01..INV-07` violations).

---

### Milestone 4 ([`M25`](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/milestone/11) / `v0.5.0-rc` — Epic [#111](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/111)): Production Scale — Multi-Platform Delivery, Telemetry & Supercharged Sandbox
**Why Now (Viability Unlock):** Before external teams ship `flutter_mfe` to millions of users, deferred delivery must be proven on native mobile as well as Web, crashes/traces must reach real observability backends, and developers need rich local MFE simulation.

- **UX & DX Deliverables:**
  - **Supercharged Sandbox Workbench (`*.sandbox.g.dart` v2):** run inside a real `MicroRouterConfig` with type-aware `@PathParam`/`@QueryParam` editors (`int`/`Uuid`/`RegexParam`), mock `MicroIntent` responder presets + dispatcher form, `MicroScope` DI override panel, fault/latency/offline simulator, `fromRemoteJson` & `textScaleFactor`/RTL toggles, and full bus payload log ([#115](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/115)).
  - Connectivity-aware `MfeLoader` auto-resume and configurable offline fallback policy for flaky mobile networks ([#113](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/113)).
- **AX Deliverables:**
  - Add debug-only `dart:developer` `registerExtension('ext.mfe.*')` runtime introspection hooks in `mfe_core` (`MicroScope.debugDump()`, `DagScopePool.debugLeases`, `MicroRouterDelegate` stack, `MfeLoader` states, `AclDecision` trace, `MicroTraceSpan` ring buffer) behind `kDebugMode` guards so zero bytes leak into release bundles ([#115](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/115)).
  - Extend `mfe verify --json` with multi-target `budget:check --json` and PR `contract.lock.json` compatibility diff verification (`mfe lock --diff --base origin/main --json`) ([#112](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/112)).
- **Platform & Core Deliverables:**
  - Build an end-to-end **Android Play Feature Delivery** reference app/module (`apps/host_shell/android/` dynamic feature modules + `deferred-components:` codegen/lint validation + CI `appbundle` smoke test), alongside explicit platform matrix documentation (Web JS lazy chunks, Web WASM, Android PFD, iOS/Desktop `NoOpChunkInstaller` eager semantics) and `IsolateManager` Web Worker documentation ([#112](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/112), [#113](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/113)).
  - Add Web CDN **chunk-hash skew detection** + reload hook in `MfeLoader` / `MfeChunkInstaller` ([#113](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/113)).
  - Upgrade `MicroTraceSpan` with correlation IDs (`traceId`, `spanId`, `parentSpanId`), route/MFE metadata, non-minified generated intent/event names, and PII scrubbing; bridge `FlutterError`/`PlatformDispatcher.onError` and `MfeLoader.reports` into `MicroFaultReporter`/`MicroTelemetrySink`; publish thin **`mfe_otel`**, **`mfe_sentry`**, and **`mfe_crashlytics`** packages ([#114](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/114)).
  - Generalize [`tool/check_byte_budgets.dart`](../../tool/check_byte_budgets.dart) to Web JS, Web WASM, Android AAB splits, and iOS IPA tracking, and ship a reusable GitHub Action (`Milestones-Media-Group-LLC/flutter-mfe-action`) ([#112](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/112)).
- **Exit Criteria & Metrics:**
  - CI passes green across **Web JS + Web budget check + Android `appbundle` PFD smoke build + macOS Goldens**.
  - Production trace/fault correlation validated end-to-end in `0.5.0-rc` with zero release byte-budget regression (`main.dart.js` overhead `<= +1%` for telemetry metadata).

---

### Milestone 5 ([`M26`](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/milestone/12) / `v1.0.0` — Epic [#116](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/116)): Ecosystem Mastery & GA — Visual DevTools, `mfe mcp`, IDE Autofixes & API Freeze
**Why Now (Viability Unlock):** `v1.0.0` earns long-term enterprise trust when developers get instant visual debugging, AI agents get live + static MCP introspection with auto-remediation, and the public API is locked under a clear stability SLA.

- **UX & DX Deliverables:**
  - Ship the **`flutter_mfe` Flutter DevTools Extension** (`extension/devtools/`) consuming the `ext.mfe.*` VM-Service RPCs: live interactive Navigation DAG (highlighting active `MatchedChain` & shells), real-time `MicroContractBus` traffic & payload inspector, `MicroScope`/`DagScopePool` tree & leak detector, `CapabilityGrantController` live ACL matrix, and `MfeLoader` bundle waterfall (`MfeBundlesPanel` v2) ([#117](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/117)).
- **AX Deliverables:**
  - Ship the **`flutter_mfe` MCP Server (`mfe mcp`)**, composable with Dart's official MCP server, exposing both static workspace tools (`mfe inspect`, `mfe verify`, `mfe lock --diff`) and live `ext.mfe.*` runtime diagnostics ([#118](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/118)).
  - Ship Dart `analysis_server_plugin` / `custom_lint` + `dart fix` (`mfe_lint --fix`) providing real-time IDE diagnostics and automated quick-fixes/codemods (`Colors.*` → token lookup, `Navigator.pushNamed` → `MicroNavigation.of(context).push`, missing `MicroBoundary` / `deferred as` / `INV-03` stubs, and `mfe_core`/`mfe_annotations` version upgrades) ([#119](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/119)).
- **Platform & Core Deliverables:**
  - **Public API Freeze & `v1.0.0` Quality Gate:** export surface audit across all core packages (explicitly verifying pure-Dart runtime seams remain cleanly separable into `packages/mfe_runtime` without a breaking `v2.0.0` split for `M27`), `>= 80%` dartdoc coverage, pub.dev `pana` score `>= 140/160`, synchronized `1.0.0` compatibility matrix, `COMPATIBILITY.md`, `CONTRIBUTING.md`, and `SECURITY.md` ([#120](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/120)).
  - Publish >= 1 non-showcase real-world reference app and formally document the **OSS vs. Enterprise Control Plane** boundary (all core packages Apache-2.0/MIT OSS; optional paid enterprise fleet bundle governance & SLA) ([#120](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/120)).
- **Exit Criteria & Metrics:**
  - `100%` of core packages achieve `pana >= 140/160` and publish `1.0.0` to pub.dev.
  - `>= 2` pilot production apps (Web + Mobile) run on `v1.0.0-rc`/`v1.0.0`, with DevTools Extension and `mfe mcp` verified end-to-end on live apps.

---

### Post-`v1.0` Extension ([`M27`](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/milestone/13) / `v1.1.0` — Epic [#121](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/121)): Jaspr Web/SSR Federation & Hybrid Flutter Islands
**Accelerated adopter track (2026-11-25):** SHAmen SHM-019 requires Flutter mobile/desktop and Jaspr Web as peer renderers. Begin M27.1 runtime seams alongside M22; M22.1 packaging, M22.2 ACL correctness and M22.4 token IR remain gates before an adopter-ready release. M27.2 and M27.3 may proceed before public v1.0 GA, subject to compatibility and SSR/client isolation tests. M27.4 remains downstream of the multi-target budgets in #112. Retain original issue IDs, acceptance criteria, public API freeze and v1.1 public extension target; no security or publishing gates are waived.

**Why Now (Viability Unlock):** Unlocks fast-TTFB/SEO server-rendered web shells and pure-Jaspr MFEs over the exact same typed navigation DAG, contract bus, capability ACLs, and DTCG tokens—including Hybrid Super-Apps that mount deferred Flutter Web MFE islands only on interactive routes.

- **Core & Token Deliverables:**
  - **Pure-Dart Runtime Extraction (`M27.1`, [#122](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/122)):** Extract `packages/mfe_runtime` (`MicroContractBus`, `MicroScope`, `DagScopePool`, capability controller abstraction, `MfeLoader`, `MicroTraceSpan`) with zero `package:flutter` imports, re-exported transparently by `package:mfe_core/mfe_core.dart` with zero `v1.x` breakage.
  - **CSS & Jaspr Token Emitter (`M27.2`, [#123](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/123)):** Extend `W3cDesignTokenBuilder` (using the decoupled DTCG IR from `M22.4` [#99](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/99)) to emit CSS custom properties (`--mfe-*`, light + `semantic.dark.*`) and typed Jaspr `Styles` helpers from `default.tokens.json`.
- **Jaspr Federation & Showcase Deliverables:**
  - **`mfe_jaspr` & `mfe_jaspr_codegen` (`M27.3`, [#124](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/124)):** Ship `JasprMicroApp`, SSR/hydration `JasprMicroBoundary`, `JasprMicroScopeProvider`, `JasprMicroRouter` over `match`/`locate`/`evaluateAcl`, and Jaspr `Component` route generation over shared `*.descriptor.g.dart` descriptors.
  - **Hybrid Jaspr Shell + Deferred Flutter Web Island Showcase (`M27.4`, [#125](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/125)):** Demonstrate an SEO-friendly Jaspr SSR shell mounting deferred Flutter Web MFE islands communicating over `contracts/*_contract` with SSR/hydration tests and initial-shell vs. island byte budgets.

---

## Reference application strategy

The proposed [reference application suite](reference-application-suite.md) separates the minimal Launchpad starter (#105), realistic cross-renderer FieldDesk reference (#124, #120), and Studio hybrid SSR/island example (#125). Existing host_shell/catalog/checkout/receipt coverage remains required until a verified replacement coverage map is reviewed. This is a staged implementation plan, not a claim that the new apps already exist.

## 5. Dependency & Sequencing Flow

```mermaid
flowchart LR
    M1["M22: Publishable Foundation + P0 Fixes (v0.2.0)"] --> M2["M23: Resilient UX, mfe_test + Onboarding CLI (v0.3.0)"]
    M1 --> M3["M24: Config Layout, Brownfield, State Interop + AX Packs (v0.4.0)"]
    M2 --> M3
    M2 --> M4["M25: Android PFD, Production Sinks + Sandbox v2 (v0.5.0-rc)"]
    M3 --> M4
    M4 --> M5["M26: DevTools Ext, mfe mcp, IDE Autofixes + GA (v1.0.0)"]
    M3 --> M5
    M1 --> M7["M27.1–3: accelerated adopter track"]
    M7 --> M6["M27: public Jaspr extension & Hybrid Islands (v1.1.0)"]
    M5 --> M6
    M4 --> M6
```

---

## 6. Immediate Next Actions (First 2 Weeks of Milestone 1 / `M22`)

1. **Legal & Packaging Unblock ([#96](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/96)):** Add root `LICENSE`, author concise root `README.md` + package READMEs, remove `publish_to: "none"` on publishable `packages/*`, replace `path:`/`any` deps with caret constraints, reconcile `mfe_annotations` `1.0.0` vs. `0.1.0` skew, preserve pure-Dart runtime seams in `mfe_core`, and add `dart pub publish --dry-run` to [`.github/workflows/ci.yaml`](../../.github/workflows/ci.yaml).
2. **Fix the P0 ACL Security Drop ([#97](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/97)):** Forward `grantController`, `revocationStrategy`, and `initialLocation` in `emitHostLibrary` ([`mfe_host_emitter.dart`](../../packages/mfe_codegen/lib/src/mfe_host_emitter.dart)) and support `@MicroRoute(requiredCaps:)`.
3. **Fix Developer Flow Killers ([#98](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/98), [#97](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/97)):** Unblock `codegen:watch` concurrency in [`pubspec.yaml`](../../pubspec.yaml#L42), hook `reassemble()` + bus subscription cleanup for Hot Reload, and fix `@MicroRoute` (`:name?`/`*name`/`RegexParam`/`Uuid`/`demoPath`) parity in `MfeDescriptorEmitter` / `MfeFederationEmitter`.
4. **Ship Machine-Readable Lints ([#100](https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/100)):** Add `--json` / `--sarif`, sub-codes, exact offsets, and remediation hints to [`packages/mfe_lints/bin/mfe_lint.dart`](../../packages/mfe_lints/bin/mfe_lint.dart) so both CI and external AI agents immediately get deterministic feedback.
