# Contributing to Facetd

Thank you for contributing to Facetd!

## Prerequisites

- **Dart SDK:** `^3.14.0` (see root [`pubspec.yaml`](pubspec.yaml))
- **Flutter SDK:** `3.50.x` stable channel (`3.50.1` in CI)
- **Melos:** managed via `dev_dependencies` (`dart run melos ...`)

## Local Setup

```bash
flutter pub get
```

## Branch & Pull Request Workflow

Work follows Modified Git Flow targeting `integration` (never push directly to `integration` or `main`):

- **Branch naming (collaborators):** `{user}/{feature|fix|chore|refactor|docs|test|perf|ci|spike}/{slug}`
- **External contributors:** Fork the repository and open pull requests targeting `integration`; pull requests from external forks require maintainer review.
- **PR checklist:** Follow [`.github/pull_request_template.md`](.github/pull_request_template.md) and include bare `Closes #N` lines for linked issues.

## Standard Verification Gate

Run the workspace checks locally before opening or updating a pull request:

```bash
dart analyze --fatal-infos
dart run melos run test:changed
dart run melos run lint:invariants
dart run melos run codegen:check
dart run melos run context:check
dart run melos run publish:check
```

- When changing visual output or golden fixtures on macOS, also run `dart run melos run test:goldens`.
- When changing `@MicroContract` surfaces under `contracts/`, bump the semantic contract version and regenerate `contract.lock.json` via `dart run packages/facetd_lints/bin/facetd_lint.dart --update-contract-locks`.

## Core Architectural Invariants (`INV-01..INV-08`)

- **INV-01:** `features/*_mfe` never imports another `features/*_mfe`; communicate strictly through `contracts/*_contract` over `MicroContractBus`.
- **INV-02:** `facetd_core`, `facetd_runtime`, `facetd_tokens_core`, `facetd_tokens_jaspr`, `facetd_ui`, `facetd_jaspr`, `facetd_ui_jaspr`, and `contracts/*_contract` remain pure Dart (no `package:flutter` or `dart:ui`).
- **INV-03:** `MicroIntent`, `MicroResult`, `MicroNodeAddress`, `MicroResolution<R>`, and generated semantic tokens use `sealed` hierarchies with `final` leaves.
- **INV-04:** Feature MFEs avoid raw `Color(0x...)` / `Colors.*` literals and resolve styling through `context.tokens`.
- **INV-05:** Every mounted MFE route wraps its subtree in `MicroBoundary` with a per-route child `MicroScope`.
- **INV-06:** Contracts declare `@MicroContract(name, version:)` and commit `contract.lock.json`.
- **INV-07:** `*.descriptor.g.dart` stays scanner-literal; UI MFEs are imported `deferred as` outside their package.
- **INV-08:** Flutter packages, features, and hosts import `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart`.

See [`.context/standards/invariants.md`](.context/standards/invariants.md) for the complete specification.

> **Note on `packages/mmg_lints`:** `mmg_lints` is an internal `publish_to: "none"` workspace analysis preset and is not published to `pub.dev`. Published `facetd*` packages do not depend on it.

## Community & Security

- Community standards: [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)
- Vulnerability reporting: [SECURITY.md](SECURITY.md)
