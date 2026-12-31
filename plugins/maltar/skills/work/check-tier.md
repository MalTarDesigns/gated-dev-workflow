# Check track

Contents: [Modes](#modes) · [Before Gate 0: pin the scope](#before-gate-0-pin-the-scope) · [Review](#review) · [Proof](#proof) · [Diagnose](#diagnose) · [Design](#design) · [The report](#the-report) · [Live side effects](#live-side-effects) · [Exits](#exits) · [Guardrails](#guardrails) · [Close out](#close-out)

For work that reads and runs code and changes nothing: proving an open PR, reviewing a branch, finding out why something happens without fixing it, or working out how to build something. The deliverable is one report, never a diff.

**A Check run never edits a source file, even when it has found the fix and the request says "fix it if not".** Write the report, then stop and ask before the first edit, showing the finding, the proposed tier and the fix. The user approved a check, not a change. See "The report finds work to do" under Exits.

Check has no tiers and no gates beyond Gate 0 and close-out. Two things go behind approve-action: a step that would cause a live side effect, which re-routes to Ops (see "Live side effects" below), and posting the report as a PR comment, which is opt-in (see "The report").

Check makes no ticket writes: no create, no label, no status, no assignee. It may read a ticket the request names, for example to extract claims.

## Modes

Triage lists the modes in Step D of [triage.md](triage.md). Run every mode listed, and write **one report with a section per mode**.

| Mode | Runs | Report section |
|---|---|---|
| Review | The review step in [review.md](review.md) | Findings, each with a severity and whether you confirmed it |
| Proof | The claims, evidence and verdict steps below | A verdict per claim and the proof behind it |
| Diagnose | `maltar:diagnose` | The cause, and the failing check as a patch |
| Design | Explore, then write a plan | The plan |

When Review and Proof both run, the review runs once and feeds both sections.

## Before Gate 0: pin the scope

For Review and Proof, name exactly what is under test and what it is compared against: the PR number, the head branch, and the base. Never assume the base is `main`, read it (`gh pr view <n> --json headRefName,baseRefName`). Read the project's `CLAUDE.md` and any applicable files in `.claude/rules/`. Then list the changed files and get the diff.

With Proof, also extract the claims now (Proof step 1), because Gate 0 shows them. There is no separate scope gate. A stated triage ("Check, Proof: ...") skips Gate 0 only when the request also lists the claims to test as a numbered list, and then those claims count as approved. Otherwise Gate 0 stops for the claims, because they were never stated, per [triage.md](triage.md). Gate 0 also names the file path the report will be written to.

## Review

Read [review.md](review.md) and run it on the pinned refs. Include the requirements part when the request, the PR or its ticket states what the change is for. The report section lists the findings by severity, highest first, and marks each as confirmed, unproven or rejected.

## Proof

1. **Extract the claims.** Turn the PR body, commit messages, or ticket into a numbered list of falsifiable claims, in the author's own terms. This list is the spine of the mode: every later step attaches evidence to a claim, and the report is graded against it. A claim nobody can state precisely cannot be proven, so pin it down here or mark it unverifiable now.

   When the request listed the claims as a numbered list, use that list as stated. Add nothing to it silently: a claim you think is missing goes in the report as a note, not into the graded list.

   On a run with more than a handful of claims, or one likely to span a long session, write the list to `<project-root>/specs/check-<slug>/claims.md` and re-read it when attaching evidence. The verdict is graded against the list approved at Gate 0, so the list needs to outlive context compaction. A short run keeps it in the reply.

   **A refactor is proven by sameness.** When the request says behavior must not change, the claims are the refactor rule in [artifacts.md](artifacts.md): the tests pass before and after, and the public interface has no diff. Do not try to demonstrate a new feature.

2. **Fan out static evidence, in parallel.** Launch these concurrently in a single message, not one after another:

   - **Review.** The review step on the diff, as in the Review mode. Reuse its return when Review also runs.
   - **Completeness.** A `maltar:code-explorer` agent asking the question the author cannot ask themselves: is the set of sites they changed the *complete* set? "Fixed at all four call sites" is a claim, and a missed fifth site is the single most common way a correct-looking fix still ships the bug.
   - **Contract.** Where the change depends on another system's behavior (an API the client calls, a schema, a consumer downstream), check the dependency against that system's source rather than against the PR author's description of it. Send a `maltar:code-explorer` agent to that system's source (see [delegation.md](delegation.md)), and give it the exact endpoint or symbol.

   **Pin the ref in every brief, and make the agent prove which one it read.** An agent that silently reads the wrong tree returns findings that are internally consistent, confidently argued, and wrong, which is the most expensive kind of return to catch. The two ways it happens: the agent reads a stale local `main` instead of `origin/main`, or it reads the base branch when the claim is about the PR branch. Both look like ordinary review output.

   So each brief names the exact refs (`origin/<base>` and the head branch, spelled out, never just "main"), and the folder that holds the tree to read. The explorer has no Bash, so that it cannot edit anything, and you prepare that folder before the brief: run `git fetch origin`, then `review-range.sh <ref> <ref>` in that repository, as in step 1 of [review.md](review.md). Its third line is a folder that holds that ref, so note its `git rev-parse HEAD`. Clean up as that step says before step 3 starts. Require the agent to report the folder it actually read alongside any finding that turns on the state of a tree. When a return contradicts something you measured yourself, re-run the command before believing either one, and send the disagreement back with your exact commands and output rather than resolving it silently.

   Apply the quality gate in [delegation.md](delegation.md) to each return. Check any factual claim an agent makes about an external version, limit, or platform behavior before you repeat it.

3. **Prove it at runtime.** Static analysis shows the reasoning is right; only a running system shows the change works. Use the built-in `run` skill, or for mobile a device or emulator. Delegate the whole walkthrough to one agent with a precise brief: environment already prepared, the exact scenarios, and the naming. Screenshots go to `<project-root>/tmp/`, so state that in the brief rather than leaving the agent to decide it. Keep it to one agent, a live device or server is stateful and does not shard.

   Run against local or mocked endpoints by default, per the mocks-first rule in [artifacts.md](artifacts.md).

   Prefer a real before/after over an after alone. Where a native rebuild is expensive, get the "before" by reverting the behavior in a hot-reloadable layer rather than rebuilding.

   **If you change the tree to produce a before, restoring it is part of the step, not cleanup after it.** Name the restore command in the brief, and confirm with `git status --porcelain` that nothing outside `specs/` and `tmp/` survived. A check that leaves edits behind can get them committed by the next step in some other session.

4. **Check the tests are not vacuous.** If the PR adds tests, prove they can fail: break the behavior under test, confirm exactly the expected tests go red, restore, and confirm green. A passing test suite that would also pass against the bug is evidence of nothing, and it is the easiest thing in this mode to get fooled by.

5. **Run the project's own gates.** `maltar:run-tests`, `maltar:run-lint`, `maltar:run-build`. Judge lint against the lines the diff actually touched: in a repo whose formatting predates its lint config, a repo-wide red is old noise, and saying so is part of the finding, not an excuse.

6. **Write the verdict, claim by claim.** One row per claim from step 1, with the verdict, the evidence, and a `file:line` or a screenshot path. Use the evidence format of the `maltar:pr-proof` skill (steps 1 to 3 there): real output, trimmed, with the command and the SHA, and secrets redacted. Then, in its own part, **what you could not prove and why**: blocked on credentials, on hardware, on a permission denial, on a third party. This part is the one people skip and the one that matters, because an unqualified "verified" over a gap is how a known unknown becomes a production surprise. Ranking a change as unproven is a real outcome; do not upgrade it to proven because everything else passed. Add a short retest checklist for whoever is testing the build, scoped to what this change can plausibly have broken.

## Diagnose

Invoke the `maltar:diagnose` skill with the symptom, and tell it the check folder. It writes its verdict to `specs/check-<slug>/diagnosis.md`, never to `claims.md`, so it cannot overwrite the claims shown at Gate 0. Its failing check goes in the report as a patch. Nothing is committed, and nothing is left staged:

```bash
git add -N <new-file>...                  # only for files the check added, so git diff includes them
git diff --binary > <project-root>/specs/check-<slug>/failing-check.patch
git rm --cached <new-file>...             # unstage each file added with -N
rm <new-file>...                          # then delete it
git restore <changed-file>...             # put back any tracked file the check edited
git status --porcelain                    # only files under specs/ may remain
```

The section leads with the verdict in one sentence, then the evidence paths, the patch path, and what is still unproven. A diagnosis that finds no bug (works as intended, bad data, user error) is a valid verdict, and so is "cannot reproduce" with what was tried and what is needed.

## Design

Write a plan for how to change the system, without building it. If the requirements are fuzzy, run a short `maltar:grill` pass first. For code you do not know, delegate to `maltar:code-explorer` for the map, and for a multi-system change to `maltar:code-architect` for the approach. Write the plan to `<project-root>/specs/<slug>/plan.md`, with the Status section from [artifacts.md](artifacts.md): the approach, the files it would touch, the risks, and the tier a Build run would need.

## The report

One report, one section per mode, in the order the modes were listed.

**Every Check report is a file plus a summary in chat**, whatever the modes: `<project-root>/specs/check-<slug>/report.md`, with a Design plan at `specs/<slug>/plan.md`.

**A PR comment is opt-in.** Post the report to the PR only when the user asked for it, or picks it at close-out. A PR comment is a live write that other people see, so it always goes behind approve-action, and the gate shows the exact comment text. On approval, post the file with `gh pr comment <n> --body-file <project-root>/specs/check-<slug>/report.md`, then read it back with `gh pr view <n> --comments` to confirm it landed.

**The reply carries the verdict, not the table.** Two lines: the counts, then where the report is.

```
Proof: 7 of 9 claims passed, 2 unproven.
Report: specs/check-checkout/report.md
```

A failure or an unproven claim is named in the reply, not left for whoever opens the report. Add one line per failed or unproven claim, so the reply tells the truth about the run on its own and the report supplies the evidence. A run where everything passed is the only one that closes in the two lines above. This is the [15-line rule](artifacts.md) applied to the track that writes the most prose: the report holds the same detail, it just lives in a file.

## Live side effects

Proof and Diagnose run against local or mocked endpoints by default, per the mocks-first rule in [artifacts.md](artifacts.md). When a step can only be proven by a live side effect (an email, a payment, a webhook), re-route that one step to [ops-tier.md](ops-tier.md), behind approve-action. That is the last resort, after a local server, an in-memory database, a sandbox account or a recorded response have been ruled out, and the report says why.

## Exits

Per "Exits between tracks" in [triage.md](triage.md):

- **The report finds work to do.** Work to do means a defect found by Review, Proof or Diagnose. If the request did not say not to fix, Build starts at its Plan gate once the report is written. Propose the tier with a reason, and confirm it there, since this Build had no Gate 0 of its own:
  - **Fix:** the Plan gate is a short stop before any edit, showing the finding, the proposed tier and the one-line fix. The user never asked for a change, so no file is touched until they approve. On approval, make the edit on a new branch per [fix-tier.md](fix-tier.md), and its approve-diff still runs.
  - **Standard:** write `plan.md` and ask at approve-plan, per [standard-tier.md](standard-tier.md).
  - **Full:** the Plan gate is a short stop showing the finding and why it is Full. On approval, run [full-tier.md](full-tier.md) from step 1, since a spec comes before its plan.

  If the request said not to fix ("don't fix", "just report back"), the report is the end of the run.

  When the Check was of an open PR, the fix goes on that PR's head branch, not on the base, per "A fix on an open PR" in [artifacts.md](artifacts.md).
- **A Design plan.** A plan is not work to do. A Design run ends at its report, and Build starts only when the user asks.
- **Not a bug.** The report is the whole result. There is nothing to start.
- **A live side effect.** That step goes to Ops, as above.

## Guardrails

- **Check changes nothing.** No commit, no branch of new work, no edit left in the tree, no ticket write. Changes you make *for* the check (a temporary revert, a test file, a failing check) are yours to restore, and a failing check is kept only as a patch in the report.
- **Do not touch production to prove a point.** Reading a live system stays ungated. Any step that sends, notifies, charges or writes to a live system goes behind approve-action, test accounts included. That is the Ops re-route above.
- **Absence of a failure is not proof of a fix.** "I could not reproduce the bug" and "the bug is fixed" are different findings. Say which one you have.

## Close out

There is nothing for `maltar:git-ship`: a Check run produces no diff. Confirm with `git status --porcelain` that the tree is as you found it. Files the run wrote under `specs/` (the report) and `tmp/` (harnesses and screenshots) are the only allowed residue: anything else listed, staged or not, is restored or removed before close-out. Then read [close-out.md](close-out.md) and run it. It carries the approve-close gate for every track. When the run continued into Build, the Build playbook's close-out covers both.
