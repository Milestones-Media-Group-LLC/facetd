# MFE Diff & PR Readiness Audit Standard (`Mode: DIFF`)

This standard governs post-implementation branch diffs (`git diff origin/integration...HEAD`) before opening or updating a PR against `integration` (or promoting `integration -> main`).

---

## 1. Verification Dimensions

### A. Acceptance Criteria & Scope Discipline
- Every requirement in the GitHub task issue or approved plan is implemented and backed by concrete tests.
- No unrelated refactoring, drive-by edits to untouched packages, or dead/leftover files.
- Any newly created workspace package is added to the root `pubspec.yaml` `workspace:` list and declares `resolution: workspace`.

### B. Deep Architectural Invariants (`INV-01..INV-08` — Beyond Unresolved AST Lints)
Check both what `packages/facetd_lints` enforces automatically and semantic details an unresolved AST scanner cannot see:
1. **INV-01:** `features/*_mfe` never imports another `features/*_mfe`; cross-MFE communication flows strictly via `contracts/*_contract` over `MicroContractBus`.
2. **INV-02:** `packages/facetd_annotations`, `packages/facetd`, pure-Dart packages (`facetd_tokens_core`, `facetd_tokens_jaspr`, `facetd_ui`, `facetd_ui_jaspr`, `facetd_jaspr`, `facetd_jaspr_codegen`), and `contracts/*_contract` remain 100% pure Dart (`package:flutter` and `dart:ui` strictly absent from `lib/` and `pubspec.yaml`).
3. **INV-03:**
   - `MicroIntent`, `MicroResult`, `MicroNodeAddress`, `MicroResolution<R>`, and generated semantic tokens (`SurfaceToken`, `SpacingToken`, `RadiusToken`, `TypographyToken`, `ElevationToken`, `MotionToken`) use `sealed` roots and `final` leaves; `MicroNodeAddress` leaves are `const` with `static const String nodeId`.
   - Switches across `MicroNodeSpec` (incl. `ShellNodeSpec`), `ParamType` (incl. `RegexParam`), `AclDecision`, `FacetdLoadState`, `MicroResolution<R>`, and `MatchResult` remain exhaustive.
4. **INV-04:** Feature MFEs (including `lib/`, `test/`, and `*.sandbox.g.dart`) contain zero `Color(0x...)` or `Colors.*` literals; all visuals resolve via `context.tokens.resolve*(...)`.
5. **INV-05:**
   - Every mounted MFE route uses `MicroBoundary` and builds pages via `buildPage` (not removed `handleRoute`/`onGenerateRoute`).
   - `_FaultIsolatingBoundary` / `MicroBoundary` swaps `FlutterError.onError` and `ErrorWidget.builder` only for synchronous build and restores both in `finally`.
   - Per-route child `MicroScope` disposes LIFO on route pop while the module scope survives.
6. **INV-06:**
   - Every `contracts/*` library carries `@MicroContract(name, version:)`, matching `*ContractVersion` const, and an up-to-date `contract.lock.json`.
   - Breaking contract changes bump major; additive changes bump minor.
   - MFEs declare accurate `@MicroFrontend(requires:)`; hosts enforce compatibility via `providedContracts`.
7. **INV-07:**
   - `*.descriptor.g.dart` is scanner-literal, imports only `facetd_annotations` and `*_contract`, has unique node ids (no `IdClash`), and every mount `addressId` maps to a contract `nodeId` (no `DanglingAddress`).
   - External imports of UI MFEs use `deferred as` (eager exception: `*.descriptor.g.dart`; test/sandbox files exempt). Headless MFEs with no descriptor stay eager.
   - New host composition uses `@MicroHost` (`app.host.g.dart`) and `MicroApp` rather than adding hand-written `MfeManifest` lists.

### C. Generated Code & Lock Hygiene
- Zero hand-edits to `*.tokens.g.dart`, `*.mfe.g.dart`, `*.sandbox.g.dart`, `*.descriptor.g.dart`, or `*.host.g.dart`.
- `dart run melos run codegen:check` is expected clean (`git status --porcelain -- '*.g.dart'` empty).
- `contracts/*/contract.lock.json` matches current contract AST (`facetd_lint` clean).

### D. Runtime, Navigation, ACL, Loader, Concurrency & Testing
- Route transitions inside MFEs use `MicroNavigation.of(context).push(...)` (not raw `Navigator.pushNamed`) so URLs stay synchronized.
- Nested navigators via `ShellNodeSpec` mount `ShellNavigator` with a `NodeKey`-derived restoration scope.
- Capability grants honor `CapabilityGrants.denied` precedence (deny-override) and reactive `reevaluateGrants()`.
- `FacetdLoader` backoff/retry uses injectable `FacetdClock` (`FakeFacetdClock` in tests) and respects `prefetchNear(k)` + on-demand preemption.
- `TransferableDataEnvelope` and `IsolateManager` maintain web fallback compatibility.
- Tests avoid the 5 documented `flutter_mfe` pitfalls: `warmUpFederatedLibraries` in `setUpAll`, fixed `pump(Duration)` over `pumpAndSettle` on the dashboard, inline `IsolateManager` (or `runAsync` alternation) instead of deadlocking `compute`, `find.text(...)` for `ElevatedButton.icon`, and `@Tags(['golden'])` + `loadGoldenFonts` for golden tests.
- UI screens maintain accessibility checks (`test/accessibility_test.dart` patterns, semantics labels, contrast/tap targets).

### E. Context Sync & GitHub Bus Policy
- If public symbols, invariants, contracts, scripts, or milestone statuses changed, corresponding docs/Peanuts/`.context/kanban/board.yaml` updates are included or flagged for `mfe-context-loop`.
- Branch matches `{user}/{type}/{slug}` off `integration` (`type`: `feature|fix|chore|refactor|docs|test|perf|ci|spike`), no backmerges from `main`, PR body includes bare `Closes #N` and `Part of #E` lines, and `yaml:agent-handoff` payload (`CODE_REVIEW_REQUEST`) is complete.

---

## 2. Severity Calibration

- **🔴 Blocker:** Any `INV-01..INV-07` violation, hand-edited `*.g.dart`, stale `contract.lock.json`, broken/missing test coverage on new behavior, unhandled exception path / un-restored error hook, non-exhaustive switch omission, PR target/branch policy violation, or unmitigated testing deadlock.
- **🟡 Major:** Missing edge-case test, missing accessibility verification on new UI, stale doc/Peanut/context triggered by the diff, subtle performance/memory leak (undisposed `MicroScope` / stream / notifier), or unnecessary code duplication.
- **🟢 Nit:** Naming, docstring clarity, comment polish, or minor test readability improvements.
