---
name: retro
description: Looks back over past maltar runs or one named session and proposes changes to the project's setup, such as hooks, checks, reviewer rules, CLAUDE.md, rules files and navigation pointers, so the next runs go better. Proposes only, and writes nothing without approval. Use when the user runs "/maltar:retro", or asks for a retrospective or what to improve after a run.
disable-model-invocation: true
argument-hint: "[session, PR, spec folder, or period]"
allowed-tools: Read, Glob, Grep, Bash(git log *), Bash(git show *), Bash(python3 ${CLAUDE_PLUGIN_ROOT}/skills/report/scripts/report.py *), AskUserQuestion
---

# Retro

Scope: `$ARGUMENTS`. When it is empty, review the current session.

Close-out already routes the lessons of a single run. A retro looks across runs, at the setup around them: what Claude could not find, what it had to be told twice, and what a check could have caught.

## 1. Gather the evidence

Read what exists, and treat it as the record of what happened:

- The current conversation, or the session, PR or `specs/<slug>/` folder named in the scope.
- The run records, via `maltar:report` with the period from the scope (data folder `${CLAUDE_PLUGIN_DATA}`), and `triage-corrections.jsonl` in the same folder.
- `git log` for the period: reverts, fix-ups, and "address review" commits.
- The project's `CLAUDE.md`, `.claude/rules/` and `.claude/maltar/routing.md`.

## 2. Look for these

| Look for | Signal | Usual fix |
|---|---|---|
| Slow to find something | Many searches before the right file, or the same file found again in later runs | A one-line pointer in `CLAUDE.md` or a path-scoped rule in `.claude/rules/` |
| A mistake a check could catch | The same review finding or fix-up commit more than once | A lint rule, a type, a test or a command hook. A hook beats a sentence in CLAUDE.md |
| A review rule that's missing or unclear | The reviewer missed it, or flagged it inconsistently | A line in `.claude/rules/`, which the reviewer reads |
| Instructions that don't change behavior | A rule broken anyway, or one that only restates what Claude does by default | Delete it, or turn it into a check |
| CLAUDE.md too long | Over 200 lines, or architecture overviews and directory listings | Move detail into skills or path-scoped rules, and keep pointers |
| Expensive tool use | Large outputs read in full, the same command repeated, or a subagent used for a small task | A narrower command, a script, or doing the work directly |
| Missing information | Claude guessed at something a log, a doc or read-only access would have answered | Note where to find it, or ask the user for access |
| Wrong triage or routing | A track or tier corrected at Gate 0, or work sent to the wrong agent | Route it as close-out Step 4 says: a triage eval case plus a rule change, or a routing.md row |

## 3. Propose

Show at most 7 proposals, the most costly problem first. For each one, give:

- **What happened:** one line, with the evidence (a commit, a run record, a turn).
- **Change:** the exact file and the text or check to add, change or delete.
- **Why it works:** a hook or check makes it happen every time, while a sentence relies on being read.

Then ask with `AskUserQuestion` which proposals to apply. Apply only those. Changes to the maltar plugin itself go in its source repo as a note or a PR, never in the installed copy.
