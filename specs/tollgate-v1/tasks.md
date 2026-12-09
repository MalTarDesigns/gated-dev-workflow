# tollgate v1 tasks (phases 1 and 2)

Order follows `design.md` section 9. One commit per task, on a feature branch, merged through a PR. "AC" numbers refer to `design.md` section 8.

Routing note: no specialist agent owns plugin markdown, bash tooling or config scrubbing, so the tasks go to `general-purpose`.

| # | Task | Covers | Agent | Check |
|---|---|---|---|---|
| 1 | Repo skeleton: LICENSE (Apache-2.0), NOTICE, README stub, `.gitignore`, `marketplace.json`, minimal `plugin.json` | setup, AC1 | general-purpose | `claude plugin validate plugins/tollgate --strict` and `claude plugin validate .` pass |
| 2 | Scrub: `scripts/scrub.sh`, `scrub/banned.txt`, `scrub/allow.txt`, private list at `~/.config/tollgate/scrub-private.txt` | AC2, AC3, AC13 | general-purpose | A planted token exits 1 without printing it; allowlisted "MalTar Designs" passes |
| 3 | Guard hook: `pretool-guard.sh`, `lib/platform.sh`, `hooks.json`, `${CLAUDE_PLUGIN_ROOT}` paths, base_branch block | AC11 | general-purpose | Force-push JSON piped in exits 2; `ls` exits 0 |
| 4 | Copy the 10 called skills, namespace cross-references, fix `post-proof.sh` path | AC5, AC13 | general-purpose | validate and scrub pass on `skills/` |
| 5 | Copy the 6 agents and `reference/`; drop the extra tool grants; project rules instead of the home-folder rules; `main_stack` fallback | AC5, AC13 | general-purpose | Agents load as `tollgate:*` in `/agents` |
| 6 | Copy the `work` files; rewrite anecdotes per the rules; clean-room rewrite of `parallel-review.md` | AC5, AC13 | general-purpose | scrub passes on `skills/work`; no sentence of the old `parallel-review.md` remains |
| 7 | `routing.default.md` and the routing read in Step 4 | AC6 | general-purpose | Manual run with and without the project file names the right source |
| 8 | Ticket adapters (`github.md`, `none.md`) and Step 3 rewrite | AC7, AC8 | general-purpose | Scratch repo: labelled issue created; PR body has `Closes #N`; logged-out `gh` continues with a warning |
| 9 | Full userConfig and the run_records log | AC4 | general-purpose | `/config` shows the five keys; `runs.log` gains one line |
| 10 | `init` skill and `init.sh` | AC9, AC10 | general-purpose | Fresh project all `create`; second run all `same`; edited rule gives `differs` with a diff |
| 11 | Triage-only mode and the 32 eval cases | AC12 | general-purpose | Local `claude plugin eval` exits 0 |
| 12 | `ci.yml` (check and evals jobs) | AC1, AC2, AC12 | general-purpose | A PR shows green `check` and `evals` |
| 13 | README quickstart, tag `v0.1.0`, install from GitHub on a second machine | AC4 to AC11 | general-purpose (README), direct (tag and install check: needs the live session) | Criteria 4 to 11 pass by hand |

## Run log

- 2026-11-08: task 1 committed on `feat/core-v1`.
- 2026-11-08: at the user's request, tasks 2 to 12 were launched in parallel, each agent writing its own paths. The `work` skill's own files (tasks 6 and 7, plus the work-skill parts of 8, 9 and 11) went to one agent so that SKILL.md has one author. Tasks 8 and 9 (manifest part) share one agent. Each task is still committed on its own after its check passes.
- The live GitHub test of AC7 (create an issue and swap labels on a throwaway repo) is pending the user's approval. Auto mode blocked creating a test repo.

- 2026-11-08: all tasks 2 to 12 committed. Live smoke test passed: plugin loaded via `--plugin-dir`, `tollgate:work` fired, triage-only returned Build / Full on the rule 1 and 3 collision case (proof in `tmp/proof/`).
- 2026-11-08: code review returned 2 critical and 4 important findings. Fix round 1 of 2 running in parallel: guard bypasses, init on bash 3.2 and file modes, init copying the real routing default, proof script on bash 3.2, a `--history` scan of added lines, and moving `${...}` placeholders out of supporting files (the docs confirm substitution only happens in SKILL.md and `allowed-tools`).

- 2026-11-08: fix round 1 committed. Scoped re-review: 5 of 6 fixed, 2 guard gaps left. Fix round 2 committed: guard 68/68 on Linux and macOS bash 3.2.57. Review rounds closed at the 2-round cap.
- Known guard limits, accepted for v0.1.0 and to list in SECURITY.md: a `cd` inside a subshell is still carried forward; `cd "dir with spaces"` resolves wrongly after quote stripping, so that push is allowed; `$'...'` quoting is not decoded. The guard is a backstop, not a sandbox.
- Still unverified: paid eval run (AC12), live GitHub ticket test (AC7), marketplace install on a second machine (AC4), whether a real install fills in `${user_config.*}` (they stay literal under `--plugin-dir`).

## Coverage

Every criterion AC1 to AC13 maps to at least one task. Nothing is out of scope.

## Out of scope for phases 1 and 2

Telemetry plugin, upstream plugin (feasibility agent, Gherkin), stack packs, Jira and Linear adapters and a landing page. These are phases 5 and 6 of the doc's plan.

## Launch requirement: clean history

Early commits in the original private repository are not published, because some named private planning documents.
