# Releasing & Publishing Facetd

Facetd uses **Melos lockstep versioning** (`mode: fixed`, `workspaceTag: true`) across all **14 publishable `facetd*` packages** under `packages/`, paired with **GitHub Actions OIDC automated publishing** to pub.dev.

Private packages (`mmg_lints`, `launchpad_tasks_feature`), contracts (`contracts/*`), example features (`features/*`), and example apps (`apps/*`) set `publish_to: "none"` and are never published to pub.dev.

---

## How Melos Versioning Works Here

Root [`pubspec.yaml`](../pubspec.yaml) configures `melos.command.version`:

- **Lockstep (`mode: fixed`, `workspaceTag: true`):** All 14 publishable `facetd*` packages share one SemVer version (`VERSION`) and release together under a single annotated workspace tag `vX.Y.Z`.
- **Conventional Commits (`branch: main`):** Running `dart run melos version` on `main` inspects commits touching workspace packages since the previous `v*` tag, computes the highest bump across the workspace, updates all 14 package `pubspec.yaml` versions and inter-package caret bounds, updates every package `CHANGELOG.md`, and prepends a summary section to root [`CHANGELOG.md`](../CHANGELOG.md).
- **`VERSION` sync (`preCommit` hook):** Melos invokes [`tool/sync_version.dart`](../tool/sync_version.dart) before committing so root `VERSION` is updated and staged alongside `pubspec.yaml` and `CHANGELOG.md` changes.

Verify version parity locally at any time:

```bash
dart run tool/sync_version.dart --check
dart run melos run publish:check
```

---

## One-Time Bootstrap for Initial Publication (`0.1.0`)

Because pub.dev only exposes automated GitHub Actions publishing settings in a package's Admin tab **after the package exists**, and `dart pub publish` cannot publish a brand-new package directly under a verified publisher, complete these steps once for `0.1.0`:

1. **Finalize repository naming and metadata before first publish:** If renaming `Milestones-Media-Group-LLC/flutter_mfe` to `Milestones-Media-Group-LLC/facetd`, do so before publishing `0.1.0` (and update `repository:` / `issue_tracker:` URLs in `pubspec.yaml` files) so initial pub.dev listings point to the canonical repository.
2. **Dry-run verify all 14 packages:**
   ```bash
   dart run melos run publish:check
   ```
3. **Publish `0.1.0` in topological order from an authorized Google account:**
   ```bash
   dart pub login
   dart run melos publish --no-dry-run --no-git-tag-version
   ```
4. **Transfer all 14 packages to the verified publisher:**
   In each package's `Admin` tab on pub.dev (`https://pub.dev/packages/<package>/admin`), transfer ownership to your verified publisher.
5. **Create the GitHub `pub.dev` deployment environment:**
   In GitHub repository **Settings -> Environments**, create an environment named `pub.dev` (optionally add required reviewers).
6. **Enable GitHub Actions OIDC on each of the 14 packages on pub.dev:**
   In each package's `Admin` tab under **Automated publishing**:
   - **Enable publishing from GitHub Actions**
   - **Repository:** `Milestones-Media-Group-LLC/flutter_mfe` (or `Milestones-Media-Group-LLC/facetd` once renamed)
   - **Tag pattern:** `v{{version}}`
   - **Require GitHub Actions environment:** `pub.dev`

*(Optionally add a repository secret `RELEASE_TOKEN` — a fine-grained PAT or GitHub App token with `contents: write` — if you want tag pushes from [`release.yml`](../.github/workflows/release.yml) to automatically trigger [`publish.yml`](../.github/workflows/publish.yml).)*

---

## Ongoing Release & Publish Flow (`0.2.0`+)

1. **Promote `integration` -> `main`** and ensure hardening checks are green.
2. **Preview version bumps (dry run)** via Actions -> **Release** ([`release.yml`](../.github/workflows/release.yml)) on `main` with `dry_run: true`:
   - Runs `MELOS_NO_STAGE=1 dart run melos version --yes --no-git-commit-version --no-git-tag-version` (plus `--prerelease`, `--graduate`, or `-V facetd_core:<semver>` when specified) and prints modified `pubspec.yaml`, `CHANGELOG.md`, and `VERSION` diffs in the job summary.
3. **Cut the release** via Actions -> **Release** on `main` with `dry_run: false`:
   - Bumps versions and changelogs, syncs and stages `VERSION`, commits `chore(release): publish packages`, tags `vX.Y.Z`, pushes `main --follow-tags`, and creates a GitHub Release with the tag notes.
4. **Automated OIDC publish ([`publish.yml`](../.github/workflows/publish.yml)):**
   - When `vX.Y.Z` (or `vX.Y.Z-*`) is pushed with `RELEASE_TOKEN` (or triggered manually against the tag via `gh workflow run publish.yml --ref vX.Y.Z` if `release.yml` pushed with default `GITHUB_TOKEN`), `publish.yml`:
     1. Checks out the tag and runs `dart pub get`.
     2. Verifies `tool/sync_version.dart --check --expect <version>`.
     3. Runs `dart run melos run publish:check`.
     4. Requests a GitHub OIDC token for audience `https://pub.dev` (`id-token: write`, environment `pub.dev`) and registers it via `dart pub token add https://pub.dev`.
     5. Runs `dart run melos publish --no-dry-run --yes --no-git-tag-version` to publish unpublished packages in dependency order.
