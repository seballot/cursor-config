# Shared production SSH settings (source, do not execute).
_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROD_SSH_TARGET="${CALM_PROD_SSH:-root@49.13.157.107}"
AUTH_SOCK_FILE="${CALM_PROD_SSH_AUTH_SOCK_FILE:-$_LIB_DIR/.ssh-auth-sock}"
# No BatchMode — interactive terminal can use ssh-agent; agent relies on pre-loaded keys.
SSH_OPTS=(-o ClearAllForwardings=yes -o ConnectTimeout=15)

load_ssh_auth_sock() {
  if [[ -n "${SSH_AUTH_SOCK:-}" ]] && ssh-add -l >/dev/null 2>&1; then
    return 0
  fi
  if [[ -f "$AUTH_SOCK_FILE" ]]; then
    export SSH_AUTH_SOCK
    SSH_AUTH_SOCK="$(<"$AUTH_SOCK_FILE")"
    if ssh-add -l >/dev/null 2>&1; then
      return 0
    fi
  fi
  return 1
}

require_ssh_agent() {
  if load_ssh_auth_sock; then
    return 0
  fi
  echo "No SSH key loaded in ssh-agent (prod: ${PROD_SSH_TARGET})." >&2
  echo "In a Cursor terminal, run:" >&2
  echo "  $_LIB_DIR/register-ssh-agent.sh" >&2
  echo "(loads your key and shares the agent socket with Cursor scripts)" >&2
  return 1
}