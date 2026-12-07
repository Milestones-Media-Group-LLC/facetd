---
name: mfe-compact
description: Executes Frequent Intentional Compaction (FIC) for flutter_mfe by flushing verified progress, Dead-End failed hypotheses, active context slice, and exact next atomic step into externalized ledger and handoff artifacts for stateless resumption.
---

# MFE Frequent Intentional Compaction (`mfe-compact`)

This skill keeps long-running `flutter_mfe` sessions inside the ~40% **Smart Zone** by compacting noisy conversation history into crisp, deterministic disk artifacts (`.agents/egm-artifacts/session_ledger.md`, `active_loop.json`, and `handoff_<task>.md`).

## When to Trigger

- At major task phase transitions (`T1/T2 -> T3`, `T3 -> T4`, `T4 -> T5`).
- After noisy `flutter test`, `build_runner`, or multi-package `mfe-context-loop` runs.
- After hitting a failed test/analyzer cycle (to log the **Dead End / Failed Hypothesis** before trying a second approach or starting a fresh session).
- Before recommending `/compact` or resetting into a fresh Ralph / Goldfish session.

---

## Workflow

### Step 1: Gather Grounded Workspace State
1. Inspect current repo state in minimal commands:
   - `git status --short`
   - `git diff --stat origin/integration...HEAD`
   - `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py --diff origin/integration`
2. Read any existing `.agents/egm-artifacts/session_ledger.md` and `.agents/egm-artifacts/active_loop.json` (if present).
3. Offload any large raw command logs in context to `.agents/egm-artifacts/logs/` rather than carrying verbatim terminal dumps forward.

### Step 2: Update `.agents/egm-artifacts/session_ledger.md`
Write/update `.agents/egm-artifacts/session_ledger.md` matching Section 6 of [peanut-hay-templates.md](../../resources/peanut-hay-templates.md):
- **Task / Issue Anchor:** Task ID, GitHub issue `#N`, Epic `#E`, branch name, current phase (`T1..T5` or `CONTEXT`).
- **JIT Context Slice:** Affected packages, contracts (`INV-06`), active invariants, codegen order, and test gotchas from `resolve_context.py`.
- **Completed Verified Steps:** Concrete file paths + verification commands that already passed.
- **Dead Ends / Failed Hypotheses (DO NOT REPEAT):** Every attempted fix that failed, its exact error signature, and why it was ruled out.
- **Open Decisions / Escalations:** Unresolved human/design questions.
- **Next Atomic Step:** Exact single next action and command to run after compaction.

### Step 3: Synchronize `active_loop.json` (If Present)
If `.agents/egm-artifacts/active_loop.json` exists:
- Update `phase`, `required_gates`, and `last_compacted_at`.
- Never leave `status: "active"` if waiting for human confirmation; set `status: "awaiting_human"` or `"paused"` cleanly.

### Step 4: Write Stateless Resumption Handoff (`handoff_<task>.md`)
Write `.agents/egm-artifacts/handoff_<task>.md` matching Section 8 of [peanut-hay-templates.md](../../resources/peanut-hay-templates.md) so a brand-new, zero-history Elephant session can resume in one step by reading ONLY `session_ledger.md` and the listed entry files.

### Step 5: Concise Confirmation
Output <= 10 lines in chat linking `.agents/egm-artifacts/session_ledger.md` and `.agents/egm-artifacts/handoff_<task>.md`, state the exact Next Atomic Step, and recommend running `/compact` if the current chat history is long.
