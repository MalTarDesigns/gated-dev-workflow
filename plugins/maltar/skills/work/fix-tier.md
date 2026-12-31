# Fix tier

For a one-sentence diff: a typo, copy edit, log line, single-function bug, or config tweak. No grooming, no spec, no separate plan gate, and no diagnose step (diagnose on is at least Standard, per rule 6 in [triage.md](triage.md)). Make the edit on a branch, then ask once: approve-diff carries Gate 0 and the plan together.

At triage, state the triage in one line and do not ask. The question comes once the edit exists.

## Steps

1. **Branch.** Get onto a feature branch cut from a refreshed base, per the branch rule in [SKILL.md](SKILL.md) and the details in [artifacts.md](artifacts.md). A small change still does not go on the base branch, `main`, `master`, or a prod branch. When the run started from a Check of an open PR, the fix goes on that PR's head branch instead, per "A fix on an open PR" in [artifacts.md](artifacts.md).

2. **Make the edit in the main session.** Keep it surgical: every changed line traces to the task, with no nearby refactors. No plan file is needed. Write `<project-root>/specs/<slug>/plan.md` only if the user asks for one.

3. **Check the affected surface.** Run the narrowest check that proves the change: `maltar:run-tests` on the touched file or module, and `maltar:run-lint` when the change is more than a string. For a change visible in a UI, use the built-in `run` skill, or for a mobile app the device check under "Mobile apps" in [SKILL.md](SKILL.md). If a check fails, fix the cause and re-run, within the 2-round cap.

4. **Review only when the diff changes logic.** If the diff changes behavior (a condition, a value code depends on, a call, a guard), run the bug review from [review.md](review.md) at level `low` before asking the user. Text, copy, comments, docs, and plain config values do not need a reviewer. Fix any correctness finding and re-check.

5. **Gate, approve-diff (carries Gate 0).** This is the run's one question. Lay it out per "How a gate looks" in [SKILL.md](SKILL.md). A diff rarely fits the box, so this gate normally uses the reply form. Show:

   - the triage fields from [triage.md](triage.md) with a reason each (track Build, tier Fix, diagnose no) and the routing file loaded
   - a one-line plan: what the edit does and why
   - the diff (`git diff`) and the step 3 check result

   Then ask one question: keep it (recommended when the checks pass), revise it, discard it, or the triage is wrong. If the ticket adapter needs a choice (create an issue, or pick a candidate), include it in this same question.

   - **Discard** means reverting the edit first (`git restore` on the touched files, since nothing is committed yet), then switching back to the base and deleting the branch.
   - **Revise** means editing again and asking once more.
   - **The triage is wrong** means discarding the edit the same way, which is cheap because it is only on a branch, then logging the correction per the correction log in [triage.md](triage.md) and re-routing with the user's pick. Their pick counts as a confirmed triage, so Gate 0 does not ask again.

6. **Ship.** On keep, hand off to `maltar:git-ship`, which commits on the existing branch and asks how far to take it. If it opens a PR, put the ticket adapter's `link_pr` text in the body and run `maltar:pr-proof`. The PR still carries a short `## Proof`: the step 3 check output, as red then green for a bug fix (run on the base and on the branch), and a screenshot pair when the change is visible.

## Close out

Read [close-out.md](close-out.md) and run it. A clean Fix closes in one line.

## Re-triage when it grows

If the edit turns out to touch a shared file, need a schema change, or reveal a deeper problem, stop and tell the user it belongs in Standard or Full. A Fix writes no `spec.md` or `tasks.md`; needing one is a sign of the wrong tier.
