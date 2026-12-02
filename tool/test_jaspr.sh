#!/usr/bin/env bash
# Analyze and test the Jaspr packages outside the Flutter workspace.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

copy_package() {
  local name="$1"
  cp -R "$root/packages/$name" "$scratch/$name"
  sed '/^resolution:/d' "$scratch/$name/pubspec.yaml" > "$scratch/$name/pubspec.tmp"
  mv "$scratch/$name/pubspec.tmp" "$scratch/$name/pubspec.yaml"
}

copy_package mfe_annotations
copy_package mfe_runtime
copy_package mfe_codegen
copy_package mfe_jaspr
copy_package mfe_jaspr_codegen
copy_package mfe_lints

cat > "$scratch/mfe_jaspr/pubspec_overrides.yaml" <<'YAML'
dependency_overrides:
  mfe_annotations:
    path: ../mfe_annotations
  mfe_runtime:
    path: ../mfe_runtime
YAML

cat > "$scratch/mfe_jaspr_codegen/pubspec_overrides.yaml" <<'YAML'
dependency_overrides:
  mfe_annotations:
    path: ../mfe_annotations
  mfe_codegen:
    path: ../mfe_codegen
YAML

cat > "$scratch/mfe_codegen/pubspec_overrides.yaml" <<'YAML'
dependency_overrides:
  mfe_annotations:
    path: ../mfe_annotations
YAML

(
  cd "$scratch/mfe_jaspr"
  dart pub get
  dart analyze --fatal-infos
  dart test
)

(
  cd "$scratch/mfe_jaspr_codegen"
  dart pub get
  dart analyze --fatal-infos
  dart test
)

(
  cd "$scratch/mfe_lints"
  dart pub get
  dart test test/mfe_lints_test.dart
)
