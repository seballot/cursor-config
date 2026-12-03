#!/usr/bin/env bash
# Interactive: add SSH key, then persist SSH_AUTH_SOCK for prod scripts / the agent.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=ssh-prod-lib.sh
source "$SCRIPT_DIR/ssh-prod-lib.sh"

if [[ -z "${SSH_AUTH_SOCK:-}" ]]; then
  eval "$(ssh-agent -s)"
fi

if (($# > 0)); then
  ssh-add "$@"
else
  ssh-add
fi

printf '%s\n' "$SSH_AUTH_SOCK" >"$AUTH_SOCK_FILE"
chmod 600 "$AUTH_SOCK_FILE"
ssh-add -l
echo "Saved agent socket for prod scripts: $AUTH_SOCK_FILE"