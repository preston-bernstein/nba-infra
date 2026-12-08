#!/usr/bin/env bash
# up.sh must not crash on an empty UP_ARGS under bash 3.2 with set -u.
# Usage: ./scripts/test-up-empty-args.sh
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STUB="$(mktemp -d)"
trap 'rm -rf "$STUB"' EXIT
printf '#!/bin/sh\nexit 0\n' >"$STUB/docker"
chmod +x "$STUB/docker"

PATH="$STUB:$PATH" SKIP_API_BUILD=1 SKIP_PREDICTOR_SEED=1 SKIP_LOCKFILE_FIX=1 \
  /bin/bash "$ROOT/scripts/up.sh"
echo "test-up-empty-args.sh: ok."
