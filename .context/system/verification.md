# Verification & Workspace Commands

Dart 3.9+ Pub Workspace (single root `pubspec.lock`) driven by Melos 8 scripts configured in root [`pubspec.yaml`](../../pubspec.yaml).

## Standard Gate

Run these four commands from the workspace root before marking any work complete or requesting review (enforced alongside **Web build** in [`.github/workflows/ci.yaml`](../../.github/workflows/ci.yaml)):

```bash
dart analyze --fatal-infos
dart run melos run test:changed
dart run melos run lint:invariants
dart run melos run codegen:check
```

## Workspace Commands

```bash
# Bootstrap & link all 12 workspace packages into root pubspec.lock
dart pub get

# Run build_runner across all packages depending on build_runner
dart run melos run codegen
dart run melos run codegen:watch
dart run melos run codegen:check        # fails if any committed *.g.dart is stale/untracked

# Static analysis (strict-casts / strict-inference / strict-raw-types)
dart analyze --fatal-infos

# Unit & widget tests (excludes @Tags(['golden']))
dart run melos run test:changed

# Pixel goldens (macOS reference images; CI job runs on macOS only)
dart run melos run test:goldens
dart run melos run test:goldens:update # regenerate goldens on macOS after deliberate visual changes

# Architectural invariants INV-01..INV-07
dart run melos run lint:invariants
dart run packages/facetd_lints/bin/facetd_lint.dart [root] [--quiet]
dart run packages/facetd_lints/bin/facetd_lint.dart --update-contract-locks  # after contract change + version bump

# Launch standalone generated MFE sandboxes
dart run melos run sandbox:checkout
dart run melos run sandbox:catalog

# Web production build & bundle byte budget check
cd apps/host_shell && flutter build web
dart run melos run budget:check

# pub.dev dry-run and lockstep release checks for every publishable package under packages/
dart run melos run publish:check
dart run tool/sync_version.dart --check
# See docs/RELEASING.md for Melos lockstep versioning and tag-triggered OIDC publishing
```

## Single-Package & Single-Test Recipes

```bash
# Flutter packages & feature MFEs
cd packages/facetd_flutter && flutter test test/facetd_flutter_test.dart
cd packages/facetd_flutter && flutter test --plain-name "MicroBoundary"

# Pure-Dart packages (facetd_annotations, facetd, facetd_codegen, facetd_lints, contracts/*)
cd packages/facetd_annotations && dart test
cd packages/facetd_lints && dart test

# Codegen for a single package
cd features/checkout_mfe && dart run build_runner build --delete-conflicting-outputs
```

## Codegen Ordering Rules

- `dart run melos run codegen` runs `build_runner` with `--order-dependents` and concurrency 1: leaf packages first (design tokens, then feature descriptors / federation modules / sandboxes), host packages last. Host composition reads committed or just-generated `*.descriptor.g.dart` consts; generating a host before its feature descriptor exists fails.
- Reference-application outputs (`apps/launchpad_flutter/lib/app.host.g.dart`, `apps/launchpad_jaspr/lib/app.jaspr_host.g.dart`, `features/launchpad_tasks_flutter_mfe/lib/tasks_module.{descriptor,mfe,sandbox}.g.dart`, `features/launchpad_tasks_jaspr_mfe/lib/tasks_module.{descriptor,jaspr}.g.dart`, and the existing showcase equivalents) plus `default.tokens.g.dart` / `default.css_tokens.g.dart` are committed on purpose. Ordinary generated implementation files are build artifacts; do not widen that exception in drive-by edits. See [coding standards](../standards/coding-standards.md).
- **Never hand-edit** `*.tokens.g.dart`, `*.css_tokens.g.dart`, `*.mfe.g.dart`, `*.jaspr.g.dart`, `*.descriptor.g.dart`, `*.host.g.dart`, `*.jaspr_host.g.dart`, or `*.sandbox.g.dart`.
- `codegen:check` regenerates and fails if any committed `*.g.dart` is stale, missing, or modified. Do not delete legacy showcase outputs in a feature PR.

## Context-Only Verification

When editing `.context/` files, root or layer shims (`AGENTS.md`), or `.github/` templates/workflows (`ci.yaml`, `goldens.yaml`, `pr-policy.yml`, `hardening.yml`, `rc-autotag.yml`, `triage.yaml`):

```bash
dart run melos run context:check
dart run tool/check_context.dart --resolve features/checkout_mfe
```

1. `context:check` parses every `.yaml` / `.yml` file under `.context/` and `.github/`, checks DAG acyclicity (`layers.*.inherits` and `nodes.*.depends_on`), verifies all `knowledge_graph.yaml` and `registry.yaml` IDs and disk paths, and validates active Markdown links.
2. Run `dart analyze --fatal-infos` and `dart run melos run lint:invariants` if any Dart code, doc comments, or templates changed.
