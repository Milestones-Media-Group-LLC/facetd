# Roles, model tiers and ownership (M17 implementation team)

Roles describe expertise; the lead (orchestrating agent, heavy-reasoning tier)
briefs, reviews and integrates — workers implement within their brief. Spawn a
worker only with a lead-written task brief; workers stop-and-report on any
deviation from the plan rather than resolving design questions themselves.

| Role | Persona | Tier | Owns | Verification |
| --- | --- | --- | --- | --- |
| Core architecture | [m17-core-architect](../agents/m17-core-architect.md) | sonnet | M17.1 specs/matcher/validate | pure unit tests incl. deep recursion |
| Router & state | [m17-router-state](../agents/m17-router-state.md) | sonnet | M17.2 delegate/reconciliation | ALL existing tests unchanged |
| Codegen | [m17-codegen](../agents/m17-codegen.md) | sonnet | M17.3 + @MicroHost builder | emitter tests + extractor round-trip |
| Security / ACL | [m17-acl-security](../agents/m17-acl-security.md) | sonnet | M17.4 capabilities/gates | no-self-grant + no-flash tests |
| Concurrency | [m17-concurrency](../agents/m17-concurrency.md) | sonnet | M17.5 MfeLoader | FakeAsync-driven retry/preemption |
| Lints & tooling | [m17-lint-tooling](../agents/m17-lint-tooling.md) | haiku | M17.6 extractors/lints | lint fixture tests |
| QA | [m17-qa-test](../agents/m17-qa-test.md) | sonnet | plan §11 acceptance suite | the gate, per package |
| Scribe | [m17-docs-scribe](../agents/m17-docs-scribe.md) | haiku | docs/mirrors/handoffs | docs-only diffs |
| Design review | feature architect (Plan agent) | heavy | task-boundary drift checks | review memos in .air/plans |

Pipeline (from plan §9): M17.1 → (M17.2 ∥ M17.3) → M17.4 → (M17.5 ∥ M17.6); one
task = one branch = one PR into `integration`; isolated worktrees for parallel
workers; the standard gate (docs/agent-workflow.md) green before lead review;
GitHub handoff comments per docs/agent-workflow.md.
