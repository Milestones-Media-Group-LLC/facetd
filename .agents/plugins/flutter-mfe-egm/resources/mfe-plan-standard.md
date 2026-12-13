# MFE Implementation Plan Audit Standard (`Mode: PLAN`)

This standard governs pre-code implementation plans (`task_<id>_plan.md`) and design documents (`docs/designs/<slug>.md`) for `flutter_mfe`. Goldfish reviewers (`mfe-invariant-auditor`, `mfe-plan-auditor`, `mfe-runtime-test-auditor`) audit against these criteria before any Dart code is written.

---

## 1. Required Plan Sections

Every implementation plan MUST contain the following concrete sections:

1. **Scope & Target Packages:** Exact list of affected packages from the workspace DAG (`apps/host_shell`, `packages/{mfe_annotations,mfe_core,mfe_codegen,mfe_tokens_core,mfe_tokens_flutter,mfe_tokens_jaspr,mfe_concurrency,mfe_lints}`, `contracts/{checkout_contract,catalog_contract}`, `features/{checkout_mfe,catalog_mfe,receipt_mfe}`) or new packages to register in root `pubspec.yaml`.
2. **Affected Contracts & Semver Plan (`INV-06`):** Which `contracts/*` libraries (`@MicroContract`, `*ContractVersion`), sealed types (`MicroIntent`, `MicroResult`, `MicroNodeAddress`), route constants, or token categories change; whether the change is breaking (major bump) or additive (minor bump); and whether `contract.lock.json` must be regenerated.
3. **Applicable Invariants (`INV-01..INV-07`):** Explicit mapping of how the planned design preserves every invariant that touches the scoped layer(s).
4. **Explicit File Change Matrix:** Complete table or list of every file touched, each explicitly tagged with **`Create`**, **`Modify`**, **`Delete`**, or **`Regenerate`** (`*.g.dart`, `contract.lock.json`, golden PNGs) plus a 1-line rationale per file.
5. **Codegen & Contract-Lock Order:** Exact execution sequence when generators or tokens change:
   1. Regenerate `packages/mfe_tokens_flutter` and `packages/mfe_tokens_jaspr` first if token schemas/JSON change.
   2. Run `dart run melos run codegen` across `mfe_codegen` consumers (`features/*_mfe`, `apps/host_shell`).
   3. Run `dart run packages/mfe_lints/bin/mfe_lint.dart --update-contract-locks` after deliberate `@MicroContract` semver bumps.
6. **Runtime, Concurrency & Test Risk Mitigations:** Explicit handling of `MicroBoundary` error isolation & hook restoration, `MicroScope` LIFO disposal, deferred chunk loading (`MfeLoader`, `MfeClock`), ACL deny-override (`CapabilityGrants.denied` / `reevaluateGrants`), web portability (`usePathUrlStrategy`, `TransferableDataEnvelope` web fallback), and the 5 `flutter_mfe` testing gotchas (`warmUpFederatedLibraries`, perpetual dashboard spinner fixed pumps, inline `IsolateManager` vs `compute` fake-async deadlock, `ElevatedButton.icon` finder, macOS `@Tags(['golden'])` + `loadGoldenFonts`).
7. **Deterministic Verification Commands:** Exact targeted unit/widget tests, Standard 4-Gate (`dart analyze --fatal-infos`, `dart run melos run test:changed`, `dart run melos run lint:invariants`, `dart run melos run codegen:check`), and conditional gates (`flutter build web` in `apps/host_shell`, `dart run melos run test:goldens`).
8. **Re-Plan & Escalation Triggers:** Explicit conditions under which the implementer stops and escalates to the Lead Architect / Elephant (e.g., unexpected `INV-06` breaking surface change, cross-package contract conflict, twice-failing verification).

---

## 2. Severity Calibration Rules

- **🔴 Blocker:**
  - Unmade design decisions left to the implementer (e.g., "choose an appropriate state mechanism", ambiguous API signature, unspecified error-handling behavior, or unchosen storage/lifecycle strategy).
  - Planned violation of `INV-01..INV-07` (e.g., cross-MFE package import, Flutter import in `mfe_annotations`/`contracts/*`, non-sealed intent/result/address hierarchy, hardcoded `Color(0x...)`/`Colors.*` in `features/*_mfe`, unguarded route missing `MicroBoundary`, non-deferred UI MFE import, missing `MicroContract` semver bump for breaking changes).
  - Plan proposes hand-editing generated files (`*.tokens.g.dart`, `*.mfe.g.dart`, `*.sandbox.g.dart`, `*.descriptor.g.dart`, `*.host.g.dart`) instead of changing inputs/generators and running `codegen`.
  - Plan uses removed legacy pageless hooks (`MicroAppModule.handleRoute` or `onGenerateRoute`) or introduces new hand-written `MfeManifest` wiring where `@MicroHost` graph composition applies.
  - Missing verification gate or missing disjoint file ownership for parallel subagent execution.
- **🟡 Major:**
  - File change list omits explicit `Create` / `Modify` / `Delete` / `Regenerate` tags (report **once** per plan, not repeated for every path).
  - Missing new-package registration in root `pubspec.yaml` (`workspace:` list + `resolution: workspace`).
  - Missing codegen order (`mfe_tokens_flutter` / `mfe_tokens_jaspr` before `features/*_mfe`) or missing `contract.lock.json` regeneration step when contracts change.
  - Missing handling of applicable `flutter_mfe` testing gotchas (e.g., adding deferred host integration tests without `setUpAll(warmUpFederatedLibraries)`, or `compute` inside fake-async widget tests).
  - Unnecessary abstraction or duplicate helper proposed where `mfe_annotations`, `mfe_core`, or `mfe_codegen` already provide the primitive (YAGNI).
- **🟢 Nit:**
  - Minor formatting, missing file path hyperlink, or redundant wording that does not create ambiguity.

---

## 3. Anti-False-Positive Rule

- **Proposed files are NOT missing-file findings.** An implementation plan lists files tagged `Create` that do not yet exist on disk. Only flag non-existent references when the plan cites an existing file, symbol, or command as current codebase state and it does not exist.
