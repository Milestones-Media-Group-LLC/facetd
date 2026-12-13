# MFE Task Gates, Handoff Schemas & Branch Rules

Reference payloads for `mfe-task-loop` aligned with `.context/orchestration/workflow.md`, `.github/pull_request_template.md`, `.github/workflows/pr-policy.yml`, and `.github/workflows/ci.yaml`.

---

## 1. Agent Identity & `yaml:agent-handoff` Payloads

Agent identity format: `{user}-{model-provider}-{model}-{compute-source}` (for example, `jlambright-google-gemini-local-mac`).

### `CLAIM`
````markdown
```yaml:agent-handoff
handoff_type: CLAIM
task_id: "M18.x"
agent_id: "{user}-{provider}-{model}-{compute}"
status: ACCEPTED
claimed_at: "YYYY-MM-DDTHH:MM:SSZ"
verification_plan: "dart analyze --fatal-infos && dart run melos run test:changed && dart run melos run lint:invariants && dart run melos run codegen:check"
```
````

### `CODE_REVIEW_REQUEST`
````markdown
```yaml:agent-handoff
handoff_type: CODE_REVIEW_REQUEST
task_id: "M18.x"
agent_id: "{user}-{provider}-{model}-{compute}"
pr_number: 0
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

### `BLOCKER` (Trigger After 2 Consecutive Gate Failures)
````markdown
```yaml:agent-handoff
handoff_type: BLOCKER
task_id: "M18.x"
agent_id: "{user}-{provider}-{model}-{compute}"
error_output: |
  Exact compiler, analyzer, linter, or test failure output.
remediation_hint: "Concrete next step or architectural decision required."
```
````

### `DONE`
````markdown
```yaml:agent-handoff
handoff_type: DONE
task_id: "M18.x"
agent_id: "{user}-{provider}-{model}-{compute}"
merged_commit: "<sha>"
```
````

---

## 2. Branch Policy (`.github/workflows/pr-policy.yml`)

- **Work PRs into `integration`:** MUST match `^[a-zA-Z0-9._-]+/(feature|fix|chore|refactor|docs|test|perf|ci|spike)/[a-zA-Z0-9._-]+$`
- **Promotions / Hotfixes into `main`:** ONLY same-repo `integration`, `{user}/promote/{slug}`, or `{user}/hotfix/{slug}`.
- **Never backmerge `main` into `integration` or work branches.** Always rebase (`gh pr update-branch <n> --rebase` or `git rebase origin/integration && git push --force-with-lease`).
- **PR Linking Syntax:** Bare lines only (`**Closes:** #N` and `- Closes #N` do NOT auto-link):
  ```text
  Closes #N
  Part of #E
  ```

---

## 3. Superseded Pull Request Checklist

Close a PR instead of rebasing if either condition holds:
1. The change already landed on the target branch (including via another PR).
2. Merging the branch would revert trunk (the two-dot diff against base deletes already-landed work or relies on a replaced surface).

When closing a superseded PR:
- If task acceptance criteria still hold, move issue `state:code-review` -> `state:ready`, warn not to reopen the old branch, and restart from current `origin/integration`.
- If the task is obsolete/withdrawn, close the issue naming its replacement.
- For stacked children whose parent was superseded: cherry-pick ONLY the child's commits onto a fresh branch from `origin/integration`, open the replacement PR, then close the old stacked PR pointing to the replacement.

---

## 4. Verification Gate Matrix

| Gate | Command | Required When |
| :--- | :--- | :--- |
| Analyze | `dart analyze --fatal-infos` | Every task |
| Tests | `dart run melos run test:changed` | Every task |
| Invariants | `dart run melos run lint:invariants` | Every task |
| Codegen Drift | `dart run melos run codegen:check` | Every task |
| Web Build | `cd apps/host_shell && flutter build web` | `facetd_flutter`, `facetd_concurrency`, `facetd_codegen`, `facetd_tokens_flutter`, `features/*`, `apps/host_shell` changes |
| MacOS Goldens | `dart run melos run test:goldens` | UI widget / token visual changes (update with `test:goldens:update` on macOS only) |
| Context Check | Link resolution check + `mfe-context-loop` (`drift`) | Doc / Peanut / Hay / `AGENTS.md` / `CLAUDE.md` changes |
