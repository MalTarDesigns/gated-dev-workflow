# Full tier

For large, complex, ambiguous, or multi-system work, and genuine spec triage. Three gates after Gate 0: approve-spec, approve-plan, and a pre-commit verification gate. This is the only tier that writes a spec and a task list, and they persist after the run. The main session implements; subagents explore, design, review, and take only the tasks that are genuinely parallel and independent, per [delegation.md](delegation.md).

Set up once: choose a short kebab-case `<slug>` for the task and use `<project-root>/specs/<slug>/` as the working directory for all artifacts below, per the Artifacts section of [SKILL.md](SKILL.md) and [artifacts.md](artifacts.md). Write each artifact to its file before presenting it at a gate, present a summary and the path rather than the full document, and re-read the file in later steps instead of recalling it from context.

`design.md` is this tier's plan, so it keeps its name and carries the Status section from [artifacts.md](artifacts.md) at the top. Keep that section current as the run moves, it is what lets a fresh context pick the work up mid-flight.

## Steps

**Diagnose first, when triage set it.** If diagnose is yes, run [diagnose-step.md](diagnose-step.md) before step 1. A proven cause and its failing check feed the spec and then the design. The outcomes that end the run (not a bug, cannot reproduce) are in that file.

**Starting from a Check run.** When a Check report found work to do and proposed Full, the user confirmed the tier at that run's Plan gate, per [check-tier.md](check-tier.md). Start at step 1 with the report as input, since this tier needs a spec before its plan. When the run started from a Check of an open PR, the fix goes on that PR's head branch instead, per "A fix on an open PR" in [artifacts.md](artifacts.md).

1. **Groom (full pass).** When the request already states the goal and success criteria, at least one explicit out, the constraints and a failure mode, skip `maltar:grill`: write the grooming synthesis yourself, flag any shaky assumption in it, and go to step 2. Otherwise run the `maltar:grill` skill to interrogate the task across its murkiest dimensions until the stop condition holds: goal and success criteria concrete, scope bounded with at least one explicit out, load-bearing assumptions surfaced, constraints named, at least one failure mode considered.

2. **Write the spec.** Use the terms in the project's `GLOSSARY.md` when it has one. New or changed terms from grooming go through `maltar:domain-glossary` and are listed in the spec. Turn the grooming synthesis into `<project-root>/specs/<slug>/spec.md`: the what and why, user stories, and acceptance criteria. Open it with a short Context section, why this work exists and what prompted it, so the file stands on its own months later. Number every acceptance criterion `AC-1`, `AC-2` and so on, in the order written, and never renumber one once the spec is approved. Tasks, the review and the PR proof all cite criteria by that ID. Write each one in EARS style so it is testable and unambiguous:
   - `THE SYSTEM SHALL <behavior>` (ubiquitous)
   - `WHEN <trigger> THE SYSTEM SHALL <behavior>` (event)
   - `WHILE <state> THE SYSTEM SHALL <behavior>` (state)
   - `IF <condition> THEN THE SYSTEM SHALL <behavior>` (unwanted case)

   Keep it to the what, no implementation. Cover happy paths, edge cases, and failure modes. (If EARS feels heavier than a given task needs, Given/When/Then is an acceptable fallback. The criteria still get `AC-` IDs.) For example: `AC-3: WHEN a membership's paid-until date passes THE SYSTEM SHALL remove paid features on the next request.`

3. **Gate, approve-spec.** Summarize `spec.md` in a few lines, give its path rather than pasting it, and ask for approval with `AskUserQuestion`. This is the highest-value checkpoint: correcting direction here is far cheaper than correcting code. Wait for approval before designing.

4. **Explore.** Delegate to the `maltar:code-explorer` agent. Give it the approved spec and any known starting point. It returns a map: entry points with `file:line`, execution and data flow, existing patterns to reuse, dependencies, and a curated list of the essential files to read next. It does not design, and it never edits.

   For a large or multi-area change, run several `maltar:code-explorer` agents in parallel, one per subsystem, and merge their maps before designing.

   Skip this step only for code you already know well from earlier in this same session. The next step consumes this map and will ask for exploration rather than guess without it.

5. **Design and plan.** Delegate to the `maltar:code-architect` agent, passing the exploration map. It commits to a single approach and returns the files to create or modify, component and interface specs, data flow, a phased build sequence, and the cross-cutting considerations (error handling, tests, performance, security). Write that into `<project-root>/specs/<slug>/design.md`. Keep the design compliant with the project's security and code-quality rules (its `CLAUDE.md` and `.claude/rules/`).

   When the work has a visual surface, run the `frontend-design:frontend-design` skill, if available, and fold its output into `design.md` as a named visual direction: palette as 4 to 6 hex values, the display and body typefaces, the layout concept, and the one signature element the page will be remembered by. Without that skill, write the same direction yourself. Do this *before* the architect brief where the aesthetic drives the structure, or alongside it where it does not. The direction is part of what gets approved at the next gate, so a later change to it re-opens that gate like any other artifact edit.

6. **Gate, approve-plan.** Summarize `design.md` in a few lines, the chosen approach and the files it creates or modifies, give its path, plus the root cause and any re-tier when the diagnose step ran, and ask for approval with `AskUserQuestion`. Wait for the answer. If the answer requests changes, that is not approval: revise `design.md`, re-present it with the delta called out, and wait again. The same rule applies to `spec.md` at approve-spec, any edit to an approved artifact re-opens its gate before implementation continues.

7. **Break into tasks.** Write `<project-root>/specs/<slug>/tasks.md`: atomic, ordered, dependency-aware tasks, each independently reviewable and revertible. Follow the architect's phased build sequence as the default ordering. Mirror them into `TodoWrite`. This is a soft gate; note the ordering but do not block for approval.

   Give each task two fields:

   - **Covers**, naming the acceptance criteria from `spec.md` it satisfies, by their `AC-` IDs. A task that covers nothing is either setup work, which is fine and marked as such, or a task that drifted from the spec.
   - **Agent**: `main` by default. A task that touches different files from the others, shares no state, and does not depend on another task's output may name a specialist from the routing table, with "parallel with task N", per the parallel-task rule in [delegation.md](delegation.md).

   Then run two checks before implementing.

   **Coverage.** Every criterion in `spec.md` maps to at least one task, or is listed under a short **Out of scope** heading in `tasks.md` with the reason. A criterion with no task and no exclusion is a gap the run would otherwise discover at step 9, after the code exists. Resolve it here, where it costs a line rather than a rewrite.

   **Parallel.** Every task naming an agent really is independent of the tasks it runs alongside. If two parallel tasks touch the same file, make them `main` and sequential.

8. **Implement task by task.** Get onto a feature branch cut from a refreshed base, per "Work on a feature branch" in [SKILL.md](SKILL.md). Never implement on the base branch, `main`, `master`, or a prod branch. Implement `main` tasks in the main session, one `in_progress` at a time, in small validated increments. Launch each group of parallel tasks in a single message so they run at the same time, and follow the Agent field as recorded at step 7.

   If the user corrects the approach while you are in this step, stop and return to step 6. Update `design.md`, re-present it with the delta, and wait for a fresh answer before resuming, per the changed-plan rule in [SKILL.md](SKILL.md). A correction that arrives as ordinary conversation is still a plan change, and implementing it directly skips the gate.

   For a parallel task, quote its **Covers** criteria in the brief rather than pointing the agent at `spec.md`, and judge the return against them with the quality gate in [delegation.md](delegation.md). Hold your own work in the main session to the same gate: no placeholders, no TODOs for critical logic, no skipped tests. When a task is a bug with a reproducible failure or a feature with clear testable behavior, run it test-first via the `maltar:tdd` skill (write the failing test, then make it pass) instead of implement-then-test. When the diagnose step ran, its failing check is the first test. Test-first is the default for testable work. Skip it only when the task has no meaningful test surface (copy changes, config tweaks, pure refactors already covered by existing tests), and state that reason in the task's `TodoWrite` entry so the skip is a visible decision, not a silent omission.

9. **Verify.** Run `maltar:run-tests`, `maltar:run-lint`, and `maltar:run-build`, then the built-in `run` skill to exercise the feature against the spec's acceptance criteria, walking the `Covers` mapping so every criterion is exercised rather than only the ones with obvious tests. For a mobile app, exercise them through the device check under "Mobile apps" in [SKILL.md](SKILL.md). A criterion no check exercises is unproven, which is a different finding from failed, so say which one you have. On a failed check, return to implement, fix the cause, and re-verify. Cap at 2 retry rounds, then stop and report to the user rather than looping. Never commit on a red check.

10. **Design critique, for visual work.** Once the UI renders, run the `maltar:design-critique` skill against the real screenshots before the code review. It audits what shipped rather than what was intended, and it catches the failure the other gates structurally cannot: correct code, green tests, clean review, and a result that still looks templated. Fix what it finds one named flaw at a time rather than rebuilding, then re-verify. If the audit concludes the visual direction itself is wrong rather than its execution, that is a `design.md` change and it re-opens the approve-plan gate.

11. **Adversarial review.** Delegate to the `maltar:code-reviewer` agent with the diff and the acceptance criteria. For a large diff, a security-sensitive change, or anything touching several subsystems, read [parallel-review.md](parallel-review.md) and run that fan-out instead. Address correctness and requirement-gap findings. On such findings, return to implement, fix, and re-verify, within the same 2-round cap before stopping to report.

12. **Gate, pre-commit verify.** Confirm tests, lint, and build are green before committing. This is workflow discipline the run holds itself to, not a hook or an approval prompt. When no code changed since the last green run in step 9, that run counts. Don't run the checks again.

    Green checks are necessary and not sufficient, because the fixes from steps 10 and 11 are code the reviewer never saw. Diff what changed since the review passed:

    Run `git diff`.

    Mechanical fixes (an attribute, a class, a copy tweak, a one-line guard) are covered by the checks above. Anything that rewrote logic, redrew a component, or touched a **shared** file goes back to `maltar:code-reviewer`, scoped to the fixes alone rather than the whole branch. The earlier pass still stands for everything the fixes did not touch.

    A green build proves the fix compiles, not that it is correct or that it left every other caller intact.

13. **Commit and promote.** Hand off to `maltar:git-ship`, open a PR, and put a short spec recap, the task checklist, and the ticket adapter's `link_pr` text in the PR body.

14. **Attach PR proof, before you report the PR as done.** Run the `maltar:pr-proof` skill on every PR. On this tier the Proof section is organised by the spec's acceptance criteria: one row per criterion, by its `AC-` ID, each with its evidence, so the reviewer checks the criteria against results rather than against your description of them. Criteria visible in a UI also get the before/after screenshots and measured values from the `maltar:pr-proof` skill's `visual.md`.

    Do not report the PR as ready until the script has printed `ok    proof posted: <url>`, or `saved <path>` with its reason, and that line is in the reply. A criterion with no evidence goes under **Not verified**, by its `AC-` ID.

    **A missing local runtime does not waive the visual part.** Rendering the branch through the deployment target's own runtime, in a scratch copy that never touches the served path, is a normal way to get the screenshots.

    **A refactor proves that nothing changed.** When the request says behavior must not change, the proof follows the refactor rule in [artifacts.md](artifacts.md), not a demo of a new feature.

15. **Settle the spec.** Leave `<project-root>/specs/<slug>/` in place, it is the durable record of the work. Update `spec.md` and `tasks.md` to reflect what actually shipped, including anything descoped and why, so the files match reality rather than the original intent. If the project root is a git repo, commit `specs/` with the work, or add it to `.git/info/exclude` when the repo's owners do not want process docs in it.

## Close out

Read [close-out.md](close-out.md) and run it. It carries the approve-close gate for every tier.
