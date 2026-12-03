---
name: prod-data
description: >-
  Read-only production data inspection for CALM via SSH and
  app-rails-runner-read-only.sh (PostgreSQL read-only transaction). Use when
  checking prod records, counts, or state. Triggers on production data, prod DB,
  rails runner prod, calm.dhamma.org console. Not for logs (use prod-logs).
---

# Production data (read-only)

## Production server: read-only only

Any access to production (`root@49.13.157.107`) must be **read-only**. No exceptions for the agent.

**Allowed**

- `rails-runner-readonly.sh` → `/opt/dhamma/calm/app-rails-runner-read-only.sh` only
- Loki read APIs (see **prod-logs**)
- Read-only inspection commands explicitly needed for debugging (e.g. `curl` to Loki)

**Forbidden**

- `app-console.sh`, `app-rails-runner.sh` (writable runner), interactive `rails c`
- Rails `--sandbox` on production (not true read-only; holds DB locks)
- Mutating SQL/Ruby (`update`, `delete`, `save`, `update_all`, jobs that write)
- Deploy, `docker exec` edits, restarts, file writes on the host, `rake` that changes data

If the task needs a write, stop and ask the user to do it manually outside this workflow.

## Access model

- **Agent path:** one-shot `rails runner`, not an interactive console.
- Server wrapper sets `SET default_transaction_read_only = on` then runs Ruby ([calm-deploy](https://github.com/dhammaorg/calm-deploy)).

**Local wrapper:**

```bash
~/.cursor/workspaces/calm/scripts/prod/rails-runner-readonly.sh '<ruby>'
```

Optional local dry-run in `docker compose` (failure does not block prod). SSH: `root@49.13.157.107` (`CALM_PROD_SSH`).

## SSH passphrase

The agent cannot type your key passphrase.

- **Before** the first prod command, ask whether SSH is ready; if not, ask the user to run:
  `~/.cursor/workspaces/calm/scripts/prod/register-ssh-agent.sh`
- After auth failure, **stop** and ask again — no retry loop.

## Query safety (LLM — not a regex script)

A shell heuristic cannot judge safety. **Before every prod run**, write a short **pre-flight** in chat:

1. **Intent** — what question this answers.
2. **Output shape** — exact keys/columns that will be printed (no surprise `inspect`).
3. **PII check** — if any person/comm/content field could appear, rewrite to counts, `exists?`, or `pick` on safe columns only.
4. **Read-only check** — confirm no create/update/delete/side effects.

Only then call `rails-runner-readonly.sh`. Do not paste raw prod output into chat when it contains PII — summarize with ids and aggregates.

### Safe patterns

- `.count`, `.exists?`, `.distinct.count`
- `.pluck(:id)` or other non-PII ids
- `.where(id: …)` scoped by id from ticket (not email)
- Aggregates, `pick(:status, :updated_at)` on known-safe columns
- `p({ id: x, status: y })` — small hashes

### Avoid unless rewritten

- `emails`, `phone`, names, addresses, `form_data`, `enrolment`, `segments`
- `first` / `last` / `take` on `Person`, `CourseApplication`, transmissions
- `pp`, `inspect`, `.to_json` on models
- Broad scans on people/comm tables
- Full Twilio/email/SMS bodies

If the ticket only has an email, ask for a **record id** or use a count-only check.

## Workflow

1. Local schema/model check if uncertain.
2. Pre-flight (above).
3. Local `rails runner` dry-run when docker app is healthy.
4. `rails-runner-readonly.sh '…'`
5. Summarize; redact.

For **logs**, use **prod-logs**.

## Lessons from real use

- `register-ssh-agent.sh` is required — agent shells do not share your terminal's agent otherwise.
- Local dry-run may fail (Bundler/gems) while prod still works; do not treat dry-run failure as proof the Ruby is wrong.
- `CourseApplication.count`-style queries are ideal smoke tests.