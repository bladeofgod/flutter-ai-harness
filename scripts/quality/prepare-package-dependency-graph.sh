#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SNAPSHOT="$ROOT/app/.dart_tool/pub-deps.snapshot.json"

mkdir -p "$(dirname "$SNAPSHOT")"
bash "$ROOT/scripts/dart-tool.sh" run tool/check_package_dependencies.dart \
  --write-snapshot "$SNAPSHOT" \
  --workspace-root "$ROOT/app"
