# MFE Context & Documentation Audit Standard (`Mode: CONTEXT`)

This standard governs workspace context files (`AGENTS.md`, `CLAUDE.md`, `.context/kanban/board.yaml`, `CHANGELOG.md`, `.context/system/architecture.md`, `.context/orchestration/workflow.md`, `docs/designs/**`, `.context/docs/plans/**`) and EGM Peanuts & Hay package `README.md` blueprints.

---

## 1. Authority Hierarchy

When sources disagree, truth flows strictly downward:

1. **Live Source Code & CI Workflows** (`apps/`, `packages/`, `contracts/`, `features/`, `.github/workflows/`, root `pubspec.yaml`).
2. **GitHub Issues & Project Board** (`Milestones-Media-Group-LLC/flutter_mfe`, Project #4) for live task/milestone ownership and status.
3. **Architecture & Workflow Specs** (`AGENTS.md`, `CLAUDE.md`, `.context/orchestration/workflow.md`).
4. **Local State Mirrors & Historical Plans** (`.context/kanban/board.yaml`, `.context/docs/plans/*.plan.md`, `agent_handoff_prompt.yaml`).

---

## 2. Mandatory Grounding Rules

1. **Citation Grounding:** Every exported class, function, route constant, contract version, invariant, or side effect documented in a Peanut or Hay `README.md` MUST cite the verified `[relative/path/file.dart:SymbolName]` or exact file path observed in source.
2. **No Filename Speculation:** Never infer routes, methods, intents, sealed variants, or invariants from package or filenames alone. Read `pubspec.yaml`, `build.yaml`, `contract.lock.json`, `lib/*.dart`, and `lib/src/*.dart` first.
3. **Relative Link Integrity:** Every Markdown link (`[label](./path)`) in a Peanut, Hay, or `SITEMAP.md` MUST resolve to an existing file in the repository. Never emit speculative links to files that do not exist.
4. **Truthful Verification Commands:** Every documented `dart` / `flutter` / `melos` script MUST exist in root `pubspec.yaml` or point to an existing test/binary target.
5. **Separate Active Plans from Current-State Docs:** Do not flag files explicitly marked `Create` inside an active/proposed design doc as "missing from the codebase." Flag non-existent paths ONLY when a document claims they exist today.

---

## 3. Severity Calibration

- **🔴 Blocker:**
  - Document asserts current codebase behavior that contradicts live Dart code or CI configuration (e.g., claiming removed `MicroAppModule.handleRoute`/`onGenerateRoute` still exist, citing wrong contract versions vs `contract.lock.json`, citing obsolete `MfeManifest` usage as the primary host path when `@MicroHost` composition is active, or giving wrong verification commands).
  - Fabricated symbol, path, invariant, or test command not present in the codebase.
  - Broken or contradicted `INV-01..INV-08` specification.
- **🟡 Major:**
  - Undocumented workspace package, exported public contract/API, or Melos script that active agents need.
  - Stale milestone/epic state in `.context/kanban/board.yaml` or `AGENTS.md` relative to verified merged code or GitHub state (when known).
  - Broken relative Markdown link (`./subdir/README.md`, `./file.md`) or non-existent target in `SITEMAP.md`.
  - Missing required Peanut/Hay section (`Overview`, `Public Interface`, `Contracts`, `Invariants`, `Side Effects & Generated Artifacts`, `Verification`).
- **🟢 Nit:**
  - Verbose prose violating plain-English brevity, minor Markdown table/heading formatting issues, or missing non-critical cross-links.
