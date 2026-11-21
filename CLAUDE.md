# CLAUDE.md

Thin entrypoint for Claude Code and Air. Follow [`AGENTS.md`](AGENTS.md) and maintain all shared repository rules inside [`.context/`](.context/README.md).

**Project:** Compile-time federated, runtime-isolated Flutter microfrontends (`flutter_mfe_workspace` — Dart 3.9+ Pub Workspace + Melos 8). Working trunk: `integration` (`main` is release-only; never backmerge).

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
| Active M18 design & milestone plans | [`.context/docs/designs/`](.context/docs/designs/) · [`.context/docs/plans/`](.context/docs/plans/) |
