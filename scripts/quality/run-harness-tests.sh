#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Discover every root tool test, including the complete unfiltered catalog.
# New *_test.dart files belong to this gate without maintaining another list.
bash "$ROOT/scripts/dart-tool.sh" test test
