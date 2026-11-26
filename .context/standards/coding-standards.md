# Coding Standards & Workspace Conventions

Operational Dart 3.9+ and Flutter engineering standards for `flutter_mfe`.

## State-Driven Design (SDD)

- Model intents, results, navigation addresses, navigation graph node specs, match outcomes, load states, and semantic design tokens as Dart 3 `sealed class` hierarchies with `final` leaves (`INV-03`).
- Prefer exhaustive `switch` expressions and statements over `if`/`else` chains on sealed unions; do not add `default:` catch-alls over sealed hierarchies so the compiler enforces coverage when new cases are introduced.
- Make illegal states unrepresentable at compile time through typed constructors and immutable `const` specs.

## Static Analysis & Formatting

- Root [`analysis_options.yaml`](../../analysis_options.yaml) enables strict typing (`strict-casts`, `strict-inference`, `strict-raw-types`).
- Unused imports, dead code, and analyzer infos are treated as gate failures under `dart analyze --fatal-infos`.
- Format changed Dart files with `dart format`.

## Code Generation Discipline

- Generators still write with `build_to: source`. That is not permission to treat every output as product source.
- **Ordinary generated implementation files are build artifacts.** Do not start committing them for new non-reference packages. This PR does not untrack or regenerate the legacy showcase outputs (`host_shell`, `catalog_mfe`, `checkout_mfe`, `design_tokens`); a repository-wide "stop committing `.g.dart`" migration is a separate change.
- **Intentionally committed reference artifacts** (executable documentation, checked by `codegen:check`):
  - reference-application federation (`*.mfe.g.dart`), descriptors (`*.descriptor.g.dart`), hosts (`*.host.g.dart`), and sandboxes (`*.sandbox.g.dart`), including Launchpad
  - distribution-required generated public API today: `packages/design_tokens/lib/tokens/default.tokens.g.dart`
  - any other output an explicit review agrees to version
- **Versioned verification artifacts**, not generator scratch: `contract.lock.json` and golden-test baselines.
- **Never commit** compiled application bundles, `.dart_tool/`, build caches, or temporary generation logs.
- **Never hand-edit generated code.** Change annotations, emitters, or `default.tokens.json`, regenerate, then reject drift. `dart run melos run codegen` orders dependents so design tokens and feature descriptors are produced before host composition. `dart run melos run codegen:check` fails when a committed `*.g.dart` is stale, missing, or hand-edited.

## Pub Workspace Membership

- `flutter_mfe` uses a Dart 3.9+ Pub Workspace with a single root `pubspec.lock`.
- Adding a new package requires adding its path to the `workspace:` array in root [`pubspec.yaml`](../../pubspec.yaml) and setting `resolution: workspace` in the package's `pubspec.yaml`.

## Scratch & Context Discipline

- **Scratch files:** Place all temporary reproduction scripts, one-off analysis snippets, or experimental files inside `.scratch/` (listed in [`.gitignore`](../../.gitignore)). Never leave scratch files in the repository root or package directories.
- **Context as code:** Maintain shared architecture, invariants, workflow rules, and design specs once inside `.context/`. Keep root agent entrypoints (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, etc.) as thin routers pointing to [`.context/index.md`](../index.md).
- **Comments & docstrings:** Preserve unrelated existing comments and docstrings; document public APIs with concise Dart `///` doc comments and explain non-obvious *why* invariants inline.
