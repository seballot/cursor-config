---
name: cursor-calm-workspace-config
description: >-
  Create or edit Cursor rules, skills, or hooks for the CALM repo. Use when
  adding project rules, agent skills, hooks.json, or anything under .cursor for
  calm — including questions about where those files live.
---

# CALM Cursor workspace config

## Symlink (read this first)

In CALM git checkouts (`/home/sebastian/Work/calm`, and the seating-plan
worktree), **`.cursor` entries are not normal folders**. They are symlinks:

```text
/home/sebastian/Work/calm/.cursor  →  /home/sebastian/.cursor/workspaces/calm
```

Worktrees created from a CALM checkout carry one symlink per entry
(`rules/`, `skills/`, `hooks/`, `hooks.json`, `environment.json`), all pointing
into that same directory.

If you need to create new rules/hooks/skills for CALM project, add them inside
`/home/sebastian/.cursor/workspaces/calm` and then commit and push in this
`/home/sebastian/.cursor` repository.

## Hooks

**Cursor refuses a symlinked project `hooks.json`** (`Refusing to load Project
hooks.json via symlink below workspace root` in the Hooks output channel), so
the CALM hooks are registered as **user hooks** instead:
`~/.cursor/hooks.json` (a real file) points at
`./workspaces/calm/hooks/*.sh`. Scripts still live here in `hooks/`; the
project-level `.cursor/hooks.json` symlink is ignored by Cursor, keep it only
as the source of truth for the config repo.

Never rely on a project hook for CALM behaviour — verify in the Hooks output
channel that it says `Loaded N user hook(s)`.

**Rules check before the agent reports done.** Cursor rules lose their grip on
long turns, so at `stop` the agent gets a follow-up asking it to re-read the
rules applying to the files it touched. One nudge per user message at most: the
turn that follows a nudge can finish.

- `hooks/mark-file-edited.sh` (`afterFileEdit`): appends the edited path to the
  task's list. Edits outside the workspace (scratch, `/tmp`) are ignored.
- `hooks/rules-check.sh` (`stop`): names the edited files (max 10, then `+ N
  more`) and asks the agent to re-read the rules applying to them. Silent for
  aborted runs, rule-less workspaces, and tasks that edited nothing — a pure
  discussion needs no check.
- `hooks/rules-check-reset.sh` (`beforeSubmitPrompt`): forgets both markers on a
  real user message. The follow-up itself is a user message, so prompts starting
  with `Before reporting done:` are ignored.

`stop` and `afterFileEdit` payloads carry `conversation_id`, `workspace_roots`
and (for edits) `file_path`, but never the list of edited files: the accumulated
marker is the only way to know what a task touched. Paths are stored absolute,
trimmed to the workspace-relative form when the nudge is built.

