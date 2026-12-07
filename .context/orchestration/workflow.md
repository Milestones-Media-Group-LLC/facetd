# Agent Workflow: GitHub as the Distributed Work-Item Bus

Adapted from the RIVET work-item bus. **GitHub is the upstream source of truth** for what is planned, who owns it, and what state it is in; `.context/kanban/board.yaml` is the local milestone and session continuity board.

| Where | Holds |
| --- | --- |
| [Project board](https://github.com/orgs/Milestones-Media-Group-LLC/projects/4) | Cross-milestone view of every epic and task |
| GitHub Milestones (`M13: ...`) | One per milestone; due dates and progress |
| `[EPIC] Mxx` issues (`type:epic`) | Milestone goal, gate command, sub-issues |
| Task issues (`type:task`, `Mxx.y: ...`) | Objective, acceptance criteria, verification command, `blocked_by` dependencies |
| [`.context/docs/plans/`](../docs/plans/) & [`.context/docs/designs/`](../docs/designs/) | Long-form design specs and milestone plans each milestone links to |
| [`.context/kanban/board.yaml`](../kanban/board.yaml) | Local milestone & session continuity board (mirrors epic numbers, verification evidence, and architectural notes; trust GitHub when the two disagree) |

## Labels

- **State (exactly one per issue):** `state:backlog` → `state:ready` → `state:in-progress` → `state:code-review` → `state:done`, plus `state:blocked`.
  - `ready` means every `blocked_by` issue is closed and acceptance criteria are concrete.
  - Closing an issue does not by itself mean `done`; `done` requires the verification command to pass on the merged commit.
- **Type:** `type:epic`, `type:task`.
- **Area:** `area:core`, `area:codegen`, `area:tokens`, `area:lints`, `area:annotations`, `area:concurrency`, `area:contracts`, `area:features`, `area:host`, `area:ci`.

## Branch Model (Modified Git Flow)

`integration` is the default branch and working trunk; `main` is the release branch.

```text
{user}/{type}/{slug}  ──PR──▶  integration  ──PR──▶  main
{user}/hotfix/{slug}  ──PR──────────────────────▶  main
```

- `{type}` is one of `feature`, `fix`, `chore`, `refactor`, `docs`, `test`, `perf`, `ci`, `spike`.
- `integration` accepts only `{user}/{type}/{slug}` PRs. `main` accepts only `integration`, `{user}/promote/{slug}` (a snapshot of `integration` for a partial promotion), or `{user}/hotfix/{slug}`. Enforced by **Validate PR Promotion Source** ([`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml)).
- **Never backmerge** `main` into `integration` or a work branch. Rebase instead: `gh pr update-branch <n> --rebase` (or "Update branch → Rebase" in the GitHub UI), or locally `git rebase origin/integration && git push --force-with-lease`. Rebases done this way re-trigger required checks.
- Both trunks are ruleset-protected: no deletion, no force-push, PR required with resolved review threads, and required status checks up to date. `integration` enforces linear history (rebase/squash; work PRs use rebase-merge), while `main` uses **`merge`-commit promotions** (`integration` → `main`) so `integration` parentage is preserved for conflict-free automated promotion via `brick-auto-promote.yml`. Merged work branches are deleted automatically (`integration` is protected from deletion).
- **Stacked PRs** (a work branch based on another open work branch) skip the policy check until retargeted; after the parent merges, retarget the child to `integration` and rebase it. Retarget *before* pushing so the policy check runs against the new base.
- **After a hotfix lands on `main`**, rebase `integration` work onto it via a `{user}/fix/{slug}` PR that cherry-picks the hotfix into `integration`. `integration` itself is never force-pushed.

## Superseded Pull Requests

Close a pull request instead of rebasing it when either holds:

1. The change is already on the target branch, including when it landed through a different PR.
2. Merging the branch would revert trunk (the two-dot diff against base deletes work already landed, or a later change rewrote that surface).

A conflict alone is not enough — rebase conflicts. Close a PR as soon as landing it would undo a newer milestone.

Closing the PR does not close the task. If acceptance criteria still hold, move the issue from `state:code-review` back to `state:ready` and note that the old branch must not be reopened (redo from current `integration`). If the task is withdrawn, close the issue and name what replaced it.

A stacked child is not superseded merely because its parent is: cherry-pick only the child's own commits onto a fresh branch from `integration`, open the replacement PR, then close the stacked PR pointing at the replacement.

## Agent Loop

1. **Find work:** `gh issue list -R Milestones-Media-Group-LLC/flutter_mfe -l state:ready -l type:task`.
2. **Claim** by posting a `CLAIM` handoff (see [handoff-template.md](handoff-template.md)) and swapping labels (`state:ready` → `state:in-progress`, self-assign). The first accepted `CLAIM` owns the issue.
3. **Branch** `{user}/{type}/{slug}` off `integration` (e.g. `jlambright/feature/m18-direct-dispatch`), implement, and run the issue's verification command plus the Standard Gate.
4. **Open a PR into `integration`** using [`.github/pull_request_template.md`](../../.github/pull_request_template.md). The closing keyword must be its own bare line (not bold and not a bullet): `Closes #N` for the task, then `Part of #E` for the epic (`**Closes:** #N` does not link). [`.github/workflows/triage.yaml`](../../.github/workflows/triage.yaml) (`M13.4`) applies `area:*` labels by changed paths, transitions linked issues to `state:code-review` on PR open and `state:done` on merge, and checks that issues keep exactly one `state:*` label. Post a `CODE_REVIEW_REQUEST` handoff.
5. **On merge**, verify `state:done`, then move any unblocked downstream issue to `state:ready`. When every sub-issue of an epic is done and the gate passes, close the epic and update [`.context/kanban/board.yaml`](../kanban/board.yaml).
6. **If blocked**, set `state:blocked` and post a `BLOCKER` handoff with exact analyzer/compiler output.

## Standard Gate

Defined canonically in [system/verification.md](../system/verification.md) and enforced by [`.github/workflows/ci.yaml`](../../.github/workflows/ci.yaml) (**Analyze**, **Invariants**, **Test**, **Codegen drift**, plus **Web build** `flutter build web` in `apps/host_shell`) and [`.github/workflows/goldens.yaml`](../../.github/workflows/goldens.yaml) (macOS **Goldens**):

```bash
dart analyze --fatal-infos
dart run melos run test:changed
dart run melos run lint:invariants
dart run melos run codegen:check
```

## Release-Candidate Tagging (M13.5)

Root [`VERSION`](../../VERSION) holds the current semantic version (e.g. `0.1.0`). On every PR into or push to `main`, [`.github/workflows/hardening.yml`](../../.github/workflows/hardening.yml) runs the full Standard Gate plus `Web build` and macOS `Goldens`. When **Hardening** succeeds on a push to `main`, [`.github/workflows/rc-autotag.yml`](../../.github/workflows/rc-autotag.yml) creates an annotated tag:

```text
v${VERSION}-rc.N
```

where `N` is the next unused release-candidate number for that version (counted from existing `v*-rc.*` tags); commits already carrying an RC tag are skipped. Promotions into `main` are merge commits so `integration` parentage is preserved and automated promotions remain conflict-free. Bump [`VERSION`](../../VERSION) on `integration` for the next cycle when the version changes.
