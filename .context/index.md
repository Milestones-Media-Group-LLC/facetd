# Context Index

Canonical entrypoint for AI coding agents and contributors working in Facetd (`facetd_workspace`).

| Topic | Reference | Purpose |
| --- | --- | --- |
| Architecture & package DAG | [system/architecture.md](system/architecture.md) | Package responsibilities, runtime engine, navigation graph & deferred loading |
| Domain traceability matrix | [system/domain-matrix.md](system/domain-matrix.md) | Cross-cutting map: Contracts ↔ Intents/Events/Addresses ↔ Feature MFEs ↔ Host ↔ Tests |
| Reference application suite | [Reference products & verification matrix](../docs/designs/reference-application-suite.md) | Stage 1 plan for new Flutter, Jaspr and hybrid examples |
| Commands & verification gates | [system/verification.md](system/verification.md) | Melos scripts, single-package test recipes, codegen order & standard 4-gate check |
| Testing gotchas | [system/testing-gotchas.md](system/testing-gotchas.md) | Fake-async `loadLibrary()`, perpetual spinner, `IsolateManager` test injection & goldens |
| Architectural invariants (`INV-01..INV-08`) | [standards/invariants.md](standards/invariants.md) | Normative & operational rules enforced by `packages/facetd_lints` (`facetd_lint`) |
| Coding standards | [standards/coding-standards.md](standards/coding-standards.md) | Dart 3.9+ workspace rules, SDD sealed unions, token projection, `.g.dart` & `.scratch/` discipline |
| Knowledge graph ontology | [graph/knowledge_graph.yaml](graph/knowledge_graph.yaml) | JIT ontology mapping workspace packages, layers, tests & contracts |
| Domain contract registry | [contracts/registry.yaml](contracts/registry.yaml) | Authority, implementations, consumers & verification for contracts, tokens & graph |
| Agent workflow & branch model | [orchestration/workflow.md](orchestration/workflow.md) | GitHub Issues work-item bus, labels, `integration -> main` flow, superseded PRs & standard gate |
| SME roles & ownership | [orchestration/agent-matrix.md](orchestration/agent-matrix.md) | Domain SME roles, model tiers, file ownership & spawning rules |
| Guarded Kanban lifecycle | [orchestration/kanban-lifecycle.md](orchestration/kanban-lifecycle.md) | State transitions (`BACKLOG` → `READY` → `IN_PROGRESS` → `CODE_REVIEW` → `DONE` \| `BLOCKED`), DoR & DoD |
| Handoff schemas | [orchestration/handoff-template.md](orchestration/handoff-template.md) | Machine-parseable `yaml:agent-handoff` payloads & board card continuity schema |
| Milestone & epic board | [kanban/board.yaml](kanban/board.yaml) | Consolidated local milestone tracker (M0–M18 `DONE`, release `0.1.0`) & architectural notes |
| M18 design & concept brief | [docs/designs/m18-navigation-graph-extensions.md](docs/designs/m18-navigation-graph-extensions.md) · [brief](docs/designs/m18-navigation-graph-extensions.brief.md) | M18 extension design notes (`M18.1`–`M18.7` shipped in `0.1.0`) |
| Milestone plans (M8–M18) | [M17–M18](docs/plans/m17-m18-navigation-graph.plan.md) · [M13–M16](docs/plans/m13-m16-mfe-development-phases.plan.md) · [M8–M12](docs/plans/m8-m12-mfe-development-phases.plan.md) | Detailed implementation plans across workspace milestones |
| M17 architecture review trail | [review](docs/reviews/m17-micronode-navigation-graph.review.md) · [review2](docs/reviews/m17-micronode-navigation-graph.review2.md) · [review3](docs/reviews/m17-micronode-navigation-graph.review3.md) | M17 design review and amendments history |
| M0–M7 legacy bootstrap archive | [docs/archive/m0-m7-agent-handoff-prompt.yaml](docs/archive/m0-m7-agent-handoff-prompt.yaml) | Historical bootstrap spec for initial M0–M7 scaffolding |

## Tool Entrypoints (Thin Discovery Shims)

| Tool / Environment | Entrypoint |
| --- | --- |
| Cross-tool agents (Codex, Jules, Universal) | [AGENTS.md](../AGENTS.md) |
| Claude Code / Air | [CLAUDE.md](../CLAUDE.md) |
| Antigravity / Gemini | [GEMINI.md](../GEMINI.md) |
| ChatGPT / Codex CLI | [CHATGPT.md](../CHATGPT.md) |
| xAI Grok | [GROK.md](../GROK.md) |
| Cursor | [.cursorrules](../.cursorrules) |
| JetBrains Junie | [.junie/guidelines.md](../.junie/guidelines.md) |
