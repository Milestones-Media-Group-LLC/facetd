---
name: mfe-task-loop
description: Executes the full flutter_mfe EGM Task Engineering Loop — GitHub issue intake and CLAIM, Pre-Code Goldfish Plan Gate, deterministic implementation and Standard 4-Gate verification, Post-Code Goldfish Diff Review, and PR handoff with context closure.
---

# MFE Task Engineering Loop (`mfe-task-loop`)

This skill orchestrates the end-to-end **Task Engineering Loop** for `flutter_mfe`, fusing the **GitHub Work-Item Bus** (`Milestones-Media-Group-LLC/flutter_mfe`) with **Elephant-Goldfish Model (EGM)** pre-code and post-code adversarial verification gates.

## Execution Constraints (CRITICAL)

1. **GitHub Is Work-State Authority:** Use GitHub Issues (`Milestones-Media-Group-LLC/flutter_mfe`, Project #4) as truth for task ownership, `blocked_by`, and labels (`state:*`); mirror milestone state changes in `.context/kanban/board.yaml`.
2. **Branch & Worktree Hygiene:** Never work directly on `integration` or `main`. Branch `{user}/{type}/{slug}` (`type`: `feature|fix|chore|refactor|docs|test|perf|ci|spike`) off `origin/integration` in a dedicated worktree. Never backmerge `main`; use rebase-only linear history.
3. **Never Hand-Edit Generated Files:** Edit annotations, token JSON, or generators, then regenerate `*.tokens.g.dart`, `*.mfe.g.dart`, `*.sandbox.g.dart`, `*.descriptor.g.dart`, and `*.host.g.dart` in dependency order (`pre_tool_guard.py` enforces this in the harness).
4. **No Self-Review & Zero-Leak Context Firewall:** Pre-code plan gates (`Mode: PLAN`) and post-code diff gates (`Mode: DIFF`) MUST run through `mfe-goldfish-loop` using fresh `invoke_subagent` Goldfish auditors without passing parent chat transcripts or author rationalizations.
5. **Stacked Loop, FIC & 2-Strike Circuit-Breaker:** Follow [loop-engineering-patterns.md](../../resources/loop-engineering-patterns.md). Compact at phase transitions via [mfe-compact](../mfe-compact/SKILL.md) and offload long logs to `.agents/egm-artifacts/logs/`. If a verification failure or compiler/analyzer block persists across 2 distinct fix attempts, **STOP** — record the dead end in `session_ledger.md`, emit a `BLOCKER` handoff, and escalate.
6. **Bounded Outer Loop Controller (Opt-In `active_loop.json`):** For autonomous multi-step execution, arm `.agents/egm-artifacts/active_loop.json` (template in [peanut-hay-templates.md](../../resources/peanut-hay-templates.md)) so `hooks.json` (`post_tool_ledger.py` and `stop_gate.py`) tracks gates and fast `INV-01`/`INV-04` hints. **ALWAYS** set `"status": "awaiting_human"` before yielding at `mfe-resolve` or Tier L gates, and `"status": "blocked"` on a 2-strike failure.

---

## Task Tiers

- **Tier S (Point Fix / Single-Package Chore):** 1 package, zero contract/design changes, clear acceptance criteria -> Fast Plan + Standard Gate + Goldfish `DIFF` Gate.
- **Tier M (Standard Task Issue `Mxx.y`):** 1–3 packages, existing contract or new feature slice -> Full Phase T1 -> T2 (`PLAN` Goldfish Gate) -> T3 -> T4 (`DIFF` Goldfish Gate) -> T5.
- **Tier L (Unsliced Epic / Cross-MFE Architecture / Breaking `INV-06`):** Requires Stage 1 Design PR first -> Route upstream via `/egm:egm-brainstorm` -> `/egm:egm-draft` -> `/egm:egm-review` into `docs/designs/<slug>.md` (registered in `docs/designs/SITEMAP.md`), then slice into `type:task` GitHub issues before entering Phase T1.

---

## Workflow Phases

### Phase T1: Intake, Hydration, Triage & Claim
1. **Hydrate Minimal Context:** Run [mfe-elephant](../mfe-elephant/SKILL.md) for the target issue or user prompt.
2. **Discover or Inspect Issue:**
   - If no issue is specified, query claimable work:
     `gh issue list -R Milestones-Media-Group-LLC/flutter_mfe -l state:ready -l type:task`
   - Check Definition of Ready (`DoR`): all `blocked_by` issues closed, target packages/contracts/invariants clear, deterministic verification command stated.
3. **Classify Tier & Plan Intelligent Spawning (`--plan-spawn`):**
   - Run `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py [<pkg>...] --plan-spawn --mode PLAN --json` to select orchestration gear (`inline` / `invoke_subagent` / `run_workflow` / `swarm`), topological `writeWaves`, model tiers (`flash` vs `pro`), and `budgetRecommendation`.
   - If Tier L with no approved Stage 1 spec in `docs/designs/`, route upstream (`/egm:egm-brainstorm` -> `/egm:egm-draft` -> `/egm:egm-review`) and stop before writing code.
4. **Claim, Budget & Create Worktree (on GitHub task execution):**
   - Post `yaml:agent-handoff` `CLAIM` comment (template in [references/task-gates.md](references/task-gates.md)) and swap labels `state:ready` -> `state:in-progress` (exactly one `state:*` label at all times).
   - If using bounded outer-loop mode, initialize `.agents/egm-artifacts/active_loop.json` with `subagent_budget` from `budgetRecommendation`.
   - Create isolated worktree/branch `{user}/{type}/{slug}` off `origin/integration`.

### Phase T2: Pre-Code Goldfish Plan Gate (Tier M / Tier L)
1. **Write Plan Artifact:** Write `.agents/egm-artifacts/task_<id>_plan.md` using the Task Plan template in [peanut-hay-templates.md](../../resources/peanut-hay-templates.md) and conforming to [mfe-plan-standard.md](../../resources/mfe-plan-standard.md).
   - Every touched file MUST be tagged `Create`, `Modify`, `Delete`, or `Regenerate`.
   - Explicitly list affected contracts (`INV-06`), `INV-01..INV-07` safeguards, topological `writeWaves` (when parallelizing), codegen order, and testing gotchas.
2. **Run Goldfish Plan Audit:** Invoke [mfe-goldfish-loop](../mfe-goldfish-loop/SKILL.md) with `Mode: PLAN` (which uses `--plan-spawn` to select `mfe-invariant-auditor`, `mfe-plan-auditor`, `mfe-runtime-test-auditor`, plus Tier L / a11y specialists via `workflows/goldfish_review.py`).
3. **Resolve & Confirm:** Triage findings via [mfe-resolve](../mfe-resolve/SKILL.md). Proceed to Phase T3 only once all 🔴 Blockers and open design choices are resolved and approved by the human developer.
4. **FIC Checkpoint (`T2 -> T3`):** Run [mfe-compact](../mfe-compact/SKILL.md) to flush the approved plan slice and open steps to `.agents/egm-artifacts/session_ledger.md` before entering coding.

### Phase T3: Implement & Deterministic Verification Cascade
1. **Implement Strictly to Plan (`writeWaves` Isolation):**
   - Execute independent packages sequentially across `writeWaves` from `--plan-spawn`; within a multi-package wave (`parallel: true`), assign strictly disjoint package ownership (`workspace="share"` via `invoke_subagent` or `swarm` for Tier L).
   - Keep `sharedFilesGuard` files (`pubspec.yaml`, `.context/kanban/board.yaml`, `apps/host_shell/lib/app.host.g.dart`) under a single coordinator/final sequential wave, never edited concurrently.
   - Escalate to Lead Architect / Elephant on any unexpected contract conflict or plan deviation.
2. **Regenerate Derived Artifacts (Strict Order):**
   - Step A (if tokens changed): regenerate `packages/facetd_tokens_flutter` and `packages/facetd_tokens_jaspr` (`dart run build_runner build --delete-conflicting-outputs` inside each changed token package).
   - Step B (if annotations, modules, descriptors, or `@MicroHost` changed): `dart run melos run codegen`.
   - Step C (if `@MicroContract` surface deliberately changed + version bumped): `dart run packages/facetd_lints/bin/facetd_lint.dart --update-contract-locks`.
3. **Execute Deterministic Verification Cascade (Offload Verbose Logs):**
   - Offload raw logs to `.agents/egm-artifacts/logs/` when noisy; keep only failing assertions and exit codes in chat.
   - Run `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py --validate` plus targeted single-package tests first (`dart test` for pure-Dart packages; `flutter test` for Flutter packages).
   - Full **Standard 4-Gate**:
     ```bash
     dart analyze --fatal-infos
     dart run melos run test:changed
     dart run melos run lint:invariants
     dart run melos run codegen:check
     ```
   - Conditional gates when applicable:
     - `cd apps/host_shell && flutter build web` (host, router, concurrency, or deferred loading changes).
     - `dart run melos run test:goldens` (UI/token visual changes on macOS).
4. **2-Strike Blocker Circuit-Breaker & Dead-End Tracking:** If any gate fails twice on the same underlying cause, record the **Dead End / Failed Hypothesis** in `session_ledger.md` via [mfe-compact](../mfe-compact/SKILL.md), flip `active_loop.json` `"status"` to `"blocked"` (if active), inspect [references/task-gates.md](references/task-gates.md) (`BLOCKER` payload), post/output exact compiler/analyzer/test errors, and escalate.
5. **FIC Checkpoint (`T3 -> T4`):** Run [mfe-compact](../mfe-compact/SKILL.md) after the deterministic gates go green so Phase T4 starts cleanly inside the Smart Zone.

### Phase T4: Post-Code Goldfish Diff & Drift Gate (Deterministic First)
1. **Confirm Deterministic Baseline & Stage Diff Context:** Verify `resolve_context.py --validate` and the Standard 4-Gate already passed (`Deterministic First, Probabilistic Second`), then write a concise diff manifest (branch, base `origin/integration`, `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py --diff origin/integration`, `git diff --stat origin/integration...HEAD`, changed files, and gate exit codes) to `.agents/egm-artifacts/task_<id>_diff_context.md`.
2. **Run Goldfish Diff Audit (`--plan-spawn`):** Invoke [mfe-goldfish-loop](../mfe-goldfish-loop/SKILL.md) with:
   - `Mode: DIFF`
   - `TargetFile`: `.agents/egm-artifacts/task_<id>_diff_context.md`
   - `GoldfishContext`: changed files, affected contract files, and `.agents/egm-artifacts/task_<id>_plan.md`
   - Let `resolve_context.py --plan-spawn --diff origin/integration --mode DIFF` select the risk-weighted reviewers, `flash`/`pro` tiers, and `workflows/goldfish_review.py`.
3. **Resolve & Re-Verify:** Resolve findings via [mfe-resolve](../mfe-resolve/SKILL.md). If any code or `*.g.dart` file changed during remediation, re-run the Standard 4-Gate before proceeding.

### Phase T5: PR Handoff, Superseded-PR Check & Context Closure
1. **Linear History & Superseded Check:**
   - Confirm branch has no backmerges from `main`; rebase onto `origin/integration` if behind (`git rebase origin/integration`).
   - Verify branch name matches `{user}/{type}/{slug}` per `.github/workflows/pr-policy.yml`.
   - Check if any older PR is superseded (change already on trunk or merging would revert trunk); follow the Superseded-PR rule in [references/task-gates.md](references/task-gates.md).
2. **Prepare PR & `CODE_REVIEW_REQUEST` Handoff:**
   - Format PR body per `.github/pull_request_template.md`: bare `Closes #N` line, bare `Part of #E` line, invariant checklist, and exact verification output.
   - Set label `state:code-review` and post `yaml:agent-handoff` `CODE_REVIEW_REQUEST`.
3. **On Merge / Closure:**
   - Record `DONE` handoff (`merged_commit`), verify `state:done`, promote newly unblocked downstream issues to `state:ready`, update `.context/kanban/board.yaml` if milestone state changed, and run [mfe-context-loop](../mfe-context-loop/SKILL.md) in `sync` mode for touched packages.
