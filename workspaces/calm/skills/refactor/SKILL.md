---
name: refactor
description: >-
  Clean up and simplify work in progress. Use when asked to refactor, simplify,
  clean up, or review current changes against the repo rules (useless comments,
  one-off helpers, weak tests, dead code).
---

# Refactor current changes

## Scope

Default: uncommitted work.

- `git status --short` then `git diff` for modified files.
- Read untracked files in full.
- Branch-wide clean-up only when the user asks for it (`git diff origin/master...`).

Never touch files outside the scope.

## 1. Re-read the rules

Re-read the rules that apply to this workspace, then check each file against them.

- `.cursor/rules/coding.mdc` — always (colocated one-off logic, comments).
- Other `.cursor/rules/*.mdc` when their globs match the diff

Checklist:

- Comments that restate the code → delete.
- Commented-out code, debug output, `TODO` without a reason → delete.
- One-off expression extracted into a helper / model method / partial → inline it.
- Logic repeated 3+ times → extract.
- Tests asserting view implementation (CSS, icons, markup, labels) or covering framework behaviour → delete.
- Dead branches, unused params, unused translations, unreachable code → delete.

## 2. Look for simplification

Re-read the diff and look if the code could be simplified/improved.

## 3. Report

Short: what was removed, what was simplified, what was left alone. Mention anything you deliberately skipped and why.
