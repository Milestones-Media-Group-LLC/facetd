---
name: mfe-elephant
description: Hydrates the minimal layer, package, contract, invariant, and verification context for an Elephant session in flutter_mfe before planning or coding. Use at the start of a task, architecture discussion, or context check.
---

# MFE Elephant Context Loader (`mfe-elephant`)

This skill hydrates the persistent **Elephant** session with the minimal, live-code-grounded slice of `flutter_mfe` needed for the active task without bloating context.

## Core Principles

1. **Smallest High-Signal Set (Smart-Zone Budget):** Keep active context inside the ~40% Smart Zone. Load only the target package(s), reverse-dependent blast radius, direct contracts, active invariants, and verification commands. Never dump the entire monorepo into context.
2. **Tool-Output Offloading:** Redirect verbose `flutter test`, `build_runner`, or large `git diff` logs to `.agents/egm-artifacts/logs/` and retain only failing assertions, exit codes, and `file:line` pointers in chat context.
3. **Code & GitHub Authority:** Live Dart source and CI workflows override `AGENTS.md` / `CLAUDE.md`; GitHub Issues (`Milestones-Media-Group-LLC/flutter_mfe`, Project #4) override `.context/kanban/board.yaml`.
4. **Never Hide Drift:** If observed live code disagrees with checked-in docs, record the discrepancy explicitly and recommend running `mfe-context-loop`.

## Workflow

### Step 1: Identify Target Scope
Determine from the user's prompt or issue:
- Target package(s) or layer (`pure-dart-foundation`, `domain-contract`, `flutter-runtime`, `flutter-concurrency`, `design-system`, `build-codegen`, `static-analysis-cli`, `headless-feature-mfe`, `ui-feature-mfe`, `host-application`).
- Whether the work is a task implementation (`mfe-task-loop`), design/plan review (`mfe-goldfish-loop`), or documentation/context refresh (`mfe-context-loop`).

### Step 2: JIT Slice Hydration (`resolve_context.py`)
1. Run the deterministic OCI-layered context resolver first:
   ```bash
   python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py <package-id-or-path>
   # Or, when inspecting an active branch diff:
   python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py --diff origin/integration
   ```
   Consult [references/workspace-map.md](references/workspace-map.md) as the static fallback if the script is unavailable or a new package is not yet in [context-graph.json](../../resources/context-graph.json).
2. Read ONLY the files returned by that slice:
   - The scoped package's `<pkg>/README.md` (if present — EGM Peanut) and `pubspec.yaml`.
   - Owned/consumed contracts (`contracts/*_contract/lib/*_contract.dart` and `contract.lock.json`) when contracts are touched.
   - Only the relevant entry files (`lib/*.dart`, `lib/src/*.dart`) and tests in scope.
   - `.agents/egm-artifacts/session_ledger.md` (if resuming an existing task, especially **Dead Ends / Failed Hypotheses**).
   - `docs/designs/SITEMAP.md` and linked plans if architectural context is needed.

### Step 3: Check Live GitHub Work State (Task Scope)
When working on a task or milestone:
- Query `gh issue view <N> -R Milestones-Media-Group-LLC/flutter_mfe` or `gh issue list -R Milestones-Media-Group-LLC/flutter_mfe -l state:ready -l type:task` to confirm live ownership, labels (`state:*`), blockers (`blocked_by`), and acceptance criteria.
- Cross-check `.context/kanban/board.yaml` only as a local mirror; trust GitHub when they disagree.

### Step 4: Output Working Context Anchor
Produce a concise 5–10 line working context anchor before planning or editing:
- **Target Packages & Layer:** `<paths>`
- **Contracts & Versions (`INV-06`):** `<contract@version>`
- **Active Invariants:** `<INV-01..INV-07 applicable subset>`
- **Codegen / Lock Order:** `<exact sequence or None>`
- **Verification Gate & Gotchas:** `<targeted test + Standard 4-Gate + relevant gotchas>`
- **Observed Doc Drift:** `<any mismatch spotted, or None>`

Then hand off to [mfe-task-loop](../mfe-task-loop/SKILL.md), [mfe-context-loop](../mfe-context-loop/SKILL.md), or [mfe-goldfish-loop](../mfe-goldfish-loop/SKILL.md).
