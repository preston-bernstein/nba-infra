#!/usr/bin/env bash
# Fails if ci.yml can skip the compose config check.
# Usage: ./scripts/test-ci-compose.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if grep -q 'Skipping compose config' .github/workflows/ci.yml; then
  echo "FAIL: ci.yml skips compose config when sibling repos are missing" >&2
  exit 1
fi
if ! grep -q 'docker compose' .github/workflows/ci.yml; then
  echo "FAIL: ci.yml does not run docker compose config" >&2
  exit 1
fi
echo "test-ci-compose.sh: ok."
