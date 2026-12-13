# CLAUDE.md

Thin entrypoint for Claude Code and Air. Follow [`AGENTS.md`](AGENTS.md) and maintain all shared repository rules inside [`.context/`](.context/README.md).

**Project:** Facetd — compile-time federated, runtime-isolated Dart, Flutter, and Jaspr microfrontends (`facetd_workspace` — Dart 3.9+ Pub Workspace + Melos 8). Working trunk: `integration` (`main` is release-only; never backmerge).

| Need | Canonical Source |
| --- | --- |
| Master routing table | [`.context/index.md`](.context/index.md) |
| Knowledge graph & contract registry | [`.context/graph/knowledge_graph.yaml`](.context/graph/knowledge_graph.yaml) · [`.context/contracts/registry.yaml`](.context/contracts/registry.yaml) |
| Architecture & domain matrix | [`.context/system/architecture.md`](.context/system/architecture.md) · [`.context/system/domain-matrix.md`](.context/system/domain-matrix.md) |
| Commands, codegen & testing gotchas | [`.context/system/verification.md`](.context/system/verification.md) · [`.context/system/testing-gotchas.md`](.context/system/testing-gotchas.md) |
| Invariants `INV-01..INV-07` & coding standards | [`.context/standards/invariants.md`](.context/standards/invariants.md) · [`.context/standards/coding-standards.md`](.context/standards/coding-standards.md) |
| GitHub Issues workflow, branches & Standard Gate | [`.context/orchestration/workflow.md`](.context/orchestration/workflow.md) |
| Roles, lifecycle & handoff schemas | [`.context/orchestration/agent-matrix.md`](.context/orchestration/agent-matrix.md) · [`.context/orchestration/kanban-lifecycle.md`](.context/orchestration/kanban-lifecycle.md) · [`.context/orchestration/handoff-template.md`](.context/orchestration/handoff-template.md) |
| Milestone board | [`.context/kanban/board.yaml`](.context/kanban/board.yaml) |
| M18 design & milestone plans | [`.context/docs/designs/`](.context/docs/designs/) · [`.context/docs/plans/`](.context/docs/plans/) |

## EGM Context & Task Loop

EGM artifact directory: `.agents/egm-artifacts`

- **Skills & Subagents:** [`.agents/plugins/flutter-mfe-egm/`](.agents/plugins/flutter-mfe-egm/README.md) (`mfe-elephant`, `mfe-context-loop`, `mfe-task-loop`, `mfe-goldfish-loop`, `mfe-resolve`, `mfe-compact`; read-only Goldfish subagents `agents/mfe-*.md`).
- **JIT Resolver & Spawn Planner:** `python3 .agents/plugins/flutter-mfe-egm/scripts/resolve_context.py [<pkg>... | --diff origin/integration | --validate | --plan-spawn]`.
