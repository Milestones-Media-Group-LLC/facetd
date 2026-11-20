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

## Branch model

Adapted from RIVET. `integration` is the default branch and working trunk; `main` is the release branch.

```
{user}/{type}/{slug}  ──PR──▶  integration  ──PR──▶  main
{user}/hotfix/{slug}  ──PR──────────────────────▶  main
```

- `{type}` is one of `feature`, `fix`, `chore`, `refactor`, `docs`, `test`, `perf`, `ci`, `spike`.
- `integration` accepts only `{user}/{type}/{slug}` PRs. `main` accepts only `integration`, `{user}/promote/{slug}` (a snapshot of integration for a partial promotion) or `{user}/hotfix/{slug}`. Enforced by the required check **Validate PR Promotion Source** (`.github/workflows/pr-policy.yml`).
- **Never backmerge** `main` into `integration` or a work branch. Rebase instead: `gh pr update-branch <n> --rebase` (or "Update branch → Rebase" in the UI), or locally `git rebase origin/integration && git push --force-with-lease`. Rebases done this way re-trigger the required checks; pushes by a `GITHUB_TOKEN` bot would not, which is why there is no RIVET-style rebaser bot here.
- Both trunks are protected by repository rulesets: no deletion, no force-push, linear history, PR required with resolved review threads, required status checks must be up to date. `main` merges by rebase or squash only; **squash-merge promotions** (`integration` → `main`) so each promotion is one release commit and later promotions don't replay already-promoted commits. Work PRs into `integration` use rebase-merge. Merged work branches are deleted automatically (`integration` is protected from deletion).
- **Stacked PRs** (a work branch based on another open work branch) are fine. They skip the policy check until retargeted; after the parent merges, retarget the child to `integration` and rebase it. Retarget *before* pushing: a policy run against the old base stays failed on that SHA and keeps the PR `BLOCKED` even after a passing re-evaluation. Re-running it replays the old base, so push a new commit or delete the stale run (`gh run delete <id>`).
- **After a hotfix lands on `main`**, rebase `integration` work onto it via a `{user}/fix/{slug}` PR that cherry-picks the hotfix into `integration`. `integration` itself is never force-pushed.

## Superseded pull requests

Close a pull request instead of rebasing it when either is true:

1. The change is already on the target branch, including when it landed through a different PR.
2. Merging the branch would revert trunk. The two-dot diff against the base deletes work that is already there, or a later change rewrote that surface so the branch's approach no longer applies.

A conflict alone is not enough. Rebase those. Close a PR when landing it would undo a newer milestone. Do it as soon as that is clear.

Closing the PR does not close the task. If the acceptance criteria still hold, move the issue from `state:code-review` back to `state:ready` and say that the old branch must not be reopened. The redo starts from current `integration`. If the task itself is withdrawn, close the issue and name what replaced it.

A stacked child is not superseded just because its parent is. Cherry-pick only the child's own commits onto a new branch from current `integration`, open the replacement, then close the stacked PR and point it at the replacement. Do not retarget a child whose tree still contains the parent's superseded commits.

## Agent loop

1. **Find work:** `gh issue list -R Milestones-Media-Group-LLC/flutter_mfe -l state:ready -l type:task`.
2. **Claim** by posting a CLAIM handoff and swapping labels (`state:ready` → `state:in-progress`, self-assign). The first accepted CLAIM owns the issue; later claims are ignored.
3. **Branch** `{user}/{type}/{slug}` off `integration` (e.g. `jlambright/feature/m13-codegen-check`), implement, and run the issue's verification command plus the standard gate.
4. **Open a PR into `integration`** using the template. The closing keyword is its own line, not bold and not a bullet: `Closes #N` for the task, then `Part of #E` for the epic. `**Closes:** #N` does not link anything. Set `state:code-review` and post a CODE_REVIEW_REQUEST handoff. A new task issue is created as a sub-issue of its epic.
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
dart run melos run codegen:check
```

CI (`.github/workflows/ci.yaml`) runs the same four commands as the jobs **Analyze**, **Invariants**, **Test** and **Codegen drift**, plus **Web build** (`flutter build web` for `host_shell`), on every PR into, and push to, `integration` and `main` (Flutter pinned via `FLUTTER_VERSION`). They are required status checks on both rulesets alongside **Validate PR Promotion Source**.

## Release-candidate tagging (M13.5)

Root `VERSION` holds the current semantic version (e.g. `0.1.0`). On every successful push to `main` that passes the **Hardening** workflow (`.github/workflows/hardening.yml`), `.github/workflows/rc-autotag.yml` creates an annotated tag:

```
v${VERSION}-rc.N
```

where `N` is the next unused release-candidate number for that version (counted from existing `v*-rc.*` tags). Commits that already carry an RC tag are skipped. Promotions into `main` are expected to be squash-merges so each promotion is one release commit. After a promotion lands, bump `VERSION` on `integration` for the next cycle if the version itself is changing.
