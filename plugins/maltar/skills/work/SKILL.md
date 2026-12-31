---
name: work
description: Gated delivery workflow for any development task, from a typo to a multi-phase project. Triages the task into a track (Build changes code, Check reads and runs code, Ops acts on a live system) and a size, confirms that at a gate, then runs only as much process as the task needs, ending in a reviewed draft PR with proof, a report, or a verified action. Use only when invoked as "/maltar:work", "/maltar:work <task>", or when the user asks to use maltar's work skill.
allowed-tools: Agent, Skill, TodoWrite, AskUserQuestion, Read, Write, Bash(git *), Bash(gh *), Bash(mkdir *), Bash(printf *), Bash(${CLAUDE_PLUGIN_ROOT}/skills/work/scripts/*), ExitPlanMode
---

# work

One workflow for all development, sized to the task. This page names the gates, runs triage from [triage.md](${CLAUDE_SKILL_DIR}/triage.md), and routes to a playbook file that reuses maltar's skills. Implementation runs in the main session; subagents explore, design on Full, review, and take parallel independent tasks on Full, per [delegation.md](${CLAUDE_SKILL_DIR}/delegation.md).

## Read the files, do not work from this page

This page is a summary. The steps and most gates live in the files it links, and a run that works from the summary skips them without noticing. Open each file with the `Read` tool at the point named, by its absolute path in this skill's folder (from Resolved settings):

| When | Read |
|---|---|
| Step 2, before deciding anything | `triage.md` |
| Step 4, before Gate 0 is asked | The routing file, then the track's playbook: `fix-tier.md`, `standard-tier.md`, `full-tier.md`, `check-tier.md` or `ops-tier.md` |
| Before the run's last reply | `close-out.md` |

Read each file whole, never an excerpt. A `sed -n` range, `head` or `cut` drops the steps at the bottom, which is where close-out keeps the run record.

Gate 0 names the playbook it read. If you cannot name one, you have not read it: read it before asking.

## Gates

A gate is a stop where the run asks the user and waits. No hook enforces them, with one backstop: before most outside writes, Claude Code also shows its own prompt. That prompt does not replace approve-action, because it cannot show the full content.

| Gate | Fires | Shows |
|---|---|---|
| approve-triage (Gate 0) | Every run, after triage, except triage-only mode or a triage the user stated. On Fix it merges into approve-diff. A stated Check run with Proof still stops here unless the request lists its claims. A stated triage that breaks a triage rule is asked | The four triage fields with a reason each, the routing file loaded, the playbook read, the gates this run will stop at (from Step 4), and on a Check run with Proof, the numbered claims to be tested |
| approve-diff | Fix, after the edit on a feature branch. Also carries Gate 0 | The triage fields, a one-line plan, and the diff, with one question: keep, revise, discard, or the triage is wrong |
| approve-plan | Standard and Full, before code is written | `plan.md` or `design.md`: the decision, the files, the path, plus the root cause and any re-tier when the diagnose step ran |
| approve-spec | Full, before design | `spec.md`: a summary and the path |
| approve-action | Any track, before an action that leaves the repository | Exact action, target, content, and whether it can be undone, per [ops-tier.md](${CLAUDE_SKILL_DIR}/ops-tier.md) |
| approve-close | End of every run | See [close-out.md](${CLAUDE_SKILL_DIR}/close-out.md) |

Also held on every run: tests, lint and build are green before `maltar:git-ship` (pre-commit verify), and a failing verify or review gets at most 2 fix rounds before the run stops and reports.

- Write the artifact first, then show a summary and its path. Do not use `ExitPlanMode`; it only works inside plan mode. A run started in plan mode lets the harness own the first gate, then writes the `specs/` files.
- The first option is the one you recommend, marked `(Recommended)`, with one line on why. On a question of taste or money, say you have no recommendation.
- approve-action covers email, chat, ticket or record writes, payments, and DNS or hosting changes outside a deploy. It also covers switching to a paid service or provider the user did not pick, such as a fallback API when the first one runs out of credits. Reading is never gated. A stricter project rule (such as drafts-only email) wins.
- **An unanswered question is still open.** When an `AskUserQuestion` result has no answer for one of the questions asked, ask that one again before acting on it. Never fill it in with the recommended option.
- **Gate 0 and approve-plan are separate stops.** Never ask them in one question, and never put a ticket, tier or other choice into an approval question.
- **Approval is an answer that picks an approve option.** Any other answer, including free text about something else in the question, leaves the gate open: ask again before editing any file. Why: a run asked Gate 0, approve-plan and the ticket choice together, read a ticket-only answer as approval, and built the change before the user had approved it.
- **A changed plan re-opens its gate.** Approval covers the exact artifact the user saw. If a correction, even a casual one from the user, changes what gets built: stop, update the file and its Status, re-present the delta first, and ask again. A question or a wording fix that leaves the result unchanged does not re-open it.

### How a gate looks

Gates share one layout: a title, one fact per line, then a one-line question. Why: a gate written as a paragraph gets approved without being read.

**Nothing the user has to read goes in text before `AskUserQuestion`.** Claude Code shows text written just before a tool call as a one-line paraphrase, so a table or an email put there never reaches the user, and they approve something they did not see. Pick the form by length:

| What has to be read | Form |
|---|---|
| Fits in about 20 short lines | **Box.** Everything goes in the `question` of `AskUserQuestion`: the title, one `Name: value` line per fact, any content being approved, a blank line, then the one-line question. Real line breaks and no markdown: the box shows plain text. `header` names the gate in 12 characters or fewer, and each option has a one-line `description` of what happens when it is picked |
| Longer: a diff, a long message, or claims that need more room | **Reply.** Do not call the tool. End the turn with the bold title, a two-column table with one fact per row, the full content, then the one-line question and its options as a short numbered list. The last message of a turn is shown in full |

Use the reply form whenever `AskUserQuestion` is unavailable. Leave out a fact that does not apply, and add one only when the user needs it to decide.

| Gate | Title | Facts, in order |
|---|---|---|
| Gate 0 | Triage: `<task>` | Track, Tier, Diagnose, Modes, Ticket, Routing, Playbook, Stops |
| approve-diff | Diff: `<task>` | Track, Tier, Diagnose, Routing, Plan, Checks |
| approve-spec | Spec: `<task>` | Goal, Criteria (how many), Out of scope, Read it |
| approve-plan | Plan: `<task>` | Cause (when diagnosed), Approach, Touches, Risk, Read it |
| approve-action | Action: `<system>` | Action, Target, Undo |

approve-close keeps the shorter shape in close-out.md, and the two Project gates show what project-tier.md lists.

A field with a reason holds both: `Standard: 3 files, approach known`. **Read it** is the path to the file. At approve-action the exact content being sent is always shown in full, in whichever form fits it.

<example>
The `question` of a Gate 0 box:

Triage: refresh expired auth tokens

Track: Build, changes code
Tier: Standard, 3 files, auth and API
Diagnose: No, the cause is stated, an expired token
Ticket: None, create one or skip
Routing: routing.default.md
Playbook: standard-tier.md
Stops: Gate 0, approve-plan, review, approve-close

Approve this triage for the token refresh task?
</example>

## Resolved settings

Claude Code fills these values in this file only. Supporting files refer back here, so use these values wherever they say "from Resolved settings".

- Plugin folder: `${CLAUDE_PLUGIN_ROOT}`
- This skill's folder: `${CLAUDE_SKILL_DIR}`
- Data folder: `${CLAUDE_PLUGIN_DATA}`
- Project root: `${CLAUDE_PROJECT_DIR}`
- Ticket system: `${user_config.ticket_system}`
- Default reviewer: `${user_config.default_reviewer}` (empty means none)
- Base branch: `${user_config.base_branch}`
- Run records: `${user_config.run_records}`

If a setting still shows as an unfilled placeholder (it starts with a dollar sign and a brace), the user has not configured it: use the plugin default instead, which is ticket system `github`, no default reviewer, base branch `main`, and run records `true`.

## Step 1: Intake

Capture the task from `$ARGUMENTS`. If none was given, ask one framing question: what are we building or fixing?

### Triage-only mode

If the request says "triage only", run Step 2 on the task and nothing else. Skip the intake questions, the ticket step and every gate, including Gate 0. Print exactly one JSON line and stop:

```
{"track": "<Build|Check|Ops>", "tier": "<Fix|Standard|Full|Project>" or null, "diagnose": true|false or null, "modes": ["<Review|Proof|Diagnose|Design>", ...] or null, "alternative": "<Build|Check|Ops>" or null, "rationale": "<one sentence>"}
```

The rules for each field are in [triage.md](${CLAUDE_SKILL_DIR}/triage.md). Print nothing before or after the line. This mode exists so triage can be graded headlessly, where an approval question would stall the run.

## Step 2: Triage (always runs)

Triage and branch decisions read the actual working tree, not assumptions. Outside triage-only mode, run `git status --short` and `git branch --show-current` as two separate commands before deciding anything about branches.

If `git status` reports that this is not a git repository, the working directory is not a repository. Do not abort: some tasks (documentation, reviews, planning, non-code work) legitimately run outside a repo. Skip branch decisions, treat git-related steps (commit, PR) as not applicable unless a repo is initialized later, and continue triage on the remaining signals. Only the git steps drop out. The plan and its gate, verify, review and close-out still run, the plan lives at `<working-directory>/specs/<slug>/`, and review gets the list of changed files in place of a diff.

Then read [triage.md](${CLAUDE_SKILL_DIR}/triage.md) and follow it. It sets four fields, each with a reason:

| Field | Values | Set when |
|---|---|---|
| Track | Build, Check, Ops | Always |
| Tier | Fix, Standard, Full, Project | Build only |
| Diagnose | yes, no | Build and Ops |
| Modes | Review, Proof, Diagnose, Design | Check only |

Show the four fields in the Gate 0 table from "How a gate looks", with the routing file loaded (see Step 4), and confirm them at approve-triage (Gate 0). On Fix the triage is a statement, and the one question comes at approve-diff. triage.md also holds the routing examples, the edge cases, the correction log, and the exits between tracks.

## Step 3: Ticket

Read `${CLAUDE_PLUGIN_ROOT}/skills/work/tickets/${user_config.ticket_system}.md` and run its operations: `find_or_create` at intake, `set_status in_progress` when work starts, `set_status ready_for_review` at close-out, and `link_pr` when a PR opens. On the Project tier, an adapter that defines `create_backlog` can also mirror the backlog as one ticket per story. An adapter for another tracker adds the same operation to its own file. Any create or candidate choice goes in the Gate 0 question. When Gate 0 is skipped (a stated triage, or Fix), it goes in the first gate the run reaches: approve-diff, approve-plan or approve-action. If the adapter fails or its file is missing, say so in one line and continue without a ticket.

A Check run makes no ticket writes: no create, no label, no status, no assignee. It may only read a ticket the request names. If the run continues into Build, the ticket choice goes in that Build's Plan gate.

## Step 4: Route to the playbook

Read the routing table: `${CLAUDE_PROJECT_DIR}/.claude/maltar/routing.md` if it exists, otherwise `${CLAUDE_PLUGIN_ROOT}/skills/work/routing.default.md`. Checking that the project file exists is not reading it, and a missing project file means reading the default. Then read the playbook and follow it end to end:

- Fix: [fix-tier.md](${CLAUDE_SKILL_DIR}/fix-tier.md). Edit on a branch, show the triage, plan and diff, ask once. Review only when logic changes.
- Standard: [standard-tier.md](${CLAUDE_SKILL_DIR}/standard-tier.md). `plan.md`, approve-plan, implement, verify, review.
- Full: [full-tier.md](${CLAUDE_SKILL_DIR}/full-tier.md). Spec, explore, design, tasks, implement, verify, review.
- Project: [project-tier.md](${CLAUDE_SKILL_DIR}/project-tier.md). Break the project into a backlog of stories with subtasks, approve-backlog, then approve-start before each story runs as Fix, Standard or Full. A request that continues a project's backlog also goes here.
- Check: [check-tier.md](${CLAUDE_SKILL_DIR}/check-tier.md). The requested modes, one report, no diff. Even with "fix it if not", it stops and asks before the first edit.
- Ops: [ops-tier.md](${CLAUDE_SKILL_DIR}/ops-tier.md). Investigate, approve-action, act, read it back.

When diagnose is yes on Build or Ops, run [diagnose-step.md](${CLAUDE_SKILL_DIR}/diagnose-step.md) after Gate 0, before the Plan gate or the first approve-action. Work from the playbook, not this summary.

Each track has fixed stops. Gate 0 lists them, and a run that reaches close-out without one of them has skipped it, which close-out reports as a signal:

| Track | Stops, in order |
|---|---|
| Fix | approve-diff, approve-close |
| Standard | Gate 0, approve-plan, review per [review.md](${CLAUDE_SKILL_DIR}/review.md), approve-close |
| Full | Gate 0, approve-spec, approve-plan, review, approve-close |
| Project | Gate 0, approve-backlog, approve-start, then the story's own stops |
| Check | Gate 0, approve-close |
| Ops | Gate 0, approve-action, approve-close |

approve-action is added on any track before anything that leaves the repository.

## Work on a feature branch

No run writes code on `${user_config.base_branch}`, `main`, `master`, `prod`, `production`, a release branch, or the repo's integration branch, on any tier. Cut a feature branch from a freshly pulled base (`git fetch origin`, `git switch <base> && git pull --ff-only`, `git switch -c <type>/<slug>`). Details, including picking the base, are in [artifacts.md](${CLAUDE_SKILL_DIR}/artifacts.md). Read-only runs may inspect any branch.

## Proof is a file

A claim that something works ends in a file the user can open (a screenshot, runner output, a checksum, state read back from the system), or a plain sentence that none exists and why. A capture tool that cannot write to disk is a blocker. Every run that opens a PR runs `maltar:pr-proof` for its `## Proof` section. Fallbacks, the refactor rule and the mocks-first rule are in [artifacts.md](${CLAUDE_SKILL_DIR}/artifacts.md).

## Visual work, artifacts, close-out

- **Visual work.** When a run builds or restyles a page, component, layout or theme, run `frontend-design:frontend-design` (if available) before UI code and `maltar:design-critique` on real screenshots once it renders. Not for copy, config or backend work.
- **Mobile apps.** When the change ships in a mobile app (React Native, Expo, Flutter, native iOS or Android) and a user would see or feel it (a screen, navigation, a permission prompt, notifications, location), verify stops on a device or emulator, not only in tests. Use a device or emulator skill when the session lists one, otherwise the project's own run instructions. Prove the installed build is the one just built, then capture a screenshot of each changed screen into `<project-root>/tmp/`. If no device or emulator can run, say "not verified on a device" and why, and never describe what the screen should look like instead. A backend-only change in a mobile repo skips this. The screenshots feed the PR's `## Proof`.
- **Artifacts.** Plans live under `<project-root>/specs/<slug>/`, each with a Status section kept current, per [artifacts.md](${CLAUDE_SKILL_DIR}/artifacts.md). Specs hold the work, never prices, quotes, billing or notes about a client or a colleague, which go in the ticket.
- **Close-out.** Every track ends with [close-out.md](${CLAUDE_SKILL_DIR}/close-out.md) for approve-close. A run with a diff hands it to `maltar:git-ship` first, which asks how far to take the work. A run in a git repository then runs `maltar:cleanup`, which removes worktrees and branches whose PRs have merged.
- **Run record.** After approve-close, when Run records (from Resolved settings) is `true`, append one line to `runs.log` in the data folder, written as its concrete path, per Step 5 of close-out.md. A run that ends without this line has skipped a step:

  ```bash
  mkdir -p "<data-folder>" && printf '%s\n' '{"date":"<YYYY-MM-DD>","track":"<Build|Check|Ops>","tier":"<Fix|Standard|Full|Project or null>","gates_passed":["<gate>",...],"gates_reopened":<count>,"outcome":"<shipped|pr-open|report|action-done|backlog|stopped>"}' >> "<data-folder>/runs.log"
  ```
