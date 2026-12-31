# Artifacts convention

Contents: [Status: where the run is right now](#status-where-the-run-is-right-now) · [Branches](#branches) · [Proof fallbacks](#proof-fallbacks) · [Proof rules](#proof-rules)

Where spec and plan files live and how they survive the run, plus the branch rules, proof fallbacks and proof rules that SKILL.md summarizes. Standard and Full write a plan; Full also writes a spec and a task list; Fix usually writes nothing.

Specs and plans are durable. They live on disk in the project so a later session, a different machine, or a fresh context can pick the work up without re-deriving anything.

**Write them in plain English.** Every artifact this workflow produces, specs, plans, task lists, check reports, review findings, is read later by someone with less context than the person who ordered the work, and often by someone who is not a developer. Short sentences and everyday words, with every fact, name, number, and file path kept, and code, commands, and identifiers reproduced exactly. Plain wording is not less content: these files stay complete and spell their cases out, they just say it in words nobody has to decode. An artifact that got shorter when it was simplified lost something it needed.

**Where.** `<project-root>/specs/<slug>/`, where `<slug>` is a short kebab-case name for the task.

The project root is the folder that holds the whole project, not the sub-repo inside it. Where a project groups several repos under one parent, a task spanning two of them writes one spec at the parent, not one per repo. Resolve it in this order: the parent project folder if the repos are grouped that way, otherwise the git repo root, otherwise the working directory.

For example, when the repos `web` and `api` sit side by side under a parent folder `shop/`, work in `shop/web` writes its spec to `shop/specs/<slug>/`.

**Which tiers write what.** Standard and Full write their plan to disk. The Full tier also writes the spec and the task list. Fix has no plan gate: its diff is what the user approves.

| Tier | Plan artifact | Also writes |
|------|---------------|-------------|
| **Fix** | nothing, unless the user asks for a `plan.md` | nothing |
| **Standard** | `specs/<slug>/plan.md` | nothing, the task list stays in `TodoWrite` |
| **Full** | `specs/<slug>/design.md`, which is this tier's plan under its existing name | `spec.md`, `tasks.md` |
| **Check** | `specs/check-<slug>/claims.md` on a long Proof run, which Gate 0 shows; a Design plan at `specs/<slug>/plan.md` | `specs/check-<slug>/report.md` on every Check run, per [check-tier.md](check-tier.md); `diagnosis.md` and `failing-check.patch` in the same folder when Diagnose runs |

**The small-plan bar.** A plan that fits comfortably in the reply and would lose nothing by living there stays inline, and no file is written. That means roughly five lines or fewer covering a single file, with no alternatives weighed and nothing a later session would need to re-read. A one-line copy edit is the clear case. Anything longer, anything touching more than one file, and anything a reader would want to scroll gets a file.

When it is genuinely borderline, write the file: a small file costs a few seconds, and a plan that only ever lived in the conversation is gone after a compaction.

The bar is a default, and the user overrides it in either direction. If they ask for the plan in a file, write one whatever its size. If they say to keep it in the reply, keep it there. A direct instruction wins over the heuristic, and there is no need to ask which one applies when they have already said.

**A named destination is the destination.** When the request says where the work goes, a folder, a repo, or a file, it lands exactly there, and the reply states the absolute path. This holds for every artifact the run produces, not just plans: a gap list, a research note, a spec, a report. Deliver it to the named place first, then decide separately whether a PR, a branch, or a commit is also wanted. A deliverable that went somewhere the request did not name has not been delivered, and the usual symptom is the user asking where it is.

The reason this one slips is that the run's own habits are strong. Opening a PR is how code ships, so a document written mid-run gets carried along with the diff, which puts it somewhere the user has to go looking. When they name a folder they are saying they want to open the file, not review a change.

**Keep it on disk, not in context.** Write each artifact to its file *before* presenting it at a gate, and present a short summary plus the path rather than pasting the whole document. When a later step needs the spec or the plan, re-read the file instead of recalling it. The point is that the artifact survives context compaction and session loss, so never treat the copy in the conversation as the source of truth.

**The 15-line rule.** This applies to every terminal output the run produces, not only to plans. Any block of prose heading past roughly **15 lines** gets written to a file under `specs/<slug>/` and replaced in the reply by a one-line verdict plus the path. Reports, review findings, evidence tables, and long agent returns all fall under it. Tables and code blocks are not counted, they are scanned rather than read, but a table of more than about a dozen rows is a file too.

The point is not that the detail is unwanted. It is that a terminal is where you notice things and a file is where you study them, and prose that scrolls past unread has been written for nobody. Nothing is dropped to satisfy this rule, it only moves.

**Link the plan at its gate.** Every approve-plan gate names the file path it is asking about, so what the user approves is a document they can open, not a wall of text scrolling past in a reply. The inline small plans above are the one exception: there is no file, so the reply itself is the artifact.

The presentation follows "How a gate looks" in [SKILL.md](SKILL.md): a title, one fact per line, then the question, in the box or the reply by length. What is being approved is the file, so the gate's job is to say what it decided and where to read it, not to reproduce it. A re-presented plan after a correction still leads with the delta, per [SKILL.md](SKILL.md), and the delta is what earns any extra lines.

An artifact edited after its gate passed re-opens that gate, per the rule in [SKILL.md](SKILL.md). That applies to `plan.md` exactly as it does to `spec.md` and `design.md`. Re-write the file, re-present it with the delta called out, and wait for fresh approval.

## Status: where the run is right now

Every plan file carries a **Status** section at the top, above the plan itself, and the run keeps it current. It exists so the work can survive a context switch: a compaction, a new session, a different machine, or the user picking this back up tomorrow. Someone who reads only this section should know what is done, what is in flight, and what the next action is, without reconstructing any of it from the conversation.

Put it at the top, not the bottom. It is the part most likely to be read and the part most likely to be read in a hurry.

```markdown
## Status

**State:** in progress
**Updated:** 2026-01-15
**Now:** Implementing task 3 of 5, the retry wrapper in `src/api/client.ts`.
**Done:** Tasks 1 and 2, the config schema and its tests. Both green.
**Next:** Task 4, wire the wrapper into the two existing call sites.
**Blockers:** None.
**Notes:** Chose exponential backoff over a fixed delay, the upstream rate limit resets on a sliding window.
```

**State** is one of `planning`, `awaiting approval`, `in progress`, `blocked`, `verifying`, or `done`. **Updated** is the current date, which you take from the environment rather than guessing. **Blockers** says `None` when there are none, because an empty field reads as an oversight rather than an answer.

**When to update it.** Rewrite the Status section at each point where an interruption would otherwise lose something:

- When the gate passes and implementation starts, `awaiting approval` becomes `in progress`.
- As each task finishes, move it from **Next** to **Done**.
- When something blocks, before reporting it, so the blocker is on disk and not only in a reply.
- When verification runs and when it comes back, green or red.
- At close-out, set `done`.

Update the file first, then say it in the reply. A status that only ever appeared in conversation is exactly the thing a compaction takes.

**Notes** is for decisions that would otherwise have to be re-derived: an approach considered and rejected, a constraint discovered mid-run, a surprise in the code. Keep it to the load-bearing ones. This is the field that saves the most time on a resumed run, and the one most often left empty.

**On resuming.** When picking up a task that already has a plan file, read it before anything else, and trust the file over any recollection. Then confirm the state is real rather than assuming it: the plan says the tests were green, so run them; it says a branch exists, so check. A status section records what was true when it was written, and a run can be interrupted between an action and the update that describes it. Reconcile any drift into the file, then continue.

**Do not delete.** The specs directory persists after the run, on every tier. At the end of a Full run, also promote a short spec recap plus the task checklist into the PR description via `maltar:git-ship`, but leave the files in place. On Fix and Standard, `plan.md` stays too: it is the record of what was approved, and it is what a later session reads to find out why the change looks the way it does.

**Version control.** If the project root is a git repo, commit `specs/` along with the work, so it survives a fresh clone and a teammate can pick it up. When the repo's `.gitignore` lists `specs/`, the team has chosen to keep them local (set by `/maltar:init`): never force-add them. One person who wants them local in a repo that commits them can add `specs/` to `.git/info/exclude`, which leaves the shared `.gitignore` alone.

**Specs hold the work, not the deal.** Write the what and the why: goals, acceptance criteria, design, tasks, findings. Never write prices, quotes, estimates for billing, who pays, or notes about a client or a colleague. Those go in the ticket. A spec in a client's repo is read by the client, and by whoever works on it next. Write paths relative to the repo root, never absolute: an absolute path names your machine and your user account.

## Branches

The short rule is in SKILL.md: no code is written on a protected branch. The details:

- **Pick the base.** The configured base branch is under Resolved settings in SKILL.md. When the repo has an integration branch the work merges back into (`staging`, `develop`, `dev`), that is the base instead, and it is protected too. Read the repo rather than assuming: `git branch -a` shows what exists, and the base a recent PR targeted is better evidence than a naming convention.
- **Refresh before branching.** Fetch and fast-forward the base, then cut from it, so the diff shows the task and not drift:

  ```bash
  git fetch origin
  git switch <base> && git pull --ff-only
  git switch -c <type>/<short-slug>
  ```

- **A diverged base.** If `--ff-only` refuses, the local base has commits the remote does not. Stop and say so rather than merging or resetting past them.
- **Starting on a protected branch.** Triage reads the current branch, so this is known before any edit. Cut the feature branch as the first step and say so. Carry any uncommitted changes across with `git switch -c`, which keeps the working tree, and mention that they came along.
- **Already on a feature branch.** Stay on it when it belongs to this work, and bring its base up to date first. Start a new branch when it belongs to unrelated work.
- **Worktrees.** When work needs its own checkout, use Claude Code's built-in worktrees, `claude --worktree` for a session and `isolation: "worktree"` for a subagent, never a hand-made `git worktree add` folder. A `.worktreeinclude` file at the project root, in `.gitignore` syntax, lists ignored files such as `.env` to copy into each new worktree. When a session worktree's branch becomes the PR, `maltar:cleanup` removes the worktree and its branch after the PR merges.
- **Read-only runs.** A Check run inspects whatever branch it is pointed at. When it finds work to do and Build starts, that Build cuts its own branch from the base, as above.
- **A fix on an open PR.** When Build starts from a Check of an open PR, the fix belongs to that PR, not to the base. Read the head branch (`gh pr view <n> --json headRefName,headRepositoryOwner`). When the user owns that branch, commit to it directly. Otherwise cut the fix branch from the PR's head branch (`git fetch origin <head> && git switch -c <type>/<slug> origin/<head>`), and open its PR against the head branch. Never cut it from the base, which would leave the fix without the change it fixes.

## Proof fallbacks

When the capture tool cannot write a file, try these before calling the proof blocked:

- Write to an absolute path, then `ls` it to confirm it exists.
- Measure the property instead of photographing it. For images, `naturalWidth > 0` proves the browser decoded real pixels. Save the measurement as a file.
- Render through the deployment target's own runtime in a scratch copy, per the tier notes.
- Fetch the served bytes directly and record sizes and status codes.

If none works, say plainly that no visual proof exists and why, in the same reply, before reporting the work as done.

## Proof rules

These hold wherever proof is gathered: a Build run's proof step, a Check run's Proof mode, and `maltar:pr-proof`.

- **The refactor rule.** When the request says behavior must not change, the proof is that it did not: the tests pass before and after the change (the same command, run on the base and on the branch, with both outputs), and the public interface has no diff (exported names, signatures, routes, schemas, compared between the two refs). Proof does not try to demonstrate a new feature, because there is none.
- **Mocks first.** Run proof against local or mocked endpoints by default: a local server, an in-memory database, a sandbox account, a recorded response. A step that can only be proven by a live side effect (an email, a payment, a webhook) is the last resort, and it goes through the Ops track behind approve-action, per [ops-tier.md](ops-tier.md).
