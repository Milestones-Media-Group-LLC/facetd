# Agent Workflow: GitHub as the Brain

Adapted from the RIVET work-item bus. **GitHub is the source of truth** for what is planned, who owns it and what state it is in. Local files are specs or caches:

| Where | Holds |
|---|---|
| [Project board](https://github.com/orgs/Milestones-Media-Group-LLC/projects/4) | Cross-milestone view of every epic and task |
| GitHub Milestones (`M13: ...`) | One per milestone; due dates and progress |
| `[EPIC] Mxx` issues (`type:epic`) | Milestone goal, gate command, sub-issues |
| Task issues (`type:task`, `Mxx.y: ...`) | Objective, acceptance criteria, verification command, `blocked_by` dependencies |
| `.air/plans/*.plan.md` | Long-form design spec each milestone links to |
| `SAVEPOINT.yaml` | Local mirror: milestone → epic issue number, verification notes. Never the authority when it disagrees with GitHub |

## Labels

- **State (exactly one per issue):** `state:backlog` → `state:ready` → `state:in-progress` → `state:code-review` → `state:done`, plus `state:blocked`.
  - `ready` means every `blocked_by` issue is closed and the acceptance criteria are concrete.
  - Closing an issue does not by itself mean `done`; `done` requires the verification command to pass on the merged commit.
- **Type:** `type:epic`, `type:task`.
- **Area:** `area:core`, `area:codegen`, `area:tokens`, `area:lints`, `area:annotations`, `area:concurrency`, `area:contracts`, `area:features`, `area:host`, `area:ci`.

## Agent loop

1. **Find work:** `gh issue list -R Milestones-Media-Group-LLC/flutter_mfe -l state:ready -l type:task`.
2. **Claim** by posting a CLAIM handoff and swapping labels (`state:ready` → `state:in-progress`, self-assign). The first accepted CLAIM owns the issue; later claims are ignored.
3. **Branch** `{user}/{type}/{slug}` (e.g. `jlambright/feature/m13-codegen-check`), implement, and run the issue's verification command plus the standard gate.
4. **Open a PR** using the template with `Closes #N`, set `state:code-review`, and post a CODE_REVIEW_REQUEST handoff.
5. **On merge**, set `state:done`, then move any issue whose blockers are now all closed to `state:ready`. When every sub-issue of an epic is done and the gate passes, close the epic and update `SAVEPOINT.yaml`.
6. **If blocked**, set `state:blocked` and post a BLOCKER handoff with the exact analyzer/compiler output.

Agent identity format: `{user}-{model-provider}-{model}-{compute-source}`, e.g. `jlambright-anthropic-claude-opus-5.5-local-mac`.

## Handoff comments

Comments are fenced as `yaml:agent-handoff` so scripts can parse them:

````markdown
```yaml:agent-handoff
handoff_type: CLAIM            # CLAIM | CODE_REVIEW_REQUEST | BLOCKER | DONE
task_id: "M13.1"
agent_id: "jlambright-anthropic-claude-opus-5.5-local-mac"
status: ACCEPTED
claimed_at: "2026-11-02T12:00:00Z"
verification_plan: "dart run melos run codegen:check"
```
````

`CODE_REVIEW_REQUEST` adds `pr_number` and `tests_executed: [{command, result}]`. `BLOCKER` adds `error_output`. `DONE` adds `merged_commit`.

## Standard gate

```bash
dart analyze --fatal-infos
dart run melos run test:changed
dart run melos run lint:invariants
dart run melos run codegen:check   # once M13.1 lands
```
