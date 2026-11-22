# Shared Agent Context

`.context/` is the canonical, tool-agnostic home for repository guidance, architecture navigation, invariants, domain contracts, orchestration protocols, milestone state, and design specs — aligned with the domain-driven `.context/` pattern shared across the **RIVET** and **dart_build_engine** repositories.

Root agent files (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `CHATGPT.md`, `GROK.md`, `.cursorrules`, `.junie/guidelines.md`) are **thin discovery entrypoints**; shared guidance is maintained here and referenced from there.

## Quickstart & Authority Hierarchy

1. Read [the index](index.md) and [the board](kanban/board.yaml) before substantial work.
2. Check GitHub Issues per [the workflow protocol](orchestration/workflow.md) — GitHub Issues (`Milestones-Media-Group-LLC/flutter_mfe`, Project #4) serve as the distributed work-item bus and upstream source of truth for active task assignments.
3. Follow [the knowledge graph](graph/knowledge_graph.yaml), [the contract registry](contracts/registry.yaml), and [the domain matrix](system/domain-matrix.md) to load only relevant packages, contracts, and tests.

Authority precedence:
- **User and environment instructions** take precedence.
- **Code and tests** establish current implemented behavior.
- **[Invariants](standards/invariants.md)** and **[design specs](docs/designs/)** define intended architectural contracts. Surface conflicts rather than silently altering a contract.

Graph (`graph/knowledge_graph.yaml`) and contract registry (`contracts/registry.yaml`) paths are **repository-relative**. Markdown links are **relative to their containing file**.

Update `.context/` alongside changes to package boundaries, commands, contracts, invariants, or workflow.
