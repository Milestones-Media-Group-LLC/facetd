# Commands & verification (canonical)

Moved verbatim from CLAUDE.md (now a thin shim). The four-command **standard gate**
is defined once, in [`/docs/agent-workflow.md`](../../docs/agent-workflow.md)
(§Standard gate) — run it before declaring any work done.

## Workspace commands

Dart 3.9+ Pub Workspace (single root `pubspec.lock`) driven by Melos 8 scripts defined in the root `pubspec.yaml`.

```bash
dart pub get                          # bootstrap/link all workspace packages
dart run melos run codegen            # build_runner build in every package depending on build_runner
dart run melos run codegen:watch
dart run melos run codegen:check      # codegen, then exit 1 if any *.g.dart is modified/untracked (commit regenerated files first)
dart analyze --fatal-infos            # strict-casts / strict-inference / strict-raw-types enabled
dart run melos run test:changed       # flutter test in every package (golden-tagged tests excluded)
dart run melos run test:goldens       # pixel goldens (design_tokens, catalog_mfe, checkout_mfe); macOS reference images
dart run melos run test:goldens:update  # regenerate goldens after an intentional visual change (on macOS)
dart run melos run lint:invariants    # mfe_lint CLI: INV-01..INV-06 over apps/ packages/ contracts/ features/ (exit 1 on violations)
dart run packages/mfe_lints/bin/mfe_lint.dart [root] [--quiet]   # same without melos
dart run packages/mfe_lints/bin/mfe_lint.dart --update-contract-locks  # rewrite contracts/*/contract.lock.json after a deliberate contract change + version bump
dart run melos run sandbox:checkout   # run the generated standalone checkout MFE workbench
dart run melos run sandbox:catalog    # same for the catalog MFE

# Single package / single test
cd packages/mfe_core && flutter test test/mfe_core_test.dart
cd packages/mfe_core && flutter test --plain-name "MicroBoundary"
cd packages/mfe_annotations && dart test   # pure-Dart packages (mfe_annotations, mfe_codegen, mfe_lints, contracts/*) use package:test
```

Codegen for a single package: `cd features/checkout_mfe && dart run build_runner build --delete-conflicting-outputs`. Generated files (`*.mfe.g.dart`, `*.sandbox.g.dart`, `*.tokens.g.dart`) are `build_to: source` and committed — regenerate them after changing annotations, generators, or token JSON; never hand-edit. Regenerate `design_tokens` first when token categories change, then every `features/*_mfe`.
