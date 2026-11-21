# Guarded Kanban Lifecycle

GitHub Issues (`Milestones-Media-Group-LLC/flutter_mfe`, Project #4) are the live task-level source of truth; [`.context/kanban/board.yaml`](../kanban/board.yaml) maintains the local milestone state, epic links, verification notes, and session continuity evidence.

## Lifecycle States & GitHub Label Mapping

| Local Board State | GitHub Label | Meaning & Entry Gate |
| --- | --- | --- |
| `BACKLOG` | `state:backlog` | Captured milestone or task awaiting refinement and dependency checks. |
| `READY` | `state:ready` | Scope, acceptance criteria, dependencies (`blocked_by` all closed/`DONE`), and deterministic verification commands are explicit. |
| `IN_PROGRESS` | `state:in-progress` | Dependencies satisfied, `CLAIM` posted (or local owner assigned), active work branch off `integration`. |
| `CODE_REVIEW` | `state:code-review` | Implementation & local verification complete; PR open against `integration`; `CODE_REVIEW_REQUEST` posted. |
| `DONE` | `state:done` | Acceptance criteria met, Standard Gate green on the merged commit, `.context/` updated if boundaries/contracts changed. |
| `BLOCKED` | `state:blocked` | Concrete impediment recorded (`BLOCKER` handoff or `blockers` entry) with exact analyzer/test output and remediation path. |

```text
BACKLOG ──► READY ──► IN_PROGRESS ──► CODE_REVIEW ──► DONE
  │           │            │               │
  └───────────┴────────────┴───────────────┴──► BLOCKED (returns to prior state once resolved)
```

Failed code review transitions `CODE_REVIEW` back to `IN_PROGRESS`. Superseded PRs return the issue from `state:code-review` to `state:ready` per [workflow.md](workflow.md).

## Definition of Ready (`DoR`)

- Target packages, affected contracts (`contracts/registry.yaml`), and invariants (`INV-01..INV-07`) are identified.
- All prerequisite `depends_on` / `blocked_by` items are `DONE` / closed.
- Deterministic acceptance criteria and verification command(s) are stated.

## Definition of Done (`DoD`)

- Standard Gate passes with zero errors: `dart analyze --fatal-infos`, `dart run melos run test:changed`, `dart run melos run lint:invariants`, `dart run melos run codegen:check`.
- Any contract change includes an appropriate semver bump (`INV-06`) and updated `contract.lock.json`.
- Any UI/visual change on macOS updates or verifies `dart run melos run test:goldens`.
- Verification output and next actions are recorded on the GitHub Issue / PR and mirrored in [`.context/kanban/board.yaml`](../kanban/board.yaml) when milestone state changes.
