#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
# Resolve the two packages outside the Flutter workspace. A Flutter SDK
# dependency anywhere in their transitive graph would fail plain dart pub get.
cp -R "$root/packages/mfe_annotations" "$scratch/mfe_annotations"
cp -R "$root/packages/mfe_runtime" "$scratch/mfe_runtime"
for package in mfe_annotations mfe_runtime; do
  sed '/^resolution:/d' "$scratch/$package/pubspec.yaml" > "$scratch/$package/pubspec.tmp"
  mv "$scratch/$package/pubspec.tmp" "$scratch/$package/pubspec.yaml"
done
cat > "$scratch/mfe_runtime/pubspec_overrides.yaml" <<'YAML'
dependency_overrides:
  mfe_annotations:
    path: ../mfe_annotations
YAML
cd "$scratch/mfe_runtime"
dart pub get
dart analyze --fatal-infos
dart test
# Drop test artifacts so the dry-run archive stays small and valid.
rm -rf build .dart_tool
dart pub publish --dry-run
