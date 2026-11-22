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

- Generated artifacts (`*.tokens.g.dart`, `*.mfe.g.dart`, `*.descriptor.g.dart`, `*.host.g.dart`, `*.sandbox.g.dart`) are configured with `build_to: source` and committed to the repository.
- **Never hand-edit generated files.** Edit the source annotations, emitters, or `default.tokens.json`, then regenerate via `dart run melos run codegen` (tokens first if token categories changed) and verify cleanliness with `dart run melos run codegen:check`.

## Pub Workspace Membership

- `flutter_mfe` uses a Dart 3.9+ Pub Workspace with a single root `pubspec.lock`.
- Adding a new package requires adding its path to the `workspace:` array in root [`pubspec.yaml`](../../pubspec.yaml) and setting `resolution: workspace` in the package's `pubspec.yaml`.

## Scratch & Context Discipline

- **Scratch files:** Place all temporary reproduction scripts, one-off analysis snippets, or experimental files inside `.scratch/` (listed in [`.gitignore`](../../.gitignore)). Never leave scratch files in the repository root or package directories.
- **Context as code:** Maintain shared architecture, invariants, workflow rules, and design specs once inside `.context/`. Keep root agent entrypoints (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, etc.) as thin routers pointing to [`.context/index.md`](../index.md).
- **Comments & docstrings:** Preserve unrelated existing comments and docstrings; document public APIs with concise Dart `///` doc comments and explain non-obvious *why* invariants inline.
