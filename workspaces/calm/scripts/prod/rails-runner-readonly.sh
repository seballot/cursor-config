#!/usr/bin/env bash
# Read-only production Rails runner via calm-deploy wrapper (PostgreSQL read-only txn).
# Usage: rails-runner-readonly.sh '<ruby one-liner>'
# Optional: CALM_PROD_SKIP_LOCAL_DRY_RUN=1, CALM_PROD_SSH=root@49.13.157.107
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=ssh-prod-lib.sh
source "$SCRIPT_DIR/ssh-prod-lib.sh"
CALM_REPO="${CALM_REPO:-/home/sebastian/Work/calm}"
REMOTE_RUNNER="/opt/dhamma/calm/app-rails-runner-read-only.sh"

if (($# != 1)); then
  echo "Usage: $0 '<ruby code>'" >&2
  exit 1
fi

ruby_code="$1"

require_ssh_agent

if [[ "${CALM_PROD_SKIP_LOCAL_DRY_RUN:-}" != "1" ]] && [[ -d "$CALM_REPO" ]]; then
  if docker compose -f "$CALM_REPO/docker-compose.yml" exec -T app true >/dev/null 2>&1; then
    if ! docker compose -f "$CALM_REPO/docker-compose.yml" exec -T app \
      bin/rails runner "$ruby_code"; then
      echo "Local dry-run failed (prod run continues). Set CALM_PROD_SKIP_LOCAL_DRY_RUN=1 to hide." >&2
    fi
  fi
fi

run_remote() {
  local payload="$1"
  ssh "${SSH_OPTS[@]}" -tt "$PROD_SSH_TARGET" "${REMOTE_RUNNER} $(printf '%q' "$payload")"
}

if [[ "$ruby_code" == *$'\n'* ]] || ((${#ruby_code} > 500)); then
  tmp="$(mktemp)"
  trap 'rm -f "$tmp"' EXIT
  printf '%s' "$ruby_code" >"$tmp"
  remote_path="/tmp/calm-cursor-query-$$.rb"
  scp "${SSH_OPTS[@]}" "$tmp" "$PROD_SSH_TARGET:$remote_path"
  run_remote "load '${remote_path}'"
  ssh "${SSH_OPTS[@]}" "$PROD_SSH_TARGET" "rm -f '$remote_path'" || true
else
  run_remote "$ruby_code"
fi