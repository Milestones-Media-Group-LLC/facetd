#!/usr/bin/env bash
# Analyze and test all pure-Dart & Jaspr packages outside the Flutter workspace.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

cp "$root/analysis_options.yaml" "$scratch/analysis_options.yaml"

cat > "$scratch/pubspec.yaml" <<'YAML'
name: pure_dart_jaspr_workspace
environment:
  sdk: "^3.14.0"

workspace:
  - packages/facetd_core
  - packages/facetd_runtime
  - packages/facetd_tokens_core
  - packages/facetd_tokens_jaspr
  - packages/facetd_ui
  - packages/facetd_jaspr
  - packages/facetd_ui_jaspr
  - packages/facetd_codegen
  - packages/facetd_jaspr_codegen
  - packages/facetd_lints
  - packages/mmg_lints
  - contracts/launchpad_tasks_contract
  - packages/launchpad_tasks_feature
  - features/launchpad_tasks_jaspr_mfe
  - apps/launchpad_jaspr

dev_dependencies:
  mmg_lints: any
YAML

copy_pkg() {
  local rel="$1"
  mkdir -p "$(dirname "$scratch/$rel")"
  cp -R "$root/$rel" "$scratch/$rel"
  rm -rf "$scratch/$rel/.dart_tool"
}

for pkg in \
  packages/facetd_core \
  packages/facetd_runtime \
  packages/facetd_tokens_core \
  packages/facetd_tokens_jaspr \
  packages/facetd_ui \
  packages/facetd_jaspr \
  packages/facetd_ui_jaspr \
  packages/facetd_codegen \
  packages/facetd_jaspr_codegen \
  packages/facetd_lints \
  packages/mmg_lints \
  contracts/launchpad_tasks_contract \
  packages/launchpad_tasks_feature \
  features/launchpad_tasks_jaspr_mfe \
  apps/launchpad_jaspr; do
  copy_pkg "$pkg"
done

(
  cd "$scratch"
  dart pub get
  dart analyze --fatal-infos

  for pkg in \
    packages/facetd_core \
    packages/facetd_runtime \
    packages/facetd_tokens_core \
    packages/facetd_tokens_jaspr \
    packages/facetd_ui \
    packages/facetd_jaspr \
    packages/facetd_ui_jaspr \
    packages/facetd_codegen \
    packages/facetd_jaspr_codegen \
    contracts/launchpad_tasks_contract \
    packages/launchpad_tasks_feature \
    apps/launchpad_jaspr; do
    echo "Testing $pkg (pure Dart)..."
    (cd "$pkg" && dart test)
  done

  echo "Testing packages/facetd_lints (FacetdLinter suite)..."
  (cd packages/facetd_lints && dart test --name "FacetdLinter")
)
