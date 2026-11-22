# Flutter MFE — EGM Context & Task Loop (`flutter-mfe-egm`)

Project-specific **Elephant-Goldfish Model (EGM)** context engineering and task engineering loop for the `flutter_mfe` monorepo.

- **Elephant (Persistent Session):** Holds repository context, hydrates minimal architectural slices, authors plans and code, and triages review findings (`mfe-elephant`, `mfe-context-loop`, `mfe-task-loop`, `mfe-resolve`).
- **Goldfish (Stateless Subagents):** Spawned in fresh, zero-history contexts (`invoke_subagent`) to extract bottom-up code symbols (`mfe-context-scout`) or stress-test plans, diffs, and documentation without confirmation bias (`mfe-invariant-auditor`, `mfe-runtime-test-auditor`, `mfe-plan-auditor`, `mfe-drift-auditor`, coordinated via `mfe-review-synthesizer`).

---

## Coupled Loop Architecture

```mermaid
flowchart LR
  subgraph ContextLoop["Context Engineering Loop (mfe-context-loop)"]
    C0["Deterministic Validate (resolve_context.py --validate)"] --> C1["Bottom-Up Scouts (mfe-context-scout)"]
    C1 --> C2["Peanuts & Hay (README.md / SITEMAP.md)"]
    C2 --> C3["Goldfish Drift Gate (mfe-goldfish-loop: CONTEXT)"]
    C3 --> C4["Elephant Triage (mfe-resolve)"]
  end

  subgraph TaskLoop["Task Engineering Loop (mfe-task-loop + hooks.json)"]
    T1["T1: JIT Hydrate (resolve_context.py / mfe-elephant) & Claim"] --> T2["T2: Plan & Goldfish Gate (mfe-goldfish-loop: PLAN)"]
    T2 -->|"mfe-compact"| T3["T3: Implement + Guards (Pre/PostToolUse) + 4-Gate"]
    T3 -->|"mfe-compact"| T4["T4: Diff & Goldfish Gate (mfe-goldfish-loop: DIFF)"]
    T4 --> T5["T5: PR Handoff & Context Sync (Stop Controller)"]
  end

  C2 -. "Clean Grounded Context" .-> T1
  T5 -. "Post-Merge Context Sync" .-> C0
```

---

## Inventory

### Skills (`skills/`)

| Skill | Purpose | Link |
| :--- | :--- | :--- |
| `mfe-elephant` | Hydrate minimal JIT layer/package/contract/invariant slice via `resolve_context.py` | [SKILL.md](./skills/mfe-elephant/SKILL.md) |
| `mfe-context-loop` | Bootstrap Peanuts & Hay `README.md` contracts and run deterministic + Goldfish drift checks | [SKILL.md](./skills/mfe-context-loop/SKILL.md) |
| `mfe-task-loop` | Execute end-to-end GitHub-bus + stacked EGM task loop from issue claim through PR closure | [SKILL.md](./skills/mfe-task-loop/SKILL.md) |
| `mfe-goldfish-loop` | Orchestrate multi-lens Goldfish review loops in `PLAN`, `DIFF`, or `CONTEXT` mode | [SKILL.md](./skills/mfe-goldfish-loop/SKILL.md) |
| `mfe-resolve` | Triage Goldfish findings in Elephant context (`PROPOSE FIX`, `CONTEST`, `ESCALATE`, `DECLINE`) | [SKILL.md](./skills/mfe-resolve/SKILL.md) |
| `mfe-compact` | Frequent Intentional Compaction (FIC) flushing progress & Dead Ends to `session_ledger.md` | [SKILL.md](./skills/mfe-compact/SKILL.md) |

### Subagents (`agents/`)

| Subagent | Role | Modes | Link |
| :--- | :--- | :--- | :--- |
| `mfe-review-synthesizer` | Parallel Goldfish swarm compiler, deduplicator & report writer | `PLAN`, `DIFF`, `CONTEXT` | [mfe-review-synthesizer.md](./agents/mfe-review-synthesizer.md) |
| `mfe-context-scout` | Read-only bottom-up AST/symbol/contract extractor for Peanuts & Hay | `CONTEXT` | [mfe-context-scout.md](./agents/mfe-context-scout.md) |
| `mfe-invariant-auditor` | Goldfish auditor for `INV-01..INV-07`, locks, sealed unions & codegen order | `PLAN`, `DIFF`, `CONTEXT` | [mfe-invariant-auditor.md](./agents/mfe-invariant-auditor.md) |
| `mfe-runtime-test-auditor` | Goldfish auditor for `MicroBoundary`, `MicroScope`, router, ACLs, loader, a11y & test gotchas | `PLAN`, `DIFF` | [mfe-runtime-test-auditor.md](./agents/mfe-runtime-test-auditor.md) |
| `mfe-plan-auditor` | Goldfish auditor for actionability, YAGNI, acceptance criteria & GitHub/PR policy | `PLAN`, `DIFF` | [mfe-plan-auditor.md](./agents/mfe-plan-auditor.md) |
| `mfe-drift-auditor` | Goldfish auditor detecting doc-vs-code and doc-vs-board drift | `CONTEXT`, `DIFF` | [mfe-drift-auditor.md](./agents/mfe-drift-auditor.md) |

### Harness, Workflows, Scripts, Standards & Rules

- Harness lifecycle hooks (`PreToolUse`, `PostToolUse`, `Stop`): [hooks.json](./hooks.json) ([pre_tool_guard.py](./scripts/hooks/pre_tool_guard.py), [post_tool_ledger.py](./scripts/hooks/post_tool_ledger.py), [stop_gate.py](./scripts/hooks/stop_gate.py))
- `run_workflow` Python DAGs: [workflows/goldfish_review.py](./workflows/goldfish_review.py) (multi-lens Goldfish audit + deterministic synthesis) & [workflows/peanuts_bootstrap.py](./workflows/peanuts_bootstrap.py) (topological Peanuts extraction)
- JIT OCI-layered resolver, validator & spawn planner (`--plan-spawn`): [scripts/resolve_context.py](./scripts/resolve_context.py) + [resources/context-graph.json](./resources/context-graph.json)
- Context & Loop Engineering patterns: [resources/loop-engineering-patterns.md](./resources/loop-engineering-patterns.md)
- Plan rubric (`Mode: PLAN`): [resources/mfe-plan-standard.md](./resources/mfe-plan-standard.md)
- Diff & PR readiness rubric (`Mode: DIFF`): [resources/mfe-diff-standard.md](./resources/mfe-diff-standard.md)
- Context & documentation rubric (`Mode: CONTEXT`): [resources/mfe-context-standard.md](./resources/mfe-context-standard.md)
- Peanuts, Hay, session ledger & active-loop templates: [resources/peanut-hay-templates.md](./resources/peanut-hay-templates.md)
- Workspace routing rules: [rules/AGENTS.md](./rules/AGENTS.md)

---

## Harness Usage & Upstream Composition

- **Antigravity (App / CLI / IDE):** Workspace discovery automatically loads `.agents/plugins/flutter-mfe-egm/`. Invoke skills directly (e.g., `/mfe-context-loop`, `/mfe-task-loop`, `/mfe-elephant`).
- **Claude Code / Codex:** Follow the `SKILL.md` entrypoint for the chosen workflow and spawn read-only subagents using the matching `agents/mfe-*.md` prompt files.
- **Composition with Global `egm`:** All names in this plugin use the `mfe-` prefix to prevent collisions with global `egm-*` customizations. For large **Tier L** epics requiring open-ended upstream RFC exploration before implementation slicing, compose upstream with `/egm:egm-brainstorm` -> `/egm:egm-draft` -> `/egm:egm-review` into `docs/designs/<slug>.md`, then hand off to `mfe-task-loop` and `mfe-context-loop`.
