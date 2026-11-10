# Shared agent context

`.context/` is the canonical, tool-agnostic home for repository guidance, agent
personas, orchestration rules and plan references — the pattern shared with the
RIVET and dart_build_engine repos. Root agent files (`CLAUDE.md`, `AGENTS.md`,
`.claude/agents/*`) are **discovery entrypoints and thin shims**; shared
instructions are maintained here and referenced from there.

Start at [the index](index.md). Work-item state is NOT kept here: this repo uses
GitHub issues/labels as the work-item bus (see `docs/agent-workflow.md`), with
`SAVEPOINT.yaml` as a local mirror only. User and environment instructions take
precedence; code and tests establish current behavior; `.air/plans/*` define
intended contracts. Surface conflicts rather than silently changing a contract.
Update context alongside changes to boundaries, commands, contracts, or workflow.
