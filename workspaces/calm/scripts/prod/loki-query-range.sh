#!/usr/bin/env bash
# Time-scoped Loki query_range on production (read-only).
# Usage: loki-query-range.sh '<logql>' [hours_back] [limit]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=ssh-prod-lib.sh
source "$SCRIPT_DIR/ssh-prod-lib.sh"

if (($# < 1)); then
  echo "Usage: $0 '<logql>' [hours_back=1] [limit=50]" >&2
  exit 1
fi

query="$1"
hours="${2:-1}"
limit="${3:-50}"
require_ssh_agent

query_b64=$(printf '%s' "$query" | base64 -w0)

remote=$(cat <<EOF
set -euo pipefail
query=\$(printf '%s' '${query_b64}' | base64 -d)
end=\$(date +%s%N)
start=\$((end - ${hours} * 3600 * 1000000000))
curl -fsS -G http://127.0.0.1:3100/loki/api/v1/query_range \\
  --data-urlencode "query=\$query" \\
  --data-urlencode "start=\$start" \\
  --data-urlencode "end=\$end" \\
  --data-urlencode "limit=${limit}" \\
  --data-urlencode "direction=backward"
EOF
)

exec ssh "${SSH_OPTS[@]}" "$PROD_SSH_TARGET" "$remote"