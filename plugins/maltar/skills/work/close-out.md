# Close-out

Contents: [Step 1: Track signals during the run](#step-1-track-signals-during-the-run) · [Step 2: Follow-ups](#step-2-follow-ups) · [Step 3: Gate, approve-close](#step-3-gate-approve-close) · [Step 4: Route what survived the gate](#step-4-route-what-survived-the-gate) · [Step 5: Run record](#step-5-run-record)

The last gate of every run, on every track. Two jobs: finish the follow-ups, and turn what the run learned into a change that survives it.

The failure this exists to prevent is the workflow repeating a mistake it already made. Nothing else in the pipeline looks backwards, so without this step a bad triage call or a skipped gate surfaces late, if it surfaces at all.

## Step 1: Track signals during the run

These are recorded as they happen, not reconstructed at the end. Note each one in a line as it occurs, so the gate reads back real events rather than relying on recall after a long run.

| Signal | What it means later |
|---|---|
| The user overrode the triage call | The tier table or its heuristics misread this task shape |
| The run re-triaged mid-flight | Triage read the task correctly but the signals were wrong |
| A verify or review round repeated | The implement step shipped something the gate caught twice |
| An agent return was rejected at the Quality Gate | The brief to that agent was underspecified |
| A gate re-opened after approval | The artifact changed after the user saw it, and the run stopped and re-asked, which is correct |
| A correction was implemented without re-approval | The changed-plan gate was lost. The run treated a correction as an instruction and went back to work |
| A task ran differently from its recorded Agent field | The parallel or `main` choice in `tasks.md` was changed at implementation time without saying so |
| A step was skipped | Either the step did not apply, or the playbook is wrong about where it belongs |
| A fixed stop for the track (Step 4 of [SKILL.md](SKILL.md)) never happened | The playbook was not read, or the run decided the stop did not apply without saying so |
| A question went unanswered and the run went ahead | An assumption stood in for the user's answer |
| A PR was reported ready with no `## Proof` section, or with one whose evidence was a description rather than output | The PR proof step was skipped or thinned out. See `maltar:pr-proof` |
| Work was reported verified with no artifact the user could open | A claim stood on a description of a check rather than a file. Counts whether the capture tool failed silently or the step was skipped. See the proof rule in [SKILL.md](SKILL.md) |
| An outward-facing follow-up skipped its gate | A message or record write went out as tidying rather than as an Ops run with approve-action. See Step 2 |

A clean run trips none of these. That is the common case and it is a valid result.

### The proof checks, asked rather than assumed

One question, answered explicitly on any run that opened a PR: **does the PR have a `## Proof` section with evidence in it?** Answer it from the `maltar:pr-proof` script's output line (`ok    proof posted: <url>`, or `saved <path>` with its reason), or by reading the body back with `gh pr view <n> --json body`. Do not answer it from memory of having run the skill.

On a run that touched a rendered surface, add a second question: **did `maltar:design-critique` run, and does the Proof section carry the before/after?**

These are singled out because they fail differently from the other steps. A skipped test or an unrun build announces itself. Missing proof does not, and the work still looks finished from inside the run. Both also sit at the end, where opening the PR already feels like the finish line.

If either was skipped, that is a tracked signal, not a footnote. The honest answers are that the step did not apply (no PR, no visual surface), or that it was missed. "The user noticed the layout problem before I did" is the second one.

Then the second question, which is about evidence rather than effort: **can the user open the proof?** Name the path. A run that captured screenshots into a tool's own storage, where the file never reached the filesystem, has the same result as one that captured nothing, and it reports the same way. "The tool said it saved" is not an artifact. If the honest answer is that no file exists, say that before the work is called done, not after being asked twice.

## Step 2: Follow-ups

Each follow-up is real work with its own owner and, where it leaves the repository, its own gate.

| Follow-up | Owner |
|---|---|
| Deploy, and the verification and cleanup around it | The main session, through `maltar:git-ship` and its confirmations |
| An email, chat post, or any other message to people outside the run | A new Ops run, with its approve-action gate. See [ops-tier.md](ops-tier.md) |
| DNS, CDN, certificates | The main session, gated as Ops when made outside a deploy |
| The ticket | The main session, through the ticket adapter (below). Never on a Check run, which makes no ticket writes |
| Posting a Check report as a PR comment | Opt-in only: the user asked for it, or picks it here. It goes behind approve-action showing the exact comment text, per [check-tier.md](check-tier.md) |
| Updating the plan, spec, or task files | The main session, these are the run's own record |
| Worktrees, branches and proof files left by earlier runs whose PRs merged | The main session, through `maltar:cleanup` (below) |

Approval gates are never delegated.

- If a ticket was resolved at intake and the run is not a Check run, run the adapter's `set_status ready_for_review` (Step 3 of [SKILL.md](SKILL.md)). If it reports a failure, say so in one line and continue.
- Any run that wrote a plan file: set its Status section to `done` and make sure the file reflects what actually shipped, including anything descoped and why. A plan left reading `in progress` after the work is merged misleads the next person to open it, which is the one job the file has.
- When the request was a list (a client's change list, numbered claims, a checklist), the closing reply goes through it item by item, numbered as in the source: done, changed, or not done with the reason. Any count in the reply must match the source's count.
- Full tier: leave the whole of `specs/<slug>/` in place, with `spec.md` and `tasks.md` matching reality rather than the original intent.
- In a git repository, after `maltar:git-ship` and before Step 3, run the `maltar:cleanup` skill with the run's base branch. This run's own branch has an open PR, so it is kept: what goes is left over from earlier runs. When the dry run finds nothing, that is one line and no question.

## Step 3: Gate, approve-close

Read the tracked signals back, then ask the single question: what would have made this run go better?

**Hard cap: one line per signal, three lines total**, then the question. A run that tripped more than three signals reports the three that cost the most and says how many others fired. This gate runs on every track, including a one-line Fix, so it is the most frequently paid cost in the workflow and it cannot be the longest thing in the reply.

If this run appended to the triage correction log (`triage-corrections.jsonl` in the data folder, per [triage.md](triage.md)), say so in one line, so the entry can be reviewed and added to the triage eval suite.

State plainly when nothing came up. **A clean run closes in exactly one line**, and saying so is the expected answer most of the time. Reaching for a lesson that is not there produces noise that buries the real ones.

### Durability gate

Hold every lesson to one standard, so the project's instructions do not accumulate a section per hiccup. Capture it when either holds:

- it has now happened more than once, or
- knowing it up front would have saved real time or prevented a wrong conclusion.

A signal that fired once and cost nothing is not a learning. Say so and close.

One exception: a correction implemented without re-approval always clears this gate, on the first occurrence. It is a known repeat failure, so the question is never whether it counts, only what let it through this time. Name the correction, where in the run it landed, and what made it read as an instruction rather than a plan change.

## Step 4: Route what survived the gate

Route by type. Each target is the place where that kind of lesson can actually change behavior.

| The lesson is | Goes |
|---|---|
| Triage picked the wrong track or tier | A new case in `evals/triage/` under the plugin folder (from Resolved settings in `SKILL.md`), plus the rule change in `triage.md` that makes it pass. Make both in the plugin's source repo, not the installed copy, which an update replaces |
| A playbook step is in the wrong place, missing, or misfires | The relevant tier file, in the plugin's source repo |
| Delegation, gates, or artifacts behaved wrong across tiers | `SKILL.md`, `delegation.md` or `artifacts.md`, in the plugin's source repo |
| The wrong agent got the work | The project's `.claude/maltar/routing.md` |
| Anything else: a preference, a project fact, a rule for a class of files | The project's `CLAUDE.md` or a file in `.claude/rules/` |

When the plugin's source is not at hand, write the triage or playbook lesson up as a short note for its maintainers instead, with the task text and the call that was wrong.

A triage lesson closes the loop only when the eval case comes with it. Adding a case without fixing the rule records the miss, fixing the rule without adding a case leaves nothing to catch the regression. Do both, then re-run the cases with `claude plugin eval` to confirm the fix holds and nothing else broke.

Propose the change and wait for confirmation before writing, the same standard any long-lived instruction file deserves.

## Step 5: Run record

When the run records setting (from Resolved settings in `SKILL.md`) reads `true`, append one JSON line to `runs.log` in the data folder (also from Resolved settings) with date, track, tier, gates passed, gates re-opened, outcome. When it reads anything else, skip this step.

Write the data folder's concrete path in place of `<data-folder>`. It is not an environment variable in the Bash tool, so a `$VAR` form expands to nothing.

```bash
mkdir -p "<data-folder>"
printf '%s\n' '{"date":"<YYYY-MM-DD>","track":"<Build|Check|Ops>","tier":"<Fix|Standard|Full|Project or null>","gates_passed":["<gate>",...],"gates_reopened":<count>,"outcome":"<shipped|pr-open|report|action-done|backlog|stopped>"}' >> "<data-folder>/runs.log"
```

Take the date from the conversation's current date. `tier` is `null` (unquoted) off the Build track. A Project run writes one record with tier `Project`: its outcome is `backlog` when it stopped after the backlog was approved, and the story's outcome when a story ran. Continuing a project later records the story's own tier. The file never leaves the machine. It turns "we keep making this mistake" into something greppable. `/maltar:report` summarises it.
