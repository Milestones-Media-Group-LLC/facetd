# mmg_lints

Shared static analysis presets for Milestones Media Group Dart and Flutter workspaces.

## Presets

- `package:mmg_lints/dart.yaml`: Extends `package:lints/recommended.yaml` with `strict-casts`, `strict-inference`, `strict-raw-types`, and the MMG baseline lint rules. Use for pure-Dart packages so they never pull in Flutter.
- `package:mmg_lints/flutter.yaml`: Extends `package:flutter_lints/flutter.yaml` with `strict-casts`, `strict-inference`, `strict-raw-types`, and the MMG baseline lint rules. Use for Flutter apps and packages.

## Usage

Add `mmg_lints` as a pinned git dependency in your workspace root `pubspec.yaml`:

```yaml
dev_dependencies:
  mmg_lints:
    git:
      url: https://github.com/Milestones-Media-Group-LLC/flutter_mfe.git
      ref: <pinned-commit-sha>
      path: packages/mmg_lints
```

Then include the appropriate preset in `analysis_options.yaml`:

```yaml
include: package:mmg_lints/flutter.yaml
```
