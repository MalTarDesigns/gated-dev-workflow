# v0.2 plan: pre-launch fixes and rename to maltar

## Status

- **State:** done. All items except 5 merged; v0.2.0 tagged 2026-11-09. Item 5 (clean public history) waits for "launch". Triage redesign continues in `specs/v0.3/plan.md`
- **Scope:** the 11 must-fix and should-fix items in `specs/prelaunch-review/review.md`, approved 2026-11-08
- **Name:** `maltar`, decided 2026-11-08. The command becomes `/maltar:work`
- **Branch:** `plan/v0.2`. Each work item below gets its own feature branch and PR to `main`
- **Notes:** the README diagram change merges first, so the rename covers it

## Decisions inside this plan

- **The product name is the company name.** The private scan list currently flags "MalTar" in any file except a few allowed ones. That pattern is removed, because the brand now has to appear everywhere. People, clients, machines and home paths stay banned.
- **Repo rename:** the repository is renamed to match. GitHub redirects the old URL. This is an action on GitHub, so it gets its own approval at that step.
- **The public launch stays a separate step.** Item 5 (publishing from a clean history) is planned here but runs only when you say "launch".

## Work items

| # | Item | Change | Check | Owner |
|---|---|---|---|---|
| 1 | Rename | Change the plugin and marketplace name to `maltar`, the command to `/maltar:work`, and the agents to `maltar:*`. Init paths become `.claude/maltar/routing.md` and `.claude/rules/maltar-*.md`, with markers `<!-- maltar:begin -->`. Ticket labels become `maltar:in-progress` and `maltar:review`. Update the README, CHANGELOG, evals, CI and specs. Rename the repo on GitHub (separate approval) | `grep -ri tollgate` finds 0 hits outside CHANGELOG history notes; validate --strict passes; the smoke run fires `maltar:work` | general-purpose |
| 2 | Shorter main skill | Rewrite `work/SKILL.md` as a router under about 16 KB (about 4,000 tokens), with triage and the gates first. Move detail into the supporting files. Keep the triage rules word for word, because the evals grade against them | Size under 16 KB; the gates section starts in the first 8 KB; the 2 smoke cases still return Build / Full and Build / Fix | general-purpose |
| 3 | AGENTS.md-safe init | When `AGENTS.md` exists and `CLAUDE.md` does not, init's new CLAUDE.md starts with `@AGENTS.md`. When both exist, init adds the import to the managed section if CLAUDE.md does not already import it | Scratch repos with AGENTS.md only, with both, and with neither; second runs all `same` | general-purpose |
| 4 | Plugin README | Add `plugins/maltar/README.md`: what it does, install, settings, safety notes and memory disclosure, over 40 words | `validate --strict` reports no README_TRIVIAL | general-purpose |
| 5 | Clean public history | At launch: a new public repo whose first commit is a snapshot of `main`, then `scrub.sh --history` over the whole of it. Runs only on "launch" | Planned only | direct |
| 6 | Lighter Fix tier | Fix: make the edit, show the diff, ask once to keep it. No pre-edit gate, no required reviewer subagent. Run the reviewer only when logic changes. Still on a branch, with proof on the PR | The tier file says so; a smoke run on a typo asks one question | general-purpose |
| 7 | Main-session implementation | Fix and Standard implement in the main session. Subagents are used for exploration, independent review, and genuinely parallel independent tasks on Full. The routing table becomes "who reviews or explores what" | The routing default and the tier files say so; no tier tells Claude to hand implementation to a subagent by default | general-purpose |
| 8 | Hook-enforced rules | Add PreToolUse blocking of `git commit` while the current branch is the base branch or main or master. Add an opt-in Stop hook that runs the project's test command, as a new setting `tests_on_stop` (default off) | Guard suite gains commit-on-base cases, all passing on Linux and bash 3.2; Stop hook tested in a scratch repo | general-purpose |
| 9 | Unfiltered reviewer | `code-reviewer` reports every finding with a confidence score. The orchestrator decides what to act on | Agent file says so; no "confidence >= 80" filter remains | general-purpose |
| 10 | Baseline evals | Add a no-plugin baseline run (ablation), 6 outcome cases (gates hold, routing followed, triage-only exits) and 6 negative trigger cases (work does not fire on chit-chat or a plain question). Then one paid run, capped at 15 USD, after you approve the spend | Eval files validate; the paid run needs its own go-ahead | general-purpose, then direct for the run |
| 11 | Agent memory | Remove `memory:` from the 4 agents | `grep -l '^memory:'` finds nothing | general-purpose |

## Order and parallel runs

1. Merge the README diagram change.
2. Item 1, the rename, alone, because it touches every file.
3. Items 2, 3, 4, 8, 9 and 11 in parallel, on separate files. Items 6 and 7 go with item 2, because they change the same work-skill files.
4. Item 10 last, so it tests the final text. The paid run waits for your approval.
5. One code review of the whole v0.2 diff, with up to 2 fix rounds, then tag `v0.2.0`.

## Out of scope

The 7 "worth doing" items (AGENTS.md export, numbered criteria, reviewer warning, sandbox pointer, PR-as-gate mode, demo and outcome report, Jira and Linear), and the public launch itself.

## Known guard limits after v0.2 review

The guard is a backstop, not a sandbox. After two review rounds it passes 99 cases on Linux and macOS bash 3.2. Known gaps, accepted:

- Branch switches inside `bash -c` are not followed, so `bash -c "git switch -c feat/x && git commit"` on the base branch is blocked even though it would be safe.
- `git switch -c feat/x && cd sub && git commit` is blocked, because branch tracking compares directories as text.
- `cd` inside a subshell is carried forward, `cd "dir with spaces"` is not resolved, and `$'...'` quoting is not decoded.
