# Standard tier

For a feature or bugfix across a few files where the approach is mostly known. One approval gate after Gate 0, at the plan. The plan is written to disk; the task list lives in `TodoWrite`. The main session implements; subagents explore and review, per [delegation.md](delegation.md).

## Steps

**Diagnose first, when triage set it.** If diagnose is yes, run [diagnose-step.md](diagnose-step.md) before step 1. A proven cause and its failing check feed the plan, and the outcomes that end the run (not a bug, cannot reproduce) are in that file.

**Starting from a Check run.** When a Check report found work to do and Build starts from it, there was no Gate 0 for the Build. Use the report as input, which usually covers steps 1 and 2, and let approve-plan propose the tier and confirm it, per "Exits between tracks" in [triage.md](triage.md). The ticket choice goes in approve-plan too, per Step 3 of [SKILL.md](SKILL.md). When the run started from a Check of an open PR, the fix goes on that PR's head branch instead, per "A fix on an open PR" in [artifacts.md](artifacts.md).

1. **Groom, only if fuzzy.** If the requirements are already clear, skip this. If they are hand-wavy or you have open questions about scope or success criteria, run the `maltar:grill` skill for a short pass to pin down goal, scope boundaries, and the one or two load-bearing assumptions. Keep it brief; this is not the Full tier.

2. **Prime context, only if unfamiliar.** When the repo is unfamiliar, orient before planning. For a broad first look at a repo you have never seen, run the `maltar:codebase-prime` skill. When the change is scoped to a known area and you need the execution path through it, delegate to the `maltar:code-explorer` agent instead: it returns entry points with `file:line`, data flow, and the essential files to read, which is a tighter handoff into the plan. Familiar repos skip this step.

3. **Write a short plan.** Write it to `<project-root>/specs/<slug>/plan.md`, where `<slug>` is a short kebab-case name for the task, resolving the project root per [artifacts.md](artifacts.md). The file opens with the Status section from that file, then the plan itself: the approach, the files you expect to touch, and the task list. Also load the task list into `TodoWrite`, which is what drives the run step by step while the file is what survives it.

   Keep the plan proportional, a paragraph and a checklist, not a document. It goes in a file so it outlives the context window, not because it needs to be long.

   When the work creates or restyles a visual surface, run the `frontend-design:frontend-design` skill, if available, first and put its direction in the plan: palette, the display and body typefaces, and the one signature element. Without that skill, write the same three choices yourself. A few lines is enough at this tier, but commit to them before writing code rather than discovering the look as you go. Restyling inside an established design system inherits that system's direction instead, so name it and move on.

4. **Gate, approve-plan.** Where a diff already exists, surface it so the plan reflects real changes:

   Run `git diff --stat`.

   Write `plan.md` before presenting it. Then give a TL;DR in the reply, the approach, the files it will touch, and the path to the file, and ask for approval with `AskUserQuestion`. When the diagnose step ran, also give the root cause in one line and any re-tier it proposes, per [diagnose-step.md](diagnose-step.md). When the run started from a Check report, also give the proposed tier, so this gate confirms it. Wait for the answer. Summarize and link rather than pasting the plan back, the file is the artifact being approved.

   If the answer asks for changes, that is a revision request and not approval: update `plan.md`, re-present it with the delta called out, and wait again.

   The same holds for a correction that arrives later, mid-implementation, in ordinary conversation. It re-opens this gate, per the changed-plan rule in [SKILL.md](SKILL.md). Come back here, do not act on it directly.

5. **Branch and implement.** On approval, get onto a feature branch cut from a refreshed base, per "Work on a feature branch" in [SKILL.md](SKILL.md). Never implement on the base branch, `main`, `master`, or a prod branch. Implement in the main session, task by task against the `TodoWrite` list, with one task `in_progress` at a time. When the task is a bug with a reproducible failure or a feature with clear testable behavior, run it test-first via the `maltar:tdd` skill (write the failing test, then make it pass) instead of implement-then-test. When the diagnose step ran, its failing check is the first test. Test-first is the default for testable work. Skip it only when the task has no meaningful test surface (copy changes, config tweaks, pure refactors already covered by existing tests), and state that reason in the task's `TodoWrite` entry so the skip is a visible decision, not a silent omission.

   If the user corrects the approach while you are in this step, stop and return to step 4. Do not implement the correction and carry on, that skips the gate they asked for.

6. **Check your own work as you go.** Hold the code to the quality gate in [delegation.md](delegation.md): no placeholders, no TODOs for critical logic, no skipped tests. Apply the same gate to the explorer's map and the reviewer's findings before acting on them.

7. **Verify.** Run `maltar:run-tests`, `maltar:run-lint`, and `maltar:run-build` as the project supports. Then use the built-in `run` skill to exercise the change end to end where it has a runnable surface. For a mobile app, that means the device check under "Mobile apps" in [SKILL.md](SKILL.md). All must pass before review. On a failed check, return to implement, fix the cause, and re-verify. Cap at 2 retry rounds, then stop and report to the user rather than looping. Never commit on a red check.

8. **Design critique, for visual work.** Once the change renders, run the `maltar:design-critique` skill on the real screenshots before the code review. Scope it to the surface you touched rather than auditing the whole app. Fix one named flaw at a time and re-verify. This is the one check that looks at the page instead of the diff, so it catches a result that is correct and still looks templated.

9. **Review.** Delegate to the `maltar:code-reviewer` agent with the diff and the plan. If the change turned out larger than Standard implies, or touches auth, payments, or user data, read [parallel-review.md](parallel-review.md) and run that fan-out instead. Address correctness and requirement-gap findings; note or defer the rest. (Same reviewer as the Full tier, kept consistent across the workflow.) On correctness or requirement-gap findings, return to implement, fix, and re-verify, within the same 2-round cap before stopping to report.

10. **Re-review what the fixes changed.** Findings from steps 8 and 9 produce new code, and that code has never been reviewed. Before committing, look at what changed since the review passed:

    Run `git diff`.

    If the fixes were mechanical (a class name, an attribute, a copy tweak, a one-line guard), re-running step 7 is enough. Say so and move on.

    If any fix rewrote logic, redrew a component, or touched a **shared** file that other callers depend on, send that diff back to `maltar:code-reviewer` scoped to the fixes alone. Do not re-review the whole branch, the earlier pass still stands for everything the fixes did not touch.

    A green build says the fix compiles, not that it is correct or that it left every other caller intact.

11. **Commit.** Call `maltar:git-ship` only after step 9 has run. Reading the diff yourself is not the review: checking that the change matches the plan is a different question from whether it is correct. A request to "ship it" points past the review, it does not waive it. If a review is genuinely not warranted, say why in the reply.

    Then hand off to `maltar:git-ship` and open a PR. Put the plan summary, the task checklist, and the ticket adapter's `link_pr` text in the PR body so the reasoning is durable without cluttering the tree.

12. **Attach PR proof, before you report the PR as done.** Run the `maltar:pr-proof` skill on every PR, whatever the change. It writes the `## Proof` section (red then green output for a bug fix, criteria with evidence for a feature, before/after screenshots and measured values for anything visible in a UI) and posts it with its script. A reviewer who cannot see evidence approves the description rather than the diff.

    Do not tell the user the PR is ready until the script has printed `ok    proof posted: <url>`, or `saved <path>` with its reason when the repo is not on GitHub. Put that line in the reply.

    **A missing local runtime does not waive the visual part.** Rendering the branch through the deployment target's own runtime, in a scratch copy, is a normal way to get the screenshots. See the `maltar:pr-proof` skill's `visual.md`.

    **A refactor proves that nothing changed.** When the request says behavior must not change, the proof follows the refactor rule in [artifacts.md](artifacts.md), not a demo of a new feature.

## Close out

Read [close-out.md](close-out.md) and run it. It carries the approve-close gate for every tier.

## Guardrail

If implementation reveals the work is genuinely larger or more ambiguous than a few known-approach files (a design decision you cannot make without interrogation, a multi-system change), stop and re-triage to Full so it gets a spec and the approve-spec gate.
