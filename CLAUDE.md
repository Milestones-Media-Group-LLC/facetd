# CLAUDE.md

> [!CONTEXT-HINT]
> This repository follows the **Universal Context Architecture** (shared with RIVET and
> dart_build_engine). Canonical agent context lives in [`.context/`](.context/README.md);
> start at the [master index](.context/index.md). Agent personas: [`.context/agents/`](.context/agents/)
> (spawnable via `.claude/agents/` stubs) · Roles/tiers: [`.context/orchestration/agent-matrix.md`](.context/orchestration/agent-matrix.md)
> · Work-item state: GitHub issues per [`docs/agent-workflow.md`](docs/agent-workflow.md) — not files.

Thin entrypoint for Claude Code and the **Air** environment (both auto-load this file).
Every substantive instruction is maintained **once**, in a canonical source below — if
you are about to add guidance here, add it there instead and keep this file a router.

**Project:** compile-time federated, runtime-isolated Flutter microfrontends.
Dart 3.9+ pub workspace (single root `pubspec.lock`) driven by Melos 8 scripts in the
root `pubspec.yaml`. `integration` is the working trunk; `main` is release-only.

| Need | Canonical source |
|---|---|
| Master routing table | [.context/index.md](.context/index.md) |
| Architecture & package DAG | [.context/system/architecture.md](.context/system/architecture.md) |
| Commands, codegen rules, single-test recipes | [.context/system/commands.md](.context/system/commands.md) |
| Invariants INV-01..INV-06 | [.context/standards/invariants.md](.context/standards/invariants.md) (normative origin: [AGENTS.md](AGENTS.md)) |
| Work-item protocol, branches, handoffs, **standard gate**, SAVEPOINT's mirror role | [docs/agent-workflow.md](docs/agent-workflow.md) |
| Testing gotchas | [.context/system/testing-gotchas.md](.context/system/testing-gotchas.md) |
| Milestone status & plan specs (M0–M16 history, M17/M18 plan + review trail) | [.context/index.md](.context/index.md) rows → [.air/plans/](.air/plans/) |
| Agent personas, roles, model tiers | [.context/agents/](.context/agents/) · [.context/orchestration/agent-matrix.md](.context/orchestration/agent-matrix.md) |
