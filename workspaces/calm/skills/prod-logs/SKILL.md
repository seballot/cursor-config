---
name: prod-logs
description: >-
  Read-only production log searches for CALM (Loki on calm.dhamma.org via SSH).
  Use when debugging production incidents, errors, request ids, or checking whether
  an event appears in prod logs. Triggers on prod logs, Loki, calm.dhamma.org logs,
  production errors.
---

# Production logs (read-only)

## Production server: read-only only

Any access to production (`root@49.13.157.107`) must be **read-only**. No exceptions for the agent.

**Allowed:** Loki `labels` / `query_range` / `query` (read APIs), narrow `curl` to `127.0.0.1:3100` for logs.

**Forbidden:** deploy, container restarts, editing files on the host, writable Rails console/runner, Rabbitmq/Redis/Postgres mutations, Grafana changes via API unless read-only Explore equivalents.

SSH: `root@49.13.157.107` (`CALM_PROD_SSH`).

## SSH passphrase

- **Before** the first prod command, ask whether SSH is ready; if not, ask the user to run:
  `~/.cursor/workspaces/calm/scripts/prod/register-ssh-agent.sh`
- After auth failure, **stop** and ask again — no retry loop.

## Scripts

- `~/.cursor/workspaces/calm/scripts/prod/loki-labels.sh`
- `~/.cursor/workspaces/calm/scripts/prod/loki-query-range.sh '<logql>' [hours] [limit]`

Reference: [work-on-our-servers.md](../../../Work/calm/doc/sysadmin/work-on-our-servers.md).

## Log output safety (LLM — not grep rules)

Log lines often contain **PII** (IPs, user ids, parameters). Before pulling logs:

1. State the **smallest** LogQL and time window.
2. Prefer aggregates on the server (count distinct `[User id: …]`) over dumping lines into chat.
3. In chat: summarize counts and patterns — do not paste multi-line request logs with parameters or bodies.

## Rules

- Read-only Loki only.
- Start small: one container, ≤1 h (or one calendar UTC day), `limit` ≤50, one text filter.
- After **2** parse errors, revert to last known-good LogQL; change one piece at a time.
- Verify labels with `loki-labels.sh` — use `container_name="calm_app_server"` for Rails requests.
- **Approval** before: window >6 h without tight filter, huge limits, expensive regex scans.

## Request / URL analytics

Rails logs use `Started GET "/en/…"` with `[User id: …]` (see `config/application.rb` log tags).

- Confirm the **real route** locally (`bin/rails routes`) — e.g. list UI is `/en/location_tree`, not `GET /en/locations`.
- **Exact path** vs **prefix** (`/en/locations` vs `/en/locations/123/edit`) changes counts.
- For "yesterday", use a **calendar UTC day** window, not only `hours_back` from now.
- `loki-query-range.sh` is for recent hours; for a full UTC day, run aggregation on the server (small Python + Loki API) and return JSON counts only.

## Known-good LogQL

```text
{container_name="calm_app_server"} |= "ERROR"
{container_name="calm_app_server"} |= "Started GET"
{container_name="calm_app_server"} |= "Started GET \"/en/location_tree\""
```

OR across terms: separate narrow queries, do not invent unsupported LogQL.

## Workflow

1. `loki-labels.sh` if unsure of labels.
2. `loki-query-range.sh '{container_name="calm_app_server"} |= "…"' 1 50`
3. Widen one dimension at a time.
4. Summarize; redact.

For **DB**, use **prod-data**.

## Lessons from real use

- `loki-query-range.sh` must pass LogQL via base64 on the remote side (quoting broke `curl` with 400).
- `calm_traefik` had no useful lines in Loki for our tests — prefer `calm_app_server` for HTTP paths.
- `|= "locations"` matches unrelated parameter blobs; prefer `Started GET "` + path.