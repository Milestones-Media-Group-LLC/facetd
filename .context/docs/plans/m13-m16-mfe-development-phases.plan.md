### 1. Goal

Deliver milestones M13–M16 of the `flutter_mfe` workspace: make the verification gates automatic and tamper-proof (CI + generated-code drift detection), make cross-MFE contracts evolvable without silent breakage (semantic contract versioning checked at compile time, lint time and load time), make federated navigation URL-addressable and restorable (Router API deep links through `MicroFederationRegistry`), and make the runtime observable and visually regression-tested (bus tracing, `MicroBoundary` fault reporting, token golden tests, accessibility guidelines).

---

### 2. Approach

M13 lands first because every later milestone relies on its gates (stale `*.g.dart` detection matters most for M14/M15, which change both generators). M14 and M15 are independent of each other and both extend `mfe_codegen` + `MicroFederationRegistry`; do M14 first so M15's generated route metadata already carries contract versions. M16 is additive instrumentation and tests, and runs last so its goldens capture the final UI.

```mermaid
graph TD
  M13[M13 CI + codegen drift gate + contract tests] --> M14[M14 Contract versioning + INV-06]
  M13 --> M15[M15 Router API deep links + state restoration]
  M14 --> M15
  M14 --> M16[M16 Bus tracing, fault reporting, goldens, a11y]
  M15 --> M16
```

Invariants INV-01..INV-05 stay unchanged; M14 adds **INV-06** (contract changes that break compatibility require a major version bump).

---

### 3. File Changes

| Action | File / Target Location | Responsibility & Planned Changes |
|---|---|---|
| **Create** | `.github/workflows/ci.yaml` | Jobs: `analyze` (`dart analyze --fatal-infos`), `lint` (`melos run lint:invariants`), `test` (`melos run test:changed`), `codegen` (`melos run codegen:check`), `goldens` (macOS only, M16). Flutter pinned via `subosito/flutter-action` to the version in `.fvmrc`/README; pub cache keyed on root `pubspec.lock`. |
| **Modify** | root `pubspec.yaml` | Add `codegen:check` (runs `codegen`, then `git diff --exit-code -- '*.g.dart'`), `test:goldens` and `test:goldens:update` scripts. |
| **Create** | `contracts/checkout_contract/test/`, `contracts/catalog_contract/test/` | `package:test` suites: route constants, intent/result value semantics, exhaustive `switch` over each sealed hierarchy (compile-time check that INV-03 holds), event payloads. |
| **Modify** | `packages/mfe_annotations/lib/src/annotations.dart` | Add `@MicroContract(name, version)` library-level annotation and `MicroFrontend.requires` (`Map<String, String>` contract name → semver constraint). Pure Dart (INV-02). |
| **Modify** | `contracts/*/lib/*_contract.dart` | Annotate each contract library with `@MicroContract('checkout', version: '1.0.0')` / `('catalog', '1.0.0')`; export a `const checkoutContractVersion`. |
| **Create** | `contracts/*/contract.lock.json` | Generated snapshot of the public surface: sealed roots, leaf classes, constructor parameter names/types, route constants, plus the version that produced it. |
| **Modify** | `packages/mfe_codegen/lib/src/mfe_federation_emitter.dart`, `mfe_module_generator.dart` | Emit `static const contractRequirements` on `$<Class>Federation` from `MicroFrontend.requires`; unit-test the emitter output. |
| **Create** | `packages/mfe_lints/lib/src/contract_surface.dart` + rule | **INV-06**: rebuild the surface from the unresolved AST, diff it against `contract.lock.json`; removed/renamed leaves, removed/changed constructor params or route constants without a major bump → violation; additive changes without a minor bump → warning. CLI flag `--update-contract-locks`. |
| **Modify** | `packages/mfe_core/lib/src/micro_federation_registry.dart` | `MfeManifest.requires` + registry-level `providedContracts`; `ensureLoaded` validates constraints (via `pub_semver`) before `builder`, throwing `MfeIncompatibleContractException`; `onGenerateRoute` renders an incompatibility page instead of mounting. |
| **Create** | `packages/mfe_core/lib/src/micro_router.dart` | `MicroRouteInformationParser` (URL ↔ `MicroRouteConfiguration` with path/query), `MicroRouterDelegate` (page stack backed by the registry: guards, deferred loading, `MicroBoundary`-wrapped pages via generated `handleRoute`), `MicroRouterConfig` helper. |
| **Modify** | `packages/mfe_codegen` emitter + sandbox generator | Emit `buildPage(RouteSettings)` returning a transition-aware `Page` (mirrors the existing `Route` emission) and `restorationId`s; sandbox switches to `MaterialApp.router`. |
| **Modify** | `packages/mfe_core/lib/src/micro_scope.dart` | Optional `RestorableMicroState` hook: child scopes can register `RestorableProperty`s keyed by route so state survives process death and route rebuilds. |
| **Modify** | `features/catalog_mfe`, `features/checkout_mfe` | Restore selected product / cart contents; checkout `?fault=true` behavior unchanged. |
| **Modify** | `apps/host_shell/lib/main.dart`, `apps/host_shell/web/` | `MaterialApp.router` with `restorationScopeId`; web uses path URL strategy; existing `onGenerateRoute` path kept behind a flag for one milestone. |
| **Create** | `packages/mfe_core/lib/src/micro_telemetry.dart` | `MicroTraceInterceptor` (span per dispatch: intent type, owner MFE, duration, resolution kind; events counted), `MicroTelemetrySink` interface, in-memory and `dart:developer` `Timeline`/`postEvent` sinks for DevTools. |
| **Modify** | `packages/mfe_core/lib/src/micro_boundary.dart` | `MicroFaultReporter` (resolved from the scope via `maybeGet`) notified with `MicroFaultReport(mfeId, route, error, stack, retryCount)`; generated routes pass `mfeId` and route name. |
| **Create** | `packages/design_tokens_flutter/test/goldens/`, `features/*/test/goldens/` | Golden tests per surface/typography/elevation token in baseline + dark, plus catalog list, product modal and checkout screens in both themes; tagged `golden`. |
| **Modify** | feature + host widget tests | `meetsGuideline(textContrastGuideline / androidTapTargetGuideline / labeledTapTargetGuideline)` in both themes; add `Semantics` labels where they fail. |
| **Modify** | `apps/host_shell` dashboard | Replace ad-hoc `_TelemetryInterceptor` with `MicroTraceInterceptor` + in-memory sink; show p50/p95 dispatch latency and a fault-report feed. |
| **Modify** | `SAVEPOINT.yaml`, `CLAUDE.md`, `AGENTS.md` | Track M13–M16; document INV-06, new scripts, router usage and golden workflow. |

---

### 4. Implementation Steps

#### Phase 1 (Milestone M13): CI Pipeline, Codegen Drift Gate & Contract Tests
1. Add `codegen:check` and verify locally that it passes on a clean tree and fails after hand-editing any `*.g.dart`.
2. Write contract test suites for both contract packages (exhaustive switches make an un-sealed hierarchy a compile error, not just a lint finding).
3. Create `.github/workflows/ci.yaml` with the four jobs above, `concurrency` cancel-in-progress, and a required-status note in the README.
4. Gate: all existing commands + `codegen:check` green locally; CI green on a PR.

#### Phase 2 (Milestone M14): Semantic Contract Versioning & INV-06
1. Add `@MicroContract` and `MicroFrontend.requires`; annotate both contracts at `1.0.0` and declare `requires` in catalog/checkout modules.
2. Implement contract surface extraction + lock file writer (`mfe_lint --update-contract-locks`), commit initial locks.
3. Implement INV-06 diffing with tests for: removed leaf, renamed param, removed route constant (all errors without major bump), new leaf (warning without minor bump), bumped versions (clean).
4. Emit `contractRequirements` from codegen; add registry validation + `MfeIncompatibleContractException` + incompatibility page; host test with a manifest requiring `checkout ^2.0.0` proves it is rejected and never loaded.
5. Gate: regenerate all `features/*_mfe`, all checks green.

#### Phase 3 (Milestone M15): Router API Deep Links & State Restoration
1. Build `MicroRouteInformationParser` / `MicroRouterDelegate` over the registry, reusing `manifestForRoute`, guard evaluation and deferred loading; unit-test URL ↔ configuration round trips, including path params and query strings.
2. Emit `buildPage` per route from codegen (same transitions as M10), keeping `onGenerateRoute` for back-compat.
3. Migrate host to `MaterialApp.router`; deep-link tests: cold start at `/catalog/product/p-2` loads catalog lazily, back button returns to `/catalog`, guarded URL shows rejection page, child scope still disposed on pop (INV-05).
4. Add restoration: `restorationScopeId` on host, restorable selected product and cart; tests with `tester.restartAndRestore()`.
5. Web: path URL strategy, verify `flutter build web` succeeds for `host_shell`.

#### Phase 4 (Milestone M16): Observability, Fault Reporting, Goldens & Accessibility
1. Implement `MicroTraceInterceptor` + sinks; tests assert spans for completed, cancelled, faulted and timed-out dispatches.
2. Add `MicroFaultReporter` to `MicroBoundary`; codegen passes `mfeId`/route; tests assert one report per fault and `retryCount` increments on retry.
3. Golden suites for tokens and key screens in baseline + dark; bundle a test font so goldens are stable; run only on macOS in CI.
4. Accessibility guideline checks across catalog, checkout and dashboard in both themes; fix contrast/tap-target/label failures via tokens (INV-04: no raw colors).
5. Host dashboard switches to the trace sink with latency percentiles and a fault feed.

---

### 5. Acceptance Criteria

- CI runs analyze, invariants, tests and codegen drift on every PR; a stale `*.g.dart` or INV violation fails the build.
- Both contract packages have tests; `test:changed` covers 12/12 packages.
- Removing a contract leaf without a major version bump fails `mfe_lint` (INV-06); loading an MFE whose `requires` is unsatisfied is refused at runtime without calling its `builder`.
- Every MFE route is reachable by URL on web and via `RouteInformation` on mobile; deep links honor guards and lazy loading; MFE state survives `restartAndRestore`.
- Every dispatch produces a trace span; every `MicroBoundary` fault produces a `MicroFaultReport`.
- Golden and accessibility tests pass in baseline and dark for tokens, catalog, checkout and the dashboard.
- `dart analyze --fatal-infos`, `melos run test:changed`, `melos run lint:invariants`, `melos run codegen:check` all exit 0.

---

### 6. Verification Steps

```bash
dart pub get
dart run melos run codegen && dart run melos run codegen:check
dart run melos run lint:invariants
dart analyze --fatal-infos
dart run melos run test:changed
dart run melos run test:goldens          # macOS
cd apps/host_shell && flutter build web  # M15
```

---

### 7. Risks & Mitigations

| Risk | Mitigation |
|---|---|
| Goldens differ across OS/Flutter versions | Pin Flutter in CI, bundle fonts, run goldens on one OS only and tag them so `test:changed` can skip them elsewhere. |
| INV-06 on the unresolved AST misreads aliased or generic types | Compare type source text normalized, and limit the surface to constructors and sealed leaves; anything ambiguous is a warning, not an error. |
| Router API migration regresses fake-async host tests (deferred `loadLibrary`, perpetual spinner) | Keep `warmUpFederatedLibraries` and fixed pumps; keep `onGenerateRoute` path behind a flag until M15 tests are green. |
| `pub_semver` in `mfe_core` adds a dependency | It is pure Dart and already transitive through build tooling; keep it out of `mfe_annotations`/contracts (INV-02). |
| Telemetry overhead on the hot dispatch path | Interceptor is opt-in; sinks are synchronous ring buffers; `Timeline` events only in debug/profile. |
