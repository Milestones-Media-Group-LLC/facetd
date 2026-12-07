# MFE EGM Templates (Peanuts, Hay & Loop Artifacts)

Reusable structural templates for `mfe-context-loop`, `mfe-task-loop`, `mfe-goldfish-loop`, and `mfe-resolve`.

---

## 1. Component Package Peanut Template (`<pkg>/README.md`)

Use for leaf packages under `packages/*`, `contracts/*`, `features/*`, and `apps/*`:

```markdown
# `<package_name>`

## Overview
[2-4 sentences explaining the package's architectural role in the flutter_mfe DAG.]

## Package Layer & Dependencies
- **Layer:** [pure-dart-foundation | domain-contract | flutter-runtime | flutter-concurrency | design-system | build-codegen | static-analysis-cli | headless-feature-mfe | ui-feature-mfe | host-application]
- **Workspace Dependencies:** [`pkg_a`, `pkg_b` | None]

## Public Interface
- `[lib/<entry>.dart:SymbolName]` — [Factual 1-line summary]
- `[lib/src/<file>.dart:SymbolName]` — [Factual 1-line summary]

## Contracts Owned & Consumed
- **Owns:** [`<contract_name>@<version>` (`contract.lock.json`) | None]
- **Consumes:** [`<contract_name>` (`^<version>`) | None]

## Enforced Invariants
- **`INV-0X`:** [Exact invariant and where enforced/satisfied in this package, or `None`]

## Side Effects & Generated Artifacts
- **Runtime Side Effects:** [Isolate spawning, DI registration, global error-hook swap in `MicroBoundary`, file/bus events, or `None`]
- **Generated Artifacts:** [`*.mfe.g.dart` / `*.descriptor.g.dart` / `*.sandbox.g.dart` / `*.host.g.dart` / `*.tokens.g.dart` / `contract.lock.json` | `None`]

## Verification
- Unit/Widget Tests: `<exact command>`
- Invariants / Codegen: `<exact command>`
```

---

## 2. Workspace / Layer Blueprint Hay Template (`<dir>/README.md`)

Use for parent directories (`packages/README.md`, `contracts/README.md`, `features/README.md`, `apps/README.md`, or root blueprint rolls):

```markdown
# `<directory_name>` Blueprint

## System Overview
[High-altitude architectural overview of this subsystem and its boundary rules.]

## Subdirectories & Boundaries
- [`<child_pkg>`](./<child_pkg>/README.md) — [1-line contract/role summary; link ONLY to files verified to exist on disk]

## Global Invariants
- [System-wide INV-01..INV-07 constraints crossing child boundaries]

## Cross-Package Flows & Codegen Order
- [Brief description of bus/contract/codegen ordering across children]

## System Verification
- `dart analyze --fatal-infos`
- `dart run melos run test:changed`
- `dart run melos run lint:invariants`
- `dart run melos run codegen:check`
```

---

## 3. Task Implementation Plan Artifact (`.agents/egm-artifacts/task_<id>_plan.md`)

```markdown
# Task Plan: <Task ID / Issue #N> — <Title>

- **Branch:** `<user>/<type>/<slug>` (base: `origin/integration`)
- **Author / Agent ID:** `<user>-<provider>-<model>-<compute>`
- **Tier:** [Tier S | Tier M | Tier L]
- **GitHub Issue / Epic:** `#N` (Part of `#E`)

## 1. Scope & Target Packages
- [Exact packages from the 12-package DAG]

## 2. Affected Contracts & Semver Plan (INV-06)
- [Contracts touched, breaking vs additive classification, semver bump, lock update needed?]

## 3. Applicable Invariants (INV-01..INV-07)
- [Invariant -> concrete compliance mechanism]

## 4. Explicit File Change Matrix

| Action | Path | Rationale |
| :--- | :--- | :--- |
| Create / Modify / Delete / Regenerate | `<workspace-relative path>` | [What changes and why] |

## 5. Codegen & Lock Regeneration Order
1. [Exact ordered commands, or `N/A`]

## 6. Runtime, Concurrency & Test Risk Mitigations
- [Applicable testing gotchas, fault isolation, ACL/router/loader edge cases]

## 7. Deterministic Verification Commands
- Targeted: `<command>`
- Standard Gate: `dart analyze --fatal-infos && dart run melos run test:changed && dart run melos run lint:invariants && dart run melos run codegen:check`
- Conditional: [macOS goldens / `flutter build web` if applicable]

## 8. Re-Plan & Escalation Triggers
- [Conditions requiring escalation to Lead Architect / Elephant]
```

---

## 4. Drift Report Artifact (`.agents/egm-artifacts/{YYYY-MM-DD}_mfe_drift_report.md`)

```markdown
# MFE Context Drift Report — {YYYY-MM-DD}

**Target Scope:** `<paths or full workspace>`
**Baseline Ref:** `<git branch / HEAD sha>`

## Summary
- **Documents Scanned:** N
- **Findings:** Blocker: X | Major: Y | Nit: Z

## `<DOC_PATH>`

- [🔴 Blocker | 🟡 Major | 🟢 Nit] **Scope:** `<lines or heading>` — <Specific discrepancy comparing doc claim vs live `[file:symbol]` or CI/GitHub truth. Or `No drift detected.`>
```

---

## 5. Goldfish Review Report Artifact (`.agents/egm-artifacts/mfe_goldfish_review_report.md`)

```markdown
# MFE Goldfish Review Report

- **Mode:** `[PLAN | DIFF | CONTEXT]`
- **Round:** `R`
- **Target:** `<TargetFile>` (`<SemanticTarget / LineRange>`)

## Reviewer Status

| Reviewer | Status |
| :--- | :--- |
| `mfe-invariant-auditor` | completed / not run |
| `mfe-runtime-test-auditor` | completed / not run |
| `mfe-plan-auditor` | completed / not run |
| `mfe-drift-auditor` | completed / not run |

## Prioritized Findings (Blockers -> Major -> Nits)

### `[<reviewer>-<round>-<n>]` <Issue Name> — Severity: [Blocker | Major | Nit]
- **Reviewer Lens:** `<agent-name>`
- **Affected Scope:** `<file:line or section header>`
- **Invariant / Standard Ref:** `<INV-0X | Section>`
- **Discrepancy Description:** <Precise technical or compliance gap>
- **Rationale & Recommendation:** <Objective reason and concrete fix>
```

---

## 6. Session Ledger (`.agents/egm-artifacts/session_ledger.md`)

Externalized memory for **Frequent Intentional Compaction (FIC)** (`mfe-compact`) and stateless session handoffs:

```markdown
# MFE Session Ledger

- **Task / Issue:** `<Mxx.y / #N>` (Part of `#E`)
- **Branch:** `<user>/<type>/<slug>` (base: `origin/integration`)
- **Phase:** `[T1 | T2 | T3 | T4 | T5 | CONTEXT]`
- **Updated:** `<ISO-8601 UTC>`

## JIT Context Slice (`resolve_context.py`)
- **Packages:** `<pkg_1, pkg_2>`
- **Contracts (`INV-06`):** `<contract@version>`
- **Invariants:** `<INV-01..INV-07 subset>`
- **Codegen Order:** `<ordered package paths or None>`

## Completed & Verified
- `<path/file.dart>` — `<change summary>` (Verified by: `<exact command>`)

## Dead Ends / Failed Hypotheses (DO NOT REPEAT)
- **Attempt 1:** `<what was tried>` -> **Error:** `<exact failure line>` -> **Ruled Out Because:** `<root cause>`

## Open Decisions / Escalations
- `<Question awaiting human or Lead Architect, or None>`

## Verification Evidence
| Gate | Status | Log / Note |
| :--- | :--- | :--- |
| `resolve_context.py --validate` | pass / fail / pending | `<summary>` |
| `dart analyze --fatal-infos` | pass / fail / pending | `<summary>` |
| `dart run melos run test:changed` | pass / fail / pending | `<summary>` |
| `dart run melos run lint:invariants` | pass / fail / pending | `<summary>` |
| `dart run melos run codegen:check` | pass / fail / pending | `<summary>` |

## Exact Next Atomic Step
1. `<Single concrete command or edit to execute next>`
```

---

## 7. Active Loop Contract (`.agents/egm-artifacts/active_loop.json`)

Opt-in machine-readable state file read by `.agents/plugins/flutter-mfe-egm/hooks.json` (`post_tool_ledger.py` & `stop_gate.py`). Delete or set `"status": "completed"` / `"awaiting_human"` / `"blocked"` when not running an autonomous loop:

```json
{
  "task_id": "M18.x",
  "mode": "task",
  "phase": "T3",
  "status": "active",
  "iteration": 0,
  "max_iterations": 5,
  "consecutive_command_failures": 0,
  "subagent_budget": {
    "max_spawns_per_round": 6,
    "max_total_spawns": 18,
    "spawns_used": 0
  },
  "fast_hints": [],
  "required_gates": {
    "context_validate": "pending",
    "analyze": "pending",
    "test_changed": "pending",
    "lint_invariants": "pending",
    "codegen_check": "pending",
    "goldfish_review": "pending"
  }
}
```

Valid `status` values: `"active"` | `"awaiting_human"` | `"blocked"` | `"paused"` | `"completed"`.

---

## 8. Compacted Session Handoff (`.agents/egm-artifacts/handoff_<task>.md`)

Minimal bootstrap prompt for resuming in a clean context window:

```markdown
# Stateless Session Handoff — `<Task ID>`

1. Read `.agents/egm-artifacts/session_ledger.md` first (do NOT re-read closed/unrelated packages).
2. Re-hydrate JIT slice if needed:
   `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py --diff origin/integration`
3. Respect every entry under **Dead Ends / Failed Hypotheses** without retrying them.
4. Execute **Exact Next Atomic Step** from `session_ledger.md`.
```
