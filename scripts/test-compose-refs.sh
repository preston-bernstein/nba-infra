#!/usr/bin/env bash
# Fails if a tracked file names a docker-compose*.yml that is not tracked.
# Usage: ./scripts/test-compose-refs.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail=0
tracked="$(git ls-files)"
while IFS= read -r name; do
  if ! grep -qxF "$name" <<<"$tracked"; then
    echo "FAIL: $name is named in a tracked file but is not tracked" >&2
    fail=1
  fi
done < <(git grep -hoE 'docker-compose[A-Za-z0-9_.-]*\.yml' -- . | sort -u)
if [[ "$fail" -ne 0 ]]; then
  exit 1
fi
echo "test-compose-refs.sh: all compose file names exist."
