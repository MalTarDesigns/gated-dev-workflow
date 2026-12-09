# v0.4 plan: pre-launch review items 12 to 17

## Status

- **State:** in review (PR open)
- **Date:** 2026-11-09
- **Scope:** the "worth doing" items in `specs/prelaunch-review/review.md`, chosen as the launch set. Items 1 to 11 were done in v0.2.
- **Branch:** `feat/v0.4-launch-set`

## Items

| # | Item | Change | Check |
|---|---|---|---|
| 12 | AGENTS.md export | `init.sh` offers an `AGENTS.md` target when the project already has a separate one: a marked section with the four rules inline, frontmatter stripped, headings nested under it | Scratch repos with AGENTS.md, without it, and with CLAUDE.md linked to it; a second run is all `same` |
| 13 | Numbered criteria | `full-tier.md` numbers criteria `AC-1` onward; tasks, review and proof cite the ID; Given/When/Then is the fallback | Read-through; outcome case 02 still writes a spec |
| 14 | Reviewer warning | `init` step 5 warns when `default_reviewer` is empty | Read-through |
| 15 | Sandbox pointer | Both READMEs point to `/sandbox` and `sandbox.enabled`, checked against https://code.claude.com/docs/en/sandboxing | Docs fetched 2026-11-09 |
| 16 | Interactive gates | Both READMEs gain "It needs you at the keyboard" | Read-through |
| 17 | Outcome report | New `maltar:report` skill and `scripts/report.py`, stdlib only | Fixture with a missed stop, a stopped run, a bad line, `--since`, an empty log, no arguments |

## Found while verifying

- Outcome case 02 failed on `main` (0.3.2) as well, 2 of 2. The traces showed two causes. First, `grill` always asked before checking its stop condition and entered plan mode even inside a `/maltar:work` run. Second, the case's constraint ("existing users stay signed in") was impossible against its in-memory scaffold, so the run rightly stopped to ask. Both are fixed here. After the fix the case scored 0.92 over 3 runs (2 passes), and outcome case 01 passed.
- In a passing run the spec numbered its criteria `AC-1` to `AC-14`, which checks item 13 live.

## Deferred

Jira and Linear adapters (item 18, until there is a tracker to test against), a PR-as-gate mode, a demo repository and video, and the delegation head-to-head eval.
