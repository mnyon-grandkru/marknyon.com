#!/usr/bin/env bash
# Portable CI checks from .github/workflows/ (static.yml test job; deploy-cloudflare.yml test steps).
# Set CI_CHECKS to a comma-separated subset: node,npm-ci,test
set -uo pipefail

ROOT="$( set -e; cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ALL_CHECKS=(node npm-ci test security-audit)
if [[ -n "${CI_CHECKS:-}" ]]; then
  if [[ "$CI_CHECKS" == *$'\n'* || "$CI_CHECKS" == *$'\r'* ]]; then
    printf '[ci-checks] CI_CHECKS must be a single line (no newlines)\n' >&2
    exit 1
  fi
  IFS=',' read -ra SELECTED <<< "${CI_CHECKS}"
else
  SELECTED=("${ALL_CHECKS[@]}")
fi

is_known_check() {
  local name="$1"
  for known in "${ALL_CHECKS[@]}"; do
    if [[ "$known" == "$name" ]]; then
      return 0
    fi
  done
  return 1
}

validate_ci_checks_selection() {
  local c normalized ran_any=0
  for c in "${SELECTED[@]}"; do
    normalized="${c//[[:space:]]/}"
    if [[ -z "$normalized" ]]; then
      printf '[ci-checks] CI_CHECKS contains an empty token\n' >&2
      return 1
    fi
    if ! is_known_check "$normalized"; then
      printf '[ci-checks] Unknown CI_CHECKS token: %s (known: %s)\n' "$normalized" "${ALL_CHECKS[*]}" >&2
      return 1
    fi
    ran_any=1
  done
  if [[ $ran_any -eq 0 ]]; then
    printf '[ci-checks] CI_CHECKS selected no checks\n' >&2
    return 1
  fi
}

if ! validate_ci_checks_selection; then
  exit 1
fi

should_run() {
  local name="$1"
  for c in "${SELECTED[@]}"; do
    c="${c//[[:space:]]/}"
    if [[ "$c" == "$name" ]]; then
      return 0
    fi
  done
  return 1
}

CI_NODE_MAJOR="${CI_NODE_MAJOR:-20}"

ensure_node_major() {
  local installed
  if ! command -v node >/dev/null 2>&1; then
    echo "Node.js is not installed; expected major ${CI_NODE_MAJOR}." >&2
    return 1
  fi
  installed="$(node -p "process.versions.node.split('.')[0]")"
  if [[ "$installed" != "$CI_NODE_MAJOR" ]]; then
    echo "Expected Node ${CI_NODE_MAJOR}, found Node $(node -v)." >&2
    return 1
  fi
  node -v
}

declare -A STEP_STATUS=()
declare -A STEP_SECONDS=()
FAILED=0
TOTAL_START=$(date +%s)

# Run commands in a subshell with errexit. Do not write "( set -e; ... ) || ..." because
# a trailing || disables errexit inside the subshell, so only the last command counts.
subshell_errexit() {
  local code
  set +e
  (
    set -e
    "$@"
  )
  code=$?
  return "$code"
}

run_step() {
  local key="$1"
  local label="$2"
  shift 2
  local start end elapsed code
  start=$(date +%s)
  set +e
  subshell_errexit "$@"
  code=$?
  set -e
  end=$(date +%s)
  elapsed=$((end - start))
  STEP_SECONDS[$key]=$elapsed
  if [[ $code -eq 0 ]]; then
    STEP_STATUS[$key]="PASS"
    printf '[ci-checks] %s: PASS (%ss)\n' "$label" "$elapsed"
  else
    STEP_STATUS[$key]="FAIL"
    FAILED=1
    printf '[ci-checks] %s: FAIL (%ss, exit %s)\n' "$label" "$elapsed" "$code"
  fi
}

if should_run node; then
  run_step node "Node ${CI_NODE_MAJOR}" ensure_node_major
fi

if should_run npm-ci; then
  run_step npm-ci "npm ci" npm ci
fi

if should_run test; then
  run_step test "npm test" npm test
fi


run_security_node_audit() {
  # Production deps only: deploy is static files from public/ (no runtime npm). Dev high findings (jest, wrangler) are out of scope.
  node scripts/audit-allowlist.mjs --tool npm --allow scripts/audit-allowlist.txt
}


# Stack security scans
if should_run security-audit; then
  run_step security-audit "npm audit --audit-level=high with advisory allowlist" run_security_node_audit
fi

TOTAL_END=$(date +%s)
TOTAL_ELAPSED=$((TOTAL_END - TOTAL_START))

printf '\n[ci-checks] Summary (total %ss)\n' "$TOTAL_ELAPSED"
for key in "${ALL_CHECKS[@]}"; do
  if should_run "$key"; then
    status="${STEP_STATUS[$key]:-SKIP}"
    secs="${STEP_SECONDS[$key]:-0}"
    printf '  - %s: %s (%ss)\n' "$key" "$status" "$secs"
  fi
done

if [[ $FAILED -ne 0 ]]; then
  printf '[ci-checks] Overall: FAIL\n'
  exit 1
fi

printf '[ci-checks] Overall: PASS\n'
exit 0