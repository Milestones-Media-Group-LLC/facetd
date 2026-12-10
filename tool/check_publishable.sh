#!/usr/bin/env bash
# Runs `dart pub publish --dry-run` for every package under packages/ that
# does not opt out with `publish_to: none`, and fails if any has warnings.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
status=0
for pubspec in "$root"/packages/*/pubspec.yaml; do
  dir="$(dirname "$pubspec")"
  if grep -qE '^publish_to: *"?none"?' "$pubspec"; then
    echo "skip $(basename "$dir") (publish_to: none)"
    continue
  fi
  echo "dry-run $(basename "$dir")"
  if ! (cd "$dir" && dart pub publish --dry-run >/tmp/publish-dry-run.log 2>&1); then
    cat /tmp/publish-dry-run.log
    status=1
  fi
done
exit "$status"
