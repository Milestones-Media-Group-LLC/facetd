# Context index

| Topic | Reference |
| --- | --- |
| Architecture & package DAG | [system/architecture.md](system/architecture.md) |
| Commands, codegen rules, single-test recipes | [system/commands.md](system/commands.md) |
| Invariants INV-01..INV-06 (operational; normative origin AGENTS.md) | [standards/invariants.md](standards/invariants.md) |
| Testing gotchas | [system/testing-gotchas.md](system/testing-gotchas.md) |
| Milestone history: M0–M12 specs | [/.air/plans/next-5-mfe-development-phases.plan.md](../.air/plans/next-5-mfe-development-phases.plan.md) · [/agent_handoff_prompt.yaml](../agent_handoff_prompt.yaml) · [/AGENTS.md](../AGENTS.md) |
| Milestone history: M13–M16 spec (in review, PRs #33–#44) | [/.air/plans/m13-m16-mfe-development-phases.plan.md](../.air/plans/m13-m16-mfe-development-phases.plan.md) |
| Authoritative invariant & milestone spec | [/AGENTS.md](../AGENTS.md) |
| Work-item bus (GitHub issues/labels, branch model, handoffs) | [/docs/agent-workflow.md](../docs/agent-workflow.md) |
| M17/M18 plan (navigation graph + deferred loading, v6 FINAL) | [/.air/plans/m17-micronode-navigation-graph.draft.md](../.air/plans/m17-micronode-navigation-graph.draft.md) |
| M17 architecture review trail | [review](../.air/plans/m17-micronode-navigation-graph.review.md) · [review2](../.air/plans/m17-micronode-navigation-graph.review2.md) · [review3](../.air/plans/m17-micronode-navigation-graph.review3.md) |
| Earlier milestone specs | [/.air/plans/](../.air/plans/) |
| Roles, model tiers, ownership, spawning | [orchestration/agent-matrix.md](orchestration/agent-matrix.md) |
| Persona briefs (canonical; `.claude/agents/*` are stubs) | [agents/](agents/) · [shared brief](agents/shared-brief.md) |
| Task state | GitHub issues (`state:*` labels) — no board file here by design |

## Tool entrypoints (thin shims routing here)

| Tool / environment | Entrypoint |
| --- | --- |
| Claude Code / Air environment | [/CLAUDE.md](../CLAUDE.md) — thin router (Air loads CLAUDE.md as project instructions; `.air/` holds plans + editor settings only) |
| Cross-tool agents (Codex, Jules, …) | [/AGENTS.md](../AGENTS.md) |
| Antigravity / Gemini | [/GEMINI.md](../GEMINI.md) |
| ChatGPT / Codex CLI | [/CHATGPT.md](../CHATGPT.md) |
| xAI Grok | [/GROK.md](../GROK.md) |
| Cursor | [/.cursorrules](../.cursorrules) |
| JetBrains Junie | [/.junie/guidelines.md](../.junie/guidelines.md) |
| Claude subagent spawning | [/.claude/agents/](../.claude/agents/) frontmatter stubs → [agents/](agents/) |

Per-model `shims/` (RIVET-style YAML) are intentionally omitted for now — the lean
dart_build_engine variant; add them if/when a knowledge graph lands.
