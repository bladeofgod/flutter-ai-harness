#!/usr/bin/env bash
set -euo pipefail

# Preserve the same library topology for the legacy projection mutation probes.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
destination="${1:?projection mutant directory is required}"
cp "$ROOT/app/lib/src/harness_validator.dart" "$destination/"
cp "$ROOT/app/lib/src/codex_adapters.dart" "$destination/"
cp "$ROOT/app/lib/src/implementation_digest.dart" "$destination/"
cp "$ROOT/app/lib/src/maintenance_follow_ups.dart" "$destination/"
cp -R "$ROOT/app/lib/src/harness_validation" "$destination/"
