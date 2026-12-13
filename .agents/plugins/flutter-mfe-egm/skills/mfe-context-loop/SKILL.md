---
name: mfe-context-loop
description: Runs the flutter_mfe EGM Context Engineering Loop — bottom-up Peanuts & Hay README generation, Goldfish drift detection against live code and GitHub, and human-gated Elephant resolution. Use when bootstrapping package context, auditing doc drift, or syncing context after PRs merge.
---

# MFE Context Engineering Loop (`mfe-context-loop`)

This skill drives the **Context Engineering Loop** for `flutter_mfe`: keeping package-level Peanuts (`<pkg>/README.md`), subsystem Hay blueprints (`README.md`, `docs/designs/SITEMAP.md`), and workspace context docs (`AGENTS.md`, `CLAUDE.md`, `.context/kanban/board.yaml`) continuously grounded in live Dart source code and GitHub state.

## Execution Constraints (CRITICAL)

1. **Documentation & Context Scope Only:** NEVER modify `.dart` source code, `.g.dart` generated files, or `contract.lock.json` inside this loop. If a drift check reveals a bug in code rather than docs, route it to `mfe-task-loop` or file a GitHub issue.
2. **VCS Isolation:** NEVER run `git commit` or `git add`. Leave file edits in the active worktree for human review.
3. **Artifact-First Delivery:** Write drift reports and review artifacts under `.agents/egm-artifacts/` using [peanut-hay-templates.md](../../resources/peanut-hay-templates.md). Do not dump large reports directly into chat.
4. **No Self-Review (Goldfish Requirement):** Drift audits MUST be run via stateless `invoke_subagent` Goldfish reviewers (`mfe-drift-auditor`, `mfe-invariant-auditor`) or `mfe-review-synthesizer`. If subagent delegation is unavailable in the harness, stop and report the gap.
5. **EGM Plain-English & Anti-Sycophancy Standard:** Use direct, verifiable statements grounded in `[file:symbol]` citations. No promotional adjectives (*seamless*, *robust*), no flattery, no polite apologies.
6. **Multi-Package Write Safety Gate:** Before writing or overwriting 6 or more package `README.md` Peanuts across the workspace, present a single `ask_question` confirmation (`len(questions) == 1`, `is_multi_select: false`) and wait for approval.

## Modes

- **`bootstrap`** — Generate or update Peanuts (`<pkg>/README.md`) and Hay (`packages/README.md`, `contracts/README.md`, `features/README.md`, `apps/README.md`) bottom-up using parallel `mfe-context-scout` subagents.
- **`drift`** — Read-only Goldfish audit comparing `AGENTS.md`, `CLAUDE.md`, `.context/kanban/board.yaml`, `CHANGELOG.md`, `.context/system/architecture.md`, `.context/orchestration/workflow.md`, `docs/designs/**`, and existing Peanuts against live code.
- **`sync`** — Post-PR targeted context update for changed packages only (`git diff origin/integration...HEAD`), refreshing affected Peanuts, `docs/designs/SITEMAP.md`, and `.context/kanban/board.yaml` before running a quick drift check.
- **`full`** — Run `bootstrap` -> `drift` -> `mfe-resolve`.

---

## Workflow

### Step 0: Deterministic Pre-Flight (`resolve_context.py --validate`)
Before spawning any LLM Goldfish reviewers (**Deterministic First, Probabilistic Second**):
```bash
python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py --validate
```
This instantaneously catches workspace membership drift in `pubspec.yaml`, missing files in `context-graph.json`, `contract.lock.json` / `@MicroContract` version skew, and broken relative Markdown links. Record any deterministic failures directly into the drift findings before invoking `mfe-drift-auditor`.

### Step 1: Intake & Mode Selection
1. Determine `mode` (`bootstrap`, `drift`, `sync`, or `full`) and target scope (single package, layer directory, or full workspace). If omitted, default to confirming `mode` with a single `ask_question` gate (`len(questions) == 1`, `is_multi_select: false`).
2. Hydrate minimal layer rules with [mfe-elephant](../mfe-elephant/SKILL.md).
3. In long multi-package `bootstrap` or `full` runs, checkpoint progress after Step 2 into `.agents/egm-artifacts/session_ledger.md` via [mfe-compact](../mfe-compact/SKILL.md) before entering Step 3 Goldfish audits so the Elephant stays in the ~40% Smart Zone.

### Step 2: Bottom-Up Peanuts & Hay Extraction (`bootstrap` | `sync` | `full`)
Skip this step in `drift` mode.

1. **Discover Package Scope:** Map only target source packages (`apps/*`, `packages/*`, `contracts/*`, `features/*`), skipping `.dart_tool/`, `build/`, `.git/`, `.claude/`, and `test/`-only folders.
   - If the target write scope covers >= 6 packages in `bootstrap` / `full`, ask for confirmation via `ask_question` before spawning package scouts or writing files.
2. **Spawn Topological Parallel Read-Only Scouts:**
   - **Preferred Gear 2 for >= 3 packages (`run_workflow`):** Run `ScriptPath: ".agents/plugins/flutter-mfe-egm/workflows/peanuts_bootstrap.py"` with `Args: {"packages": [...], "model": "flash"}`. It partitions packages into topological dependency waves (`pipeline(waves, ...)` -> `parallel(..., scout)`), runs `mfe-context-scout` (`model="flash"`, strict Peanut JSON schema) with bottom-up dependency export propagation, retries failed scouts once, and writes extracts under `.agents/egm-artifacts/peanuts_extract/`.
    - **Gear 1 Fallback (1–2 packages or non-Antigravity harnesses):** Partition target packages by architectural layer (`contracts/`, `packages/`, `features/`, `apps/`) and invoke `mfe-context-scout` (`invoke_subagent`, `Workspace: "inherit"`) directly in parallel per package (or per ~1,500-line chunk for `facetd_flutter` / `facetd_codegen`).
3. **Apply EGM Correction & Modification Policy:**
   - If `<pkg>/README.md` already exists, read it first and preserve accurate developer notes while updating `Public Interface`, `Contracts Owned & Consumed`, `Enforced Invariants`, `Side Effects & Generated Artifacts`, and `Verification` from the scout's verified JSON.
   - If creating `<pkg>/README.md`, use the **Component Package Peanut Template** from [peanut-hay-templates.md](../../resources/peanut-hay-templates.md).
4. **Roll Up Hay Blueprints Bottom-Up:**
   - For parent directories (`contracts/`, `packages/`, `features/`, `apps/`) that were bootstrapped, roll up child Peanut summaries into `<layer>/README.md` using the **Workspace / Layer Blueprint Hay Template**.
   - Verify every relative link (`./<child>/README.md`, `./SKILL.md`) points to an existing file on disk. Never output speculative links.
   - Update `docs/designs/SITEMAP.md` if new design specs were added or promoted.

### Step 3: Goldfish Drift Audit (`drift` | `full` | `sync`)
1. Prepare `GoldfishContext` listing the target documentation files plus the corresponding live `pubspec.yaml`, `contract.lock.json`, `lib/*.dart`, and `.github/workflows/*.yaml` files.
2. Invoke [mfe-goldfish-loop](../mfe-goldfish-loop/SKILL.md) with:
   - `Mode: CONTEXT`
   - `Reviewers: [mfe-drift-auditor, mfe-invariant-auditor]`
   - `Standard`: [mfe-context-standard.md](../../resources/mfe-context-standard.md)
   - `OutputPath`: `.agents/egm-artifacts/{YYYY-MM-DD}_mfe_drift_report.md`
3. Ensure `mfe-review-synthesizer` (or direct parallel Goldfish dispatch) produces `.agents/egm-artifacts/{YYYY-MM-DD}_mfe_drift_report.md` summarizing strictly actual discrepancies (`ContradictsCode`, `NonExistentRef`, `MissingCoverage`, `StaleState`, `BrokenLink`).

### Step 4: Elephant Triage & Verification Closure
1. Hand off the drift findings to [mfe-resolve](../mfe-resolve/SKILL.md) in the Elephant context:
   - For stale/wrong docs (`PROPOSE FIX`), stage edits to the doc, Peanut, or `.context/kanban/board.yaml` behind the interactive human gate.
   - For docs describing intended behavior that the code fails to satisfy, classify as `ESCALATE` and offer to open/update a GitHub issue or hand off to `mfe-task-loop` rather than modifying code inside `mfe-context-loop`.
2. After applying approved doc/context updates:
   - Re-verify that every relative Markdown link across modified files resolves on disk.
   - Run `dart run packages/facetd_lints/bin/facetd_lint.dart` (or `dart run melos run lint:invariants`) to verify zero workspace lint regressions.
3. Conclude with the exact path to the drift/resolution artifact and remaining open items.
