---
name: mfe-goldfish-loop
description: Runs the flutter_mfe EGM Goldfish multi-lens adversarial review loop across PLAN, DIFF, or CONTEXT modes using fresh zero-context subagents, convergence rules, and human-gated Elephant resolution.
---

# MFE Goldfish Review Loop (`mfe-goldfish-loop`)

This skill orchestrates the stateless **Goldfish** multi-lens audit loop for `flutter_mfe`. Fresh subagents review plans, diffs, or documentation with zero conversation history, then hand consolidated findings back to the **Elephant** (`mfe-resolve`).

## Delegation & Context Firewall Invariants (MANDATORY)

1. **Fresh-Context Goldfish Delegation:** A Goldfish review MUST run in fresh, zero-history subagent sessions via `invoke_subagent` (`mfe-review-synthesizer` for hierarchical dispatch, or direct parallel dispatch when nested subagents are unsupported). If subagent spawning is unavailable, **STOP immediately** and report to the user.
2. **Goldfish Context Firewall (Zero-Leak Prompting):** Supply ONLY `Mode`, `TargetFile`, `LineRange` / `SemanticTarget`, mapped standard path, and `GoldfishContext` file paths. **NEVER** leak parent Elephant chat history, author justifications (*"we chose X because..."*), or leading questions into Goldfish prompts.
3. **Deterministic First, Probabilistic Second:**
   - Before `Mode: DIFF` Goldfish review: verify the Standard 4-Gate (`dart analyze --fatal-infos`, `test:changed`, `lint:invariants`, `codegen:check`) and `resolve_context.py --validate` ran first.
   - Before `Mode: CONTEXT` Goldfish review: run `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py --validate` first.
4. **Strict Return Budgets:** Synthesizers return <= 25 lines + `.agents/egm-artifacts/` report path; reviewers report concrete `[file:symbol]` findings only (see [loop-engineering-patterns.md](../../resources/loop-engineering-patterns.md)).

## Inputs

- **`Mode`**: `PLAN` | `DIFF` | `CONTEXT`
- **`TargetFile`**: Workspace-relative path to the plan, diff manifest, or primary document under review (e.g., `.agents/egm-artifacts/task_M18_plan.md`).
- **`SemanticTarget`**: Target header/line-range selector or `full file`.
- **`Reviewers`** (Optional): Custom list of `mfe-*` subagents. Defaults by mode:
  - `PLAN`: `[mfe-invariant-auditor, mfe-plan-auditor, mfe-runtime-test-auditor]` -> [mfe-plan-standard.md](../../resources/mfe-plan-standard.md)
  - `DIFF`: `[mfe-invariant-auditor, mfe-runtime-test-auditor, mfe-drift-auditor, mfe-plan-auditor]` -> [mfe-diff-standard.md](../../resources/mfe-diff-standard.md)
  - `CONTEXT`: `[mfe-drift-auditor, mfe-invariant-auditor]` -> [mfe-context-standard.md](../../resources/mfe-context-standard.md)
- **`GoldfishContext`**: Explicit reading list of live Dart source files, contracts, `contract.lock.json`, workflows, and plans needed to ground the audit. Never pass chat transcripts.
- **`OutputPath`** (Optional): Artifact path (default `.agents/egm-artifacts/mfe_goldfish_review_report.md`; `CONTEXT` drift mode defaults to `.agents/egm-artifacts/{YYYY-MM-DD}_mfe_drift_report.md`).

---

## Execution Workflow

### Step 1: Intelligent Spawn Planning & Configuration
1. Verify `Mode`, `TargetFile`, and `GoldfishContext` (an empty list explicitly supplied counts as provided). If `TargetFile` is missing, prompt in plain chat (never `ask_question` for free-form paths) and end your turn.
2. Compute the risk-weighted reviewer roster, model tiers (`flash` vs `pro` escalation), and orchestration gear deterministically:
   ```bash
   python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py [<pkg>...] [--diff origin/integration] --plan-spawn --mode <MODE> --round <R> --json
   ```
   Use explicit user-supplied `Reviewers` to override when provided; otherwise bind the planned roster and mapped standard (`../../resources/mfe-*-standard.md`).

### Step 2: The Iterative Sharpening Loop (Rounds `1..5`)

#### 2.1 Unconditional Target Re-Resolution
Before EVERY round, unconditionally re-read `TargetFile` (and re-run `git diff --stat origin/integration...HEAD` if `Mode: DIFF`) to capture updated line bounds after prior edits.

#### 2.2 Parallel Goldfish Swarm Execution (3-Gear Routing)
1. **Preferred Gear 2 in Antigravity (`len(reviewers) >= 2`):** Execute `run_workflow` with `ScriptPath: ".agents/plugins/flutter-mfe-egm/workflows/goldfish_review.py"` passing `Args`:
   `{"mode": "<MODE>", "target_file": "<TargetFile>", "targets": [...], "round": <R>, "escalate": <bool>, "goldfish_context": [...], "settled_ids": [...], "output_path": "<OutputPath>"}`.
   The workflow runs `--plan-spawn`, dispatches isolated `workspace="inherit"` reviewers in `parallel()` with strict JSON schema validation (`finish`), retries any failed reviewer once (`not run` on double failure), deduplicates findings, evaluates `clean_round`, and writes `.agents/egm-artifacts/mfe_goldfish_review_report.md`.
2. **Gear 1 / Non-Workflow Fallback (`len(reviewers) == 1` or non-Antigravity harnesses):** Spawn `mfe-review-synthesizer` (or each planned reviewer in `invoke_subagent` directly with `Workspace: "inherit"` and zero transcript leakage), supplying strictly `Mode`, `TargetFile`, `LineRange` / `SemanticTarget`, exact standard path (`../../resources/mfe-*-standard.md`), exact `GoldfishContext` paths, `Round`, and `OutputPath`.
3. **Failed Reviewers Rule:** Any reviewer that times out, errors, or returns no report did **not** review. Retry it once. If it fails again, record `not run` in the **Reviewer Status** table. A `not run` reviewer **blocks** a clean round and must never count as zero findings.
4. Assign stable IDs (`<reviewer>-r<round>-<n>`) to every consolidated finding and preserve exact severities (`Blocker`, `Major`, `Nit`).

#### 2.3 Evaluate Clean Round / Convergence / Churn BEFORE Applying Fixes
Check the raw consolidated output of Round `R` using these deterministic loop rules:
- **Settled Findings:** Findings previously `CONTEST`ed or explicitly accepted as risk (`DECLINE` / accepted trade-off) stay in a settled set across rounds. If a later reviewer raises the exact same settled issue at the same scope, keep it settled and do not reopen.
- **Fixed Findings:** An applied fix does NOT settle a finding. If a later round finds the same defect at the same scope, the fix failed or regressed -> **reopen** it.
- **Clean Round:** Round `R` has zero non-settled 🔴 Blocker or 🟡 Major findings AND zero `not run` reviewers. (🟢 Nits do not block a clean round.)
- **Converged:** **Two consecutive clean rounds** (one clean round is insufficient because stateless Goldfish sampling varies across rounds).
- **Round Cap:** Maximum **5 rounds**.
- **Churn Detection:** A new Blocker/Major appears at the exact scope of an applied fix where reverting the prior fix would resolve it.

If **Converged**, proceed to Step 3.
If **Cap (5 rounds)** or **Churn** is reached, write a concise summary of remaining open findings by severity and ask the user one `ask_question` gate (`len(questions) == 1`, `is_multi_select: false`) to: accept open risks and proceed, continue past cap, or return to planning/drafting.

#### 2.4 Elephant Resolution & Mandatory Turn-Taking Boundary
If Round `R` is not yet converged:
1. Hand off `TargetFile`, updated `LineRange`, `Mode`, and `FindingsList` to [mfe-resolve](../mfe-resolve/SKILL.md).
2. `mfe-resolve` writes `.agents/egm-artifacts/mfe_resolution_report.md`, presents the interactive resolution gate in chat, and **yields execution with zero tool calls**.
3. **CRITICAL:** Stay idle across human turns. Only loop back to **Step 2.1** for Round `R+1` after the human completes resolution (and any approved fixes are applied).

### Step 3: Loop Completion
Report completion concisely in chat with:
- Total rounds run and exit state (`converged` | `accepted at cap` | `halted`)
- Exact path to `.agents/egm-artifacts/mfe_goldfish_review_report.md` (or drift report)
- Next step in [mfe-task-loop](../mfe-task-loop/SKILL.md) or [mfe-context-loop](../mfe-context-loop/SKILL.md)
