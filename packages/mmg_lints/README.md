# mmg_lints

Shared static analysis presets for Milestones Media Group Dart and Flutter workspaces.

## Distribution Policy

`mmg_lints` is marked `publish_to: "none"` in [`pubspec.yaml`](pubspec.yaml) and is **not published to `pub.dev`**.

- **Internal repositories** may continue referencing this package via a pinned Git dependency (`url: https://github.com/Milestones-Media-Group-LLC/facetd.git`, `path: packages/mmg_lints`) once `facetd` is public, or migrate to repository-local `analysis_options.yaml` presets.
- **External adopters of `facetd*` packages** do not take a transitive dependency on `mmg_lints`; use standard [`flutter_lints`](https://pub.dev/packages/flutter_lints) / [`lints`](https://pub.dev/packages/lints) alongside [`facetd_lints`](../facetd_lints) (`facetd_lint`) for architectural invariants (`INV-01..INV-08`).

## Presets

- `package:mmg_lints/dart.yaml`: Extends `package:lints/recommended.yaml` with `strict-casts`, `strict-inference`, `strict-raw-types`, and the MMG baseline lint rules. Use for pure-Dart packages so they never pull in Flutter.
- `package:mmg_lints/flutter.yaml`: Extends `package:flutter_lints/flutter.yaml` with `strict-casts`, `strict-inference`, `strict-raw-types`, and the MMG baseline lint rules. Use for Flutter apps and packages.

## Usage

Add `mmg_lints` as a pinned git dependency in your workspace root `pubspec.yaml`:

```yaml
dev_dependencies:
  mmg_lints:
    git:
      url: https://github.com/Milestones-Media-Group-LLC/facetd.git
      ref: <pinned-commit-sha>
      path: packages/mmg_lints
```

Then include the appropriate preset in `analysis_options.yaml`:

```yaml
include: package:mmg_lints/flutter.yaml
```
