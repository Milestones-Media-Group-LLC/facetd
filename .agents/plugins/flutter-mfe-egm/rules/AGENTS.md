# Flutter MFE EGM Context & Task Loop Rules

EGM artifact directory: `.agents/egm-artifacts`

## Skill Routing

- `mfe-elephant` — Hydrate the minimal layer/package/contract/invariant slice before planning or editing.
- `mfe-context-loop` — Bootstrap or refresh EGM Peanuts & Hay `README.md` contracts and run Goldfish drift checks against `AGENTS.md`, `CLAUDE.md`, `.context/kanban/board.yaml`, and live code.
- `mfe-task-loop` — Execute the end-to-end GitHub-bus + EGM task loop (Claim -> Pre-Code Goldfish Plan Gate -> Implement & Standard Gate -> Post-Code Goldfish Diff Gate -> PR & Context Closure).
- `mfe-goldfish-loop` — Run an adversarial multi-lens Goldfish review loop in `PLAN`, `DIFF`, or `CONTEXT` mode.
- `mfe-resolve` — Triage Goldfish findings inside the persistent Elephant session (`PROPOSE FIX`, `CONTEST`, `ESCALATE`, `DECLINE`) behind a human resolution gate.
- `mfe-compact` — Execute Frequent Intentional Compaction (FIC) to flush verified progress, Dead-End failed hypotheses, and next atomic step into `session_ledger.md` and `handoff_<task>.md`.

## Non-Negotiable EGM Isolation Invariants

1. **No Self-Review:** A Goldfish review (`mfe-goldfish-loop` or `mfe-context-loop` drift audit) MUST run via fresh, zero-context subagents (`invoke_subagent`). If subagent spawning is unavailable in the active harness, stop and report the gap instead of reviewing in the Elephant session.
2. **Code & GitHub Authority:** Live Dart code overrides docs (`AGENTS.md` / `CLAUDE.md`); GitHub Issues (`Milestones-Media-Group-LLC/flutter_mfe`, Project #4) override `.context/kanban/board.yaml` when the two disagree.
3. **Artifact-First Scratch:** Write plans, drift reports, and Goldfish review reports to `.agents/egm-artifacts/`; promote approved architectural specs to `docs/designs/` and register them in `docs/designs/SITEMAP.md`.
4. **Enforce INV-01..INV-07 & Standard Gate:** Never hand-edit `*.g.dart`; preserve `contract.lock.json` semver alignment (`INV-06`); keep `dart analyze --fatal-infos`, `dart run melos run test:changed`, `dart run melos run lint:invariants`, and `dart run melos run codegen:check` green.
5. **JIT Context & Smart-Zone Budget:** Run `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py <pkg-or-path>` (or `--diff origin/integration`) before planning/editing; offload verbose logs to `.agents/egm-artifacts/logs/`; compact via `mfe-compact` at phase boundaries or after 2 failures.
6. **Deterministic First, Intelligent Spawn Second:** Run deterministic verifiers (`resolve_context.py --validate`, Standard 4-Gate) before spawning Goldfish LLM reviewers; route spawns via `resolve_context.py --plan-spawn` (`workflows/goldfish_review.py` / `workflows/peanuts_bootstrap.py`) and respect `hooks.json` guardrails & `subagent_budget`.
