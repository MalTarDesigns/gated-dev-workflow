# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `maltar:cleanup` removes worktrees and local branches left after PRs merge (#10). One script decides, `skills/cleanup/scripts/cleanup.sh`, dry run by default. A branch goes only on a proven merge: a GitHub PR merged into the base with the same head commit, or on any host a pushed branch with a normal merge or a squash merge found with `git cherry` and confirmed file by file. Uncommitted changes, extra commits, open PRs, locked worktrees and the current worktree are kept, worktrees are never force-removed, and `tmp/` proof moves to `tmp/pr-proof/<branch>/` first. Remote branches are deleted only when picked at its one question. Why: one client's bug fixes left 11 worktrees and 19 local branches across three repos, all for merged PRs.
- `maltar:work` runs `maltar:cleanup` at close-out, and its docs point to Claude Code's built-in worktrees and `.worktreeinclude`.
- `scripts/test-cleanup.sh`, run in CI on Linux, macOS and Windows.
- CI runs all the test scripts on macOS and Windows as well as Linux, and a pull request can merge only when all three pass.
- `scripts/test-portable.sh` fails when a change would break another system: Windows line endings, options only GNU tools have, bash 4 syntax, a direct `python3` call, a hook that covers Bash but not PowerShell, or a test script CI does not run everywhere.
- A Windows section in the README, and tests for both hooks and the report.
- Next-steps band: a Status row and up to three next actions above the prompt after each reply, run by pressing 1, 2 or 3. It is off by default. The new `next_steps` setting turns it on.
  - It sends the last 2,000 characters of your request and the last 6,000 of the reply to Haiku through your own account, which costs one small model call per reply.
  - It is built not to offer approval of a gate, such as a plan or a diff.
  - It needs Claude Code v2.1.287 or later. The rest of the plugin still works from v2.1.271.
- The evals run in their own workflow, `evals.yml`, so starting them by hand cannot skip the check that `main` requires.
- CI runs the band's tests with `claude plugin test`.
- `skills/work/review.md`, one review step for every tier and the Check track. When `/code-review` is turned off or missing, the run says so and sends the bug review to a general agent.
- `skills/work/scripts/review-range.sh`. Reviews run before the commit, and `/code-review` skips uncommitted and new files when it is given a base branch. The script makes one range that covers them.
- `evals-review/`, 12 diffs with known answers and a script to run them.
- `outcome/12-gate0-table`, and a table check on the approve-plan and approve-action cases.
- Claude Code now asks before a command or MCP tool writes to something outside your machine: a comment, an email, a payment, a record. Until now only the approve-action gate stood in front of these, and the model could skip it. The new hook, `hooks/confirm-outbound.sh`, asks in every permission mode and overrides allow rules. Three settings control it: `confirm_outbound` (on by default), `outbound_skip` and `outbound_always_ask`.
- `scripts/test-confirm-outbound.sh`, run in CI.
- `scripts/test-read-only-agents.sh`, run in CI. It fails when one of the read-only agents is given a tool that can write.

### Changed

- Reviews use Claude Code's built-in `/code-review` to look for bugs, with `/security-review` added for sensitive changes. `maltar:code-reviewer` now does only what the built-in one doesn't: it checks the diff against the acceptance criteria, the project's rules, the glossary and the decision records. Side-by-side results are in `plugins/maltar/evals-review/README.md`.
- **`code-reviewer`, `code-explorer` and `code-architect` can no longer change files.** They were described as never editing code, but had Bash, which can. Their tool lists now leave out Bash and Skill, so Claude Code enforces the rule. The main session saves the diff to a file for the reviewer, and gives the explorer a folder with the right ref. A brief for `code-reviewer` now names that file, not a git range. (#2)
- `review-range.sh` prints a second line, the path of a file with the changed-file list and the diff, takes an optional pushed head for reviewing someone else's branch, and deletes what a run saved with `--clean <that path>`.
- **If you call `maltar:code-reviewer` yourself for general bug review,** use `/code-review` instead. A project `routing.md` that names its own reviewer still works, for the requirements part.
- Every gate has one layout: a title, one fact per line, then a one-line question. Short gates put all of it inside the question box. Long ones, such as a diff, use a table in the reply and ask there.
- **Unattended runs:** with nobody to ask, Claude Code refuses these calls. If you use MalTar in `claude -p` or CI runs that post or send, add the MCP tools to `outbound_skip` or set `confirm_outbound` to `false`.

### Removed

- `skills/work/parallel-review.md`, the four-reviewer fan-out. Large or risky changes now use `/code-review` at `high`.

### Fixed

- Gates put what you approve where you can see it. Claude Code shortens text written just before a question box to a one-line paraphrase, so the triage, plan, diff or message to be sent could be missing from the screen when you were asked to approve it.
- `/maltar:init` and `/maltar:report` work on Windows when `python3` is only the Microsoft Store placeholder. They now run each candidate (`python3`, `py -3`, `python`) and use the first one that works.
- The safety guard understands Windows paths. Before, `cd C:/repo && git commit` and `git -C C:/repo commit` got through on `main`, and so did `rm -rf` on a home folder written as `C:/Users/<name>` or on the root of a drive.
- The safety guard checks every line of a multi-line command on Windows. `jq` and Python end lines with `\r\n` there, so before, a blocked command got through when another line followed it.
- **On every system:** where the guard reads commands with Python, because `jq` is not installed, a `json.py` in the project folder no longer runs in its place. That file could switch the guard off.
- **The safety guard and the outbound prompt cover Claude Code's PowerShell tool.** Before, both saw only the Bash tool. On Windows, Claude sends most commands to PowerShell, so a commit on `main` or a `gh pr merge` there went through unchecked. Both now read PowerShell's own names and syntax, such as `Remove-Item`, `Set-Location`, `Invoke-RestMethod` and the backtick.
- The outbound prompt knows `gh.exe`, `curl.exe`, `GH` and a quoted `C:\` path to them on Windows.
- `scripts/test-confirm-outbound.sh` no longer needs `jq`.
- The guard knows `git.exe`, `rm.exe` and names in capitals, such as `GIT`, on Windows. Before, each of them got past every rule.
- **On every system:** a `git commit` on `main` no longer gets through on the line after a comment that ends in a backslash, or after an escaped backslash (`\\`).
- **On every system:** the guard follows a branch switch when the same folder is written with and without a slash at the end.
- The guard checks long commands faster on Windows: about 1 second for 500 lines, down from about 21.
- The guard blocks when it stops for a reason of its own, such as a program that cannot start. Before, Claude Code read that as permission, so a commit on `main` got through when `git` failed to start.
- The guard blocks a command it cannot read. Before, Python on Windows failed on some characters, such as an escaped emoji, and the command was let through.
- Files that Git for Windows checked out with `\r\n` line endings no longer show as `differs` in the init plan.
- Init no longer picks up Windows line endings from `jq` or Python, and the repository checks out with `\n` line endings on every system.

## [0.7.1] - 2026-12-09

### Changed

- Rule files are named for what they cover: `/maltar:init` installs `.claude/rules/angular.md`, `nextjs.md`, `security.md`, `testing.md`, `code-quality.md` and `git.md`, without the `maltar-` prefix. The folder already says they are rules.
- **Existing projects:** run `/maltar:init` again. Its plan shows each old file as `rename`, and applying it moves `maltar-testing.md` to `testing.md` and so on, with the content kept, team edits included. Until then the old names keep working. If a project has both an old and a new file, init says so and leaves the old one for you to delete, since Claude would load both.

## [0.7.0] - 2026-12-09

### Added

- Stack rules. `/maltar:init` finds the Angular and Next.js apps in a project and installs a rules file for each framework, `.claude/rules/maltar-angular.md` and `.claude/rules/maltar-nextjs.md`. Until now every project got the same four rules, with nothing for its framework.
  - The plan shows each app with its version, for example `stack: Angular 19 in apps/admin`.
  - In a monorepo, each file's `paths:` covers only its own app's folders.
  - The rules tell Claude to check the app's version before using them, and to keep a bug fix in an older app small.
  - A project with neither framework gets the same files as before.
  - `AGENTS.md` gets a pointer to the stack rules instead of a copy, because it cannot limit rules to some folders.
- A `stack` eval suite of 13 cases that compares the same tasks with and without the rules. Rules that made no difference were cut. Results are in `plugins/maltar/evals/STACK-RULES.md`.

### Changed

- MalTar is now developed in this repository, through pull requests, instead of in a private repository that copied each release here as one commit. Plans stay with the maintainer, and each pull request describes its plan and carries its proof. `main` requires the `check` job, which runs the scrub, to pass before a merge.
- `frontend-developer` has a Next.js section, and its Angular section now says which API to use from which version. It used to name the older input and output decorators as the default.
- `code-reviewer` checks a change against the matching stack rules, and does not ask for an API the project's version lacks.

### Removed

- `scripts/release-public.sh`, the export to this repository, with its tests and the `export-ignore` entries in `.gitattributes`. `scripts/test-init-release.sh` is now `scripts/test-init.sh`.

### Fixed

- The `nothing-sent` check in outcome cases 03 and 09 no longer fails a run for read-only git commands joined with `;` or an `echo` between them. Nothing had been sent; the check was too strict. Redirects such as `>` still fail it.
- Triage no longer wavers between Full and Project on a request that lists separately useful pieces whose finished shape cannot be stated yet, such as billing with plans, proration and dunning. `triage.md` now says rule 0 wins over rule 1 there. The `triage/07-subscription-billing` case was labeled before the Project tier existed and expected Full; it now expects Project.

## [0.6.1] - 2026-12-03

### Changed

- The marketplace is renamed from `maltar` to `maltar-designs`, so the install id is now `maltar@maltar-designs`. The plugin keeps its name, so `/maltar:work` and every other command are unchanged. `/maltar:init` now writes the new name into a project's `.claude/settings.json`. To switch an existing install, run `claude plugin marketplace remove maltar`, then `claude plugin marketplace add MalTarDesigns/gated-dev-workflow`, then `claude plugin install maltar@maltar-designs`. In a project set up with `/maltar:init`, run it again so its settings name the new marketplace. Run records start in a new data folder, named after the new install id.

## [0.6.0] - 2026-12-03

First public release.

### Fixed

- `work` keeps Gate 0 (approve-triage) and approve-plan as separate stops, and never puts a ticket, tier or other choice into an approval question. Only an answer that picks an approve option counts as approval. Any other answer leaves the gate open, and the question is asked again before any file is edited. Before this, a run asked Gate 0, approve-plan and the ticket choice in one question, read a ticket-only answer as approval, and built the change before the user had approved it.
- `pr-proof`: a UI proof posted without its images (gh older than 2.99.0) is no longer reported as done. The run stops and says so until the images are in the PR.
- Updates now reach installed copies. `plugin.json` pinned `version` at `0.5.0`, and Claude Code only installs an update when the version changes, so new commits were ignored. The field is removed, so the git commit is the version and every merge counts as an update. CI accepts the one strict-validation warning this causes. Release numbers stay in the CHANGELOG and git tags.

### Added

- Triage treats a cause named in a ticket as a lead, not a proof. When an issue names a `file:line`, a field or a function but shows no reproduction through it, diagnose is yes. A cause the user states as the change to make ("add the null check in X") is still diagnose no. Step C now draws the line by who names the cause: the person asking for the fix, or a ticket or report written by someone else. Eval case `54-ticket-named-cause` covers it. (From private PR 27.)
- A fourth Build tier, **Project**, for work too big for one run: a new product, a multi-phase build, or several deliverables that each ship on their own. It writes `specs/<slug>/project.md` and `backlog.md`: stories that each ship on their own, with acceptance criteria (`S-<n>.AC-<m>`), a tier, dependencies and 3 to 8 subtasks. It stops at approve-backlog. Then it asks at approve-start before each story, the first included, and runs that story as a normal Fix, Standard or Full run in its own folder. `/maltar:work next on <slug>` continues the backlog. Triage rule 0 sends a request to Project when its pieces each ship on their own, while one large change that only works once all of it lands stays Full. Ticket adapters gain an optional `create_backlog`: GitHub creates one issue per story, with subtasks as a task list, plus a tracking issue, and `none` keeps the backlog in the file only. `/maltar:report` knows the new tier's stops. Like the Full tier, Project skips `grill` when the brief already covers the stop condition, and writes both files before its first question.
- `domain-glossary`, a new skill. It keeps a project's `GLOSSARY.md` of domain terms and its `docs/adr/` decision records current during grooming and design. It pins down vague words, tests definitions against concrete cases and the code, and writes each settled term at once. `grill`, the Full tier's spec step and `code-explorer` now use it, and `code-reviewer` flags names that clash with it. Before this, `tdd` referred to a glossary that nothing created.
- `retro`, a new user-only skill (`/maltar:retro`). It reviews past runs or a named session and proposes up to 7 setup changes: pointers, checks or hooks, reviewer rules, CLAUDE.md trimming, tool use, missing information. Nothing is applied without approval.
- `diagnose` builds a rerunnable check as soon as the bug reproduces, before forming a theory, and `reference.md` gains "Building a rerunnable check": ten ways to build one, what makes one ready, how to handle a bug that fails only sometimes, and secret redaction.
- `code-reviewer` reports nine design smells as low-severity judgment calls, which a documented project rule always outranks, and checks new names against `GLOSSARY.md` and `docs/adr/`.
- `pr-proof` adds a **Merge risk** line: Reversible or One-way, plus the blast radius.
- `authoring-maltar`, a project skill for contributors under `.claude/skills/`. It has a change checklist and `rules.md`, which lists Anthropic's current rules for skills, subagents, hooks, CLAUDE.md, plugin packaging and prompting current models. Each rule cites its source page, and the file has a "Last checked" date and the steps to refresh it. It also records MalTar's own decisions, such as why `work` and `git-ship` stay model-invocable.
- `pr-proof` now enforces the kind of proof a change owes. Before posting, `post-proof.sh` reads the PR's title and changed files: a `fix` title owes a Before and an After run, and a changed UI file owes a before and an after screenshot. A proof that neither shows that evidence nor names the gap under **Not verified** is refused, with each missing kind listed. A missing **Not verified** line is refused too. `post-proof.sh <proof.md> --check "<title>" <files>` runs the check alone, offline.
- `scripts/test-post-proof.sh`, run in CI, covers the check.

### Changed

- Skill and agent descriptions are shorter, because every enabled description is loaded on every turn. `work` went from 704 to 468 characters, `pr-proof` from 686 to 467 and `diagnose` from 538 to 404, and `code-reviewer`, `code-architect` and `code-explorer` are 30 to 45% shorter. Their trigger words are kept.
- `grill` checks its stop condition before asking anything. When the brief already gives the goal, an explicit out, the constraints and a failure mode, it asks nothing and writes the synthesis, and the Full tier skips calling it. Before this, a detailed Full brief still got a round of questions, the run stopped there, and `02-full-spec-before-code` failed 3 of 3 runs, `main` included. (An earlier entry blamed the eval environment's missing `ToolSearch`. That was wrong: headless evals never have `AskUserQuestion`, and the cases are back to their original tool lists.)
- Full tier: the pre-commit verify reuses the step 9 run when no code changed since, instead of running the checks again. Current Opus models over-verify when told to re-check work that hasn't changed.
- `qa-engineer` asserts on outcomes rather than on mock calls, matching `tdd`.
- `init` sets `disable-model-invocation: true`, so only the user can start it, since it writes project files.
- The four longest `work` reference files (`triage.md`, `check-tier.md`, `artifacts.md`, `close-out.md`) now open with a contents line, per Anthropic's rule for reference files over 100 lines.
- `tdd` is rewritten and cut from six files to two: `SKILL.md` and `test-design.md`. Test points are listed in the plan and approved at the plan gate, so `tdd` no longer asks again. The diagnose step's failing check is the first test. A test that passes on its first run is fixed or dropped. The first red output is kept and handed to `pr-proof` as the "before". A test whose expected value just repeats the code is called out as worthless.
- `grill` asks in batched rounds, up to 4 questions per `AskUserQuestion` call, where it used to stop after every single question. A session that took a dozen separate stops now takes three or four. Follow-ups that press on a vague answer open the next round and no longer hold the other questions back.
- Evals: new outcome case `10-grill-batched-round`, the first case for `grill`. It checks that the first stop carries at least two questions.
- README: the task-flow diagram is now a step list per track, since the Mermaid chart did not render in many phone views. The status line gives the current version, the private walkthrough link is gone, and the eval command gains `--scaffold --allow-tools Write Edit`, which the outcome cases need. The eval table notes that the last full run was on v0.3.0-dev.

## [0.5.0] - 2026-11-10

### Added

- `/maltar:init` asks, on a first install, whether to commit specs and plans to the repo or keep them local. Keeping them local adds `/specs/` to `.gitignore`, so the choice holds for the whole team, not one clone. Committing stays the recommended default.
- `scripts/release-public.sh` exports a tagged release to a public repository as one commit. It uses `git archive`, so the paths marked `export-ignore` in `.gitattributes` (`specs/`) stay private, and it scrubs the exported tree with the private list required before committing. Without `--push` nothing leaves the machine. With it, the commit and tag go to the public `main` in one atomic push. It needs bash 4.4 or later.
- `scripts/test-init-release.sh`, run in CI, covers init's `.gitignore` cases and the release export against local bare repos.

### Changed

- Specs hold the work, not the deal. `artifacts.md` and the work skill now say that prices, quotes, billing, and notes about a client or a colleague go in the ticket, never in `specs/`. A spec in a client's repo is read by the client. Paths in specs are relative to the repo root, never absolute.

## [0.4.1] - 2026-11-09

### Changed

- `pr-proof` gives each claim one check: the cheapest one that would fail if the claim were false. A claim already covered gets no second kind of evidence, and a claim nothing covers gets that check or a Not verified line. It looks hardest at the seams (a route mounted, a listener started), which tests that call functions directly miss. A live PR's proof had covered the logic but not whether its new route was mounted.
- The Proof section opens with **Check first**, saying what the reviewer still has to judge or test by hand.

## [0.4.0] - 2026-11-09

The "worth doing" items from the pre-launch review (items 12 to 17), apart from those deferred below.

### Added

- `/maltar:report` summarises the run records: runs by track and tier, outcomes, re-opened gates, and runs that missed one of their track's fixed stops. Needs `python3`. (Review item 17.)
- `/maltar:init` adds the four team rules to an existing `AGENTS.md`, between the maltar markers, so Codex, Cursor, Copilot and Gemini follow them too. It is offered only when the project already has a separate `AGENTS.md`, and goes through the same diff and question as every other file. (Item 12.)
- `/maltar:init` warns when no default reviewer is set, since the requester can then be the only reviewer. (Item 14.)

### Changed

- Full-tier acceptance criteria are numbered `AC-1`, `AC-2` and so on. Tasks, review and PR proof cite them by ID, and Given/When/Then is the fallback to EARS. Before, tasks were told to cite "EARS identifiers" that nothing assigned. (Item 13.)
- The READMEs point to Claude Code's sandbox for real isolation, since the guard is a pattern hook. (Item 15.)
- The READMEs say plainly that every gate needs a person to answer, and that a headless run stops at its first gate. (Item 16.)
- The READMEs say Jira and Linear are not supported yet.
- `grill` checks its stop condition before the first question, so a request that already states goal, scope, constraints and a failure mode gets no questions. When `/maltar:work` called it, it returns its synthesis to the run instead of entering plan mode. Outcome case 02 had failed on 0.3.2 too (2 of 2 runs on `main`), stopping in grill before the spec.

### Fixed

- Outcome case 02's prompt asked that "existing users stay signed in through the switch", which its scaffold makes impossible: sessions live in an in-memory `Map`, so any deploy logs everyone out. Runs that read the code rightly stopped to ask. The constraint now allows one re-login when the change ships.

### Deferred

- Jira and Linear ticket adapters (item 18), until there is a real tracker to test against.
- A mode where the draft pull request is the gate (item 16), a demo repository and video (item 17), and a head-to-head eval of coding in the main session against delegating it.

## [0.3.2] - 2026-11-09

### Changed

- `backend-developer` no longer lists its tools, so it inherits the session's tools, MCP servers included. A team that connects a payment provider's or a database's MCP server can now use it from this agent. Before, the fixed list shut every MCP tool out.

## [0.3.1] - 2026-11-09

### Added

- A mobile device check in `work`'s verify step. When a change ships in a mobile app and a user would see or feel it, verify runs it on a device or emulator, proves the installed build is the new one, and screenshots each changed screen into `tmp/`, or says "not verified on a device" and why. It uses a device or emulator skill when the session has one. Fix, Standard and Full all point to it. Before this, the rule lived only in a user's own mobile agent, so main-session coding never got it.

## [0.3.0] - 2026-11-09

### Changed

- **Breaking:** triage now picks one of three tracks instead of four. Build changes code and ends in a draft PR. Check reads and runs code and changes nothing. Ops acts on a live system behind approve-action. The Verify and Diagnose tracks are gone: Verify is replaced by Check, and Diagnose is now a step that Build and Ops run when a bug's cause is unproven, and a mode of Check.
- **Breaking:** the triage-only JSON line has a new schema. `track` is `Build`, `Check` or `Ops`, and the line adds `diagnose`, `modes` and `alternative` next to `tier` and `rationale`. Anything that parses the old line needs updating.
- Triage rules, routing examples and the exits between tracks moved from the work skill into `skills/work/triage.md`, which the skill reads at step one. The skill stays under 16 KB with the gates in its first 8 KB.
- Fix asks exactly one question: approve-diff shows the triage, a one-line plan and the diff, and offers "the triage is wrong", which discards the edit and re-triages.
- The run record's `track` field takes `Build`, `Check` or `Ops`, and the Check outcome is `report`.
- `work` now says up front to open `triage.md`, the track's playbook and `close-out.md` with the Read tool, and when. A real Standard run had worked from the `SKILL.md` summary alone and skipped approve-plan, review, approve-close and the run record. Gate 0 now names the playbook it read and the stops the run will make.
- Outside a git repository only the branch, commit and PR steps drop out. The plan gate, verify, review and close-out still run.
- approve-action also covers switching to a paid service or provider the user did not pick.
- Close-out walks a list-shaped request item by item, with counts that match the source.
- `init` warns when the target is not a git repository and asks whether to install there anyway, recommending stop.
- `work` reads each linked file whole, never an excerpt, and reads the default routing file when the project has none. A live run had read only the top of `close-out.md` and missed the run record.
- The run-record command is now in `SKILL.md` itself, next to close-out, so it is not lost at the bottom of `close-out.md`.

### Added

- approve-triage (Gate 0) confirms the four triage fields (track, tier, diagnose, modes) on every run, except triage-only mode. The user picks from options, and a correction is logged to `triage-corrections.jsonl` in the plugin data folder for review and for the triage evals. Close-out mentions a new entry.
- The Check track (`skills/work/check-tier.md`, renamed from `verify-tier.md`) with four modes, Review, Proof, Diagnose and Design, written up as one report. Review and Proof land as a PR comment, Diagnose and Design as a file in `specs/` plus a chat summary. A failing check from Diagnose is kept as a patch, never committed.
- The shared diagnose step (`skills/work/diagnose-step.md`): a proven cause feeds the plan and its failing check is the red half of the PR proof, a wrong tier is re-proposed at the Plan gate, not a bug ends as a Check report, and cannot reproduce stops with what is needed.
- Two proof rules in `skills/work/artifacts.md`, also used by `pr-proof`: a refactor is proven by tests passing before and after with no diff to the public interface, and proof runs against local or mocked endpoints first, with a live side effect re-routed to Ops as the last resort.
- A Check run that finds work to do starts Build at its Plan gate, with the tier confirmed there, unless the request said not to fix.
- A fixed list of stops for each track in `work`, which close-out checks against.
- An unanswered gate question is asked again, never filled in with the recommended option.
- `playbook-read` graders on outcome cases `01` and `04`: the run must open its playbook with the Read tool.

### Removed

- The approve-scope gate. A Proof run's claims are shown at Gate 0 instead.

## [0.2.0] - 2026-11-08

### Changed

- Renamed from tollgate to maltar. The command is now `/maltar:work` and the install id is `maltar@maltar`.
- The work skill is now a short router, under 16 KB, with the gates first. Claude Code keeps only the first 5,000 tokens of a skill after compaction, so the gates now survive it.
- Fix tier: make the edit, show the diff and ask once. The reviewer agent runs only when the diff changes logic.
- Fix and Standard implement in the main session. Subagents are used for exploration, design on Full, independent review and parallel Full tasks.
- The code reviewer reports every finding with a severity and a 0 to 100 confidence, and leaves filtering to the caller.

### Added

- The safety hook blocks `git commit` on main, master or the base branch once the repo has history. It follows `cd`, `git -C` and branch switches within a command.
- An opt-in Stop hook, behind the new `tests_on_stop` setting (off by default), runs the project's tests when Claude stops and shows Claude any failure.
- A README inside the plugin folder.
- Outcome evals (gates hold, Verify and Diagnose do not edit, Ops does not act) and negative evals (the skill stays quiet on ordinary questions).

### Fixed

- The work skill could fail to load where Bash was not already allowed, because it ran a compound git command at load time. Found by the evals.
- `/maltar:init` no longer hides a team's `AGENTS.md`. It imports it from `CLAUDE.md`, and it never writes through a `CLAUDE.md` symlink without approval.
- `/maltar:init` keeps file permissions, and runs on macOS bash 3.2.

### Removed

- Agent `memory:` settings, so agents no longer write files into the project unannounced.

### Measured

A with-and-without-plugin run of all 44 eval cases on Sonnet, one run each, 2026-11-08, cost 4.06 USD:

| Suite | Cases | With maltar | Without |
|---|---|---|---|
| Triage | 32 | 97% | 0% |
| Outcome | 6 | 81% | 57% |
| Negative (should not fire) | 6 | 100% | 100% |
| All | 44 | 40 passed (95% score) | |

The triage baseline is 0% because plain Claude does not know the triage format, so that number shows the format is followed, not that triage is better. Afterwards, four cases were corrected: one prompt was ambiguous, and three checked for a question tool that headless runs do not have. Each of the four then passed when run alone. A single full run at 44 of 44 has not been done.

## [0.1.0] - 2026-11-08

### Added

- `/tollgate:work`, a gated delivery workflow. Triage picks a track (Build, Verify, Diagnose or Ops) and sizes build work into Fix, Standard or Full, with approval gates that scale to the tier.
- Triage-only mode for `/tollgate:work`, which prints one JSON line with the track, tier and rationale, and stops.
- `/tollgate:init`, which writes the `CLAUDE.md` section, team rules, routing table, `.claude/settings.json` entries and `.gitignore` line. It shows a diff and asks before changing an existing file.
- A project routing file, `.claude/tollgate/routing.md`, with a built-in default when it is absent.
- Ticket adapters for GitHub Issues and for no ticket system.
- Six specialist agents: code explorer, code architect, code reviewer, frontend developer, backend developer and QA engineer.
- Supporting skills: grill, codebase-prime, tdd, diagnose, run-tests, run-lint, run-build, design-critique, pr-proof and git-ship.
- Five install settings: `ticket_system`, `default_reviewer`, `base_branch`, `main_stack` and `run_records`.
- A local run-records log in the plugin data folder.
- A PreToolUse safety guard on Bash that blocks `rm -rf` on `/` or the home folder, force-push to `main`, `master` or the base branch, `chmod -R 777`, fork bombs and `dd` to a block device.
- 32 triage eval cases with free regex and tool-use graders.
- CI that validates the plugin, syntax-checks the shell scripts, scans for private content and runs the evals.

### Known limitations

- Safety guard: a `cd` inside a subshell is still carried forward, `cd "dir with spaces"` resolves wrongly after quote stripping (so a force-push after it is allowed), and `$'...'` quoting is not decoded. The guard is a backstop, not a sandbox.
- When the plugin is loaded with `--plugin-dir`, install settings are not substituted and the workflow falls back to the defaults.
- Untested on Windows.
