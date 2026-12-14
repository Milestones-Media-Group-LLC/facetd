# facetd_lints

The `facetd_lint` command enforces the architecture rules of **[Facetd](https://github.com/Milestones-Media-Group-LLC/flutter_mfe)** (*Many facets. One experience.*) workspaces.

## Rules

| Rule | Checks that |
| --- | --- |
| INV-01 | Feature MFEs never import other feature MFEs. |
| INV-02 | Contracts and pure-Dart packages do not import Flutter, `material_ui`, `cupertino_ui`, or `dart:ui`. |
| INV-03 | Intents, results, and addresses are sealed hierarchies with final leaves. |
| INV-04 | Feature MFEs do not use raw `Color(0x…)` or `Colors.*` literals. |
| INV-05 | Mounted routes are wrapped in `MicroBoundary` with a child scope. |
| INV-06 | Contracts declare a version and commit a `contract.lock.json` that matches their public surface. |
| INV-07 | Generated descriptors stay import-free, and hosts import UI MFEs only `deferred as`. |
| INV-08 | Flutter packages, features, and apps use `material_ui` / `cupertino_ui` instead of `package:flutter/material.dart` or `package:flutter/cupertino.dart`. |
| INV-09 | Feature MFEs route via `MicroNavigation` / `MicroRouterDelegate` instead of `Navigator.pushNamed`. |

## Workspace layout

By default, `facetd_lint` scans these top-level directories (override with `--roots=<dirs>`):

```text
apps/        host applications
contracts/   *_contract packages
features/    *_mfe packages
packages/    shared libraries
```

When `--roots` points at custom directories (for example `--roots=modules,shell`), packages ending in `_mfe` and `_contract` are still recognized automatically.

## Usage

```yaml
dev_dependencies:
  facetd_lints: ^0.1.0
```

```bash
dart run facetd_lints:facetd_lint [root-dir] [--quiet] [--disable=<rules>] [--roots=<dirs>]
dart run facetd_lints:facetd_lint [root-dir] [--roots=<dirs>] [--json | --sarif | --introspect]
dart run facetd_lints:facetd_lint [root-dir] [--roots=<dirs>] --update-contract-locks
```

- `--disable`: comma-separated rule IDs to skip (for example `--disable=INV-04,INV-08` when adopting incrementally).
- `--roots`: comma-separated directories relative to the workspace root (for example `--roots=packages,apps`).
- `--update-contract-locks`: rewrites `contract.lock.json` for every versioned contract under the configured roots; commit the result after a deliberate contract change.

The command exits with `0` when clean, `1` on violations, and `2` when it cannot find a workspace or receives invalid arguments. The same checks are available as a library: `FacetdLinter`, `FacetdWorkspaceScanner`, `FacetdWorkspaceIntrospection`, and `ContractSurface`.

## License

MIT. See [LICENSE](LICENSE).
