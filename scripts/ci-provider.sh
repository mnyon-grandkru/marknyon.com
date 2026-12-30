#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROVIDER="${CI_PROVIDER:-github-actions}"

case "$PROVIDER" in
  github-actions | cloudflare | buildkite)
    if [[ "$PROVIDER" == "cloudflare" && -z "${CI_NODE_MAJOR:-}" ]]; then
      export CI_NODE_MAJOR=26
    fi
    printf '[ci-provider] Running checks via provider: %s\n' "$PROVIDER"
    if [[ -n "${CI_NODE_MAJOR:-}" ]]; then
      printf '[ci-provider] Node major: %s\n' "$CI_NODE_MAJOR"
    fi
    exec bash "$ROOT/scripts/ci-checks.sh"
    ;;
  *)
    printf '[ci-provider] Unknown CI_PROVIDER=%s (expected github-actions, cloudflare, or buildkite)\n' "$PROVIDER" >&2
    exit 1
    ;;
esac