# Handoff & Session Continuity Schemas

Standardized payloads for asynchronous GitHub Issue handoffs (`yaml:agent-handoff`) and local session continuity records on [`.context/kanban/board.yaml`](../kanban/board.yaml).

## 1. GitHub Issue Handoffs (`yaml:agent-handoff`)

Agent identity format: `{user}-{model-provider}-{model}-{compute-source}` (for example, `jlambright-anthropic-claude-sonnet-local-mac`).

### Claiming a Task (`CLAIM`)

````markdown
```yaml:agent-handoff
handoff_type: CLAIM
task_id: "M18.1"
agent_id: "{user}-{provider}-{model}-{compute}"
status: ACCEPTED
claimed_at: "2026-11-15T00:00:00Z"
verification_plan: "dart analyze --fatal-infos && dart run melos run test:changed && dart run melos run lint:invariants"
```
````

### Requesting Code Review (`CODE_REVIEW_REQUEST`)

````markdown
```yaml:agent-handoff
handoff_type: CODE_REVIEW_REQUEST
task_id: "M18.1"
agent_id: "{user}-{provider}-{model}-{compute}"
pr_number: 62
tests_executed:
  - command: "dart analyze --fatal-infos"
    result: "PASS"
  - command: "dart run melos run test:changed"
    result: "PASS"
  - command: "dart run melos run lint:invariants"
    result: "PASS"
  - command: "dart run melos run codegen:check"
    result: "PASS"
```
````

### Reporting a Blocker (`BLOCKER`)

````markdown
```yaml:agent-handoff
handoff_type: BLOCKER
task_id: "M18.1"
agent_id: "{user}-{provider}-{model}-{compute}"
error_output: |
  Exact compiler, analyzer, or test failure output.
remediation_hint: "Concrete next step or escalation needed."
```
````

### Completing a Merged Task (`DONE`)

````markdown
```yaml:agent-handoff
handoff_type: DONE
task_id: "M18.1"
agent_id: "{user}-{provider}-{model}-{compute}"
merged_commit: "<sha>"
```
````

## 2. Local Board Card Continuity Schema

When recording session verification evidence or handoffs in [`.context/kanban/board.yaml`](../kanban/board.yaml):

```yaml
id: "M18.1"
title: "Short task or milestone title"
status: "IN_PROGRESS" # BACKLOG | READY | IN_PROGRESS | CODE_REVIEW | DONE | BLOCKED
github_issue: "https://github.com/Milestones-Media-Group-LLC/flutter_mfe/issues/..."
depends_on: []
spec_ref: ".context/docs/designs/m18-navigation-graph-extensions.md"
verification:
  - working_directory: "."
    command: "dart analyze --fatal-infos"
    result: "pass | fail | not_run (reason)"
blockers: []
next_action: "Concrete next step"
```
