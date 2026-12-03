#!/usr/bin/env bash
# List Loki labels on production (read-only).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=ssh-prod-lib.sh
source "$SCRIPT_DIR/ssh-prod-lib.sh"
require_ssh_agent

exec ssh "${SSH_OPTS[@]}" "$PROD_SSH_TARGET" \
  'curl -fsS http://127.0.0.1:3100/loki/api/v1/labels'