# facetd_cli

Onboarding and architectural verification CLI for Facetd microfrontend workspaces.

## Installation

```bash
dart pub global activate facetd_cli
```

## Quick start

```bash
facetd init my_app
cd my_app
facetd add billing --target both
facetd check .
```

## Commands

- `facetd init [dir]` — Scaffold a minimal working Facetd workspace (host + contract + MFE + `analysis_options.yaml` + `AGENTS.md`). Runs interactively in a TTY when flags are omitted, or non-interactively with flags / in CI.
- `facetd add [name]` — Scaffold a compliant contract + MFE pair (`--target flutter|jaspr|both`, `--headless`, `--contract-only`, `--mfe-only`, `--route`), register workspace paths in root `pubspec.yaml`, run codegen + lockfile update, and print the `Mount(...)` snippet.
- `facetd check [dir] [--json] [--sarif] [--update-locks]` — Verify `INV-01..INV-08` architectural invariants using `facetd_lints`.
- `facetd inspect [dir] [--json]` — Emit the workspace AST introspection snapshot.
