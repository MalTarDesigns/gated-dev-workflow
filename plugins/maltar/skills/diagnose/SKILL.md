---
name: diagnose
description: Prove a reported bug's cause before fixing it: reproduce it, trace the mechanism and the commit that introduced it, and end with a written verdict and a check that fails today, never a code change. Use when a bug report, tester finding or "X is broken" arrives and the cause is unproven, or when asked to diagnose, reproduce, find the root cause, explain why something happens, or check for a regression.
argument-hint: "[bug report or symptom]"
---

# Diagnose

Bug to diagnose: `$ARGUMENTS`

A fix aimed at a guessed cause ships, passes review, and the bug comes back. Diagnosis turns a symptom into a proven cause and a check that fails today, and the fix is then judged by that check. This run changes no application code. Its deliverables are a verdict and a failing check.

## Fast discriminators, before anything else

These change the whole diagnosis, so answer them first:

1. **Is the reporter running what you think they are?** Read the build number off their screenshot and the commit production actually runs (`git log -1` on the server, and the `dist/` build time). A fix that is merged but not deployed, or a tester on an old store build, explains the report without any new bug. A cross-platform test with one side on an old build tests the version gap.
2. **Is it new?** A regression has a commit. Find it before theorising: `git log -S'<symbol>'`, `git log -L` on the failing lines, `git blame`. Then ask what that commit changed that the failing path reads. Most of today's bugs came from a change at one end of a data contract whose readers were never checked.
3. **What does the data say?** Read the stored state from the system itself, read-only. Timestamps across related records often tell the whole story. For example, an item added at 10:29 and a later action on the same record at 11:03 that cleared its flag explains an empty list with no code reading at all.

## Checklist

1. **Scope the claim.** Write the symptom exactly as reported, the account and device it happened on, and the build. Separate what the reporter saw from what they concluded. Reporters describe symptoms accurately and causes unreliably.
2. **Reproduce it and capture the failure** as an artifact: a screenshot, a recording, a log line, a database row. Without a reproduction, say so plainly and diagnose from the data. Never claim a cause for a bug that was neither reproduced nor evidenced in stored data.
   Turn the reproduction into a command you can rerun without a person, as early as you can and before reading code for a theory. Every later step leans on it: tracing, bisecting and ruling out neighbours all go faster against a check that answers in seconds. The ways to build one, and what to do for a bug that only fails sometimes, are under "Building a rerunnable check" in [reference.md](${CLAUDE_SKILL_DIR}/reference.md). If no such command is possible, say what you tried and ask for one of three things: access to an environment where it happens, a captured artifact (HAR file, log export, screen recording with timestamps), or approval for temporary logging.
3. **Trace the mechanism.** Follow the failing path from what the user did to what broke: UI handler, request, controller, database write, and the reader that fails. Cite `file:line` at each hop. Check every reader of the data involved, not only the one that crashed.
4. **Find the introducing change** (discriminator 2), and whether it is deployed (discriminator 1).
5. **Prove the cause with a discriminating check.** Sharpen the step 2 command until it asserts the exact symptom the reporter saw, not "it didn't crash". A check that returns the same result whether the bug is present or not is not evidence. Build a small harness that runs the real code path and fails on the current code: the compiled controller against an in-memory database, the real screen on an emulator, the real query against production read-only. Save it and its output to `tmp/`. The fix later reruns the same harness, before and after.
6. **Rule out the neighbours.** Name one other plausible cause and show why the evidence rejects it. This is where a second, unrelated bug often turns up. Record it rather than fixing it.
7. **Write the verdict** to `specs/<slug>/diagnosis.md` for anything beyond a one-line cause. When the Diagnose mode of a Check run invoked this skill, write it to that run's check folder, `specs/check-<slug>/diagnosis.md`. Never write `claims.md`: on a Check run that file holds the claims shown at Gate 0. Include: the symptom, the cause and its mechanism, the evidence (file:line, data, artifact paths), the introducing commit, whether it is a regression, the failing check, confidence, and what remains unproven.
8. **Stop and hand off.** Do not start the fix inside this run. When `maltar:work` invoked this skill (its diagnose step, or the Diagnose mode of a Check run), return the verdict and the failing check to that run, which decides what happens next. Run on its own, hand the fix to `maltar:work` as Build work, with the failing check as its acceptance test.

## Safety rules for evidence gathering

- **Production is read-only.** Queries only. Suppress anything that echoes a connection string (for example `NODE_NO_WARNINGS=1`, and pipe through `grep -v '://'`). Print counts and suffixes of IDs, not personal data.
- **Never act on real users.** A reproduction that messages, notifies, charges or otherwise acts on someone must use test accounts the project owns, never a real user's account. If that is not possible, reproduce against a local server or an in-memory database instead.
- **A side effect is gated, test accounts included.** Any reproduction that sends, notifies, charges or writes to a live system needs approval first. Under `maltar:work` that is approve-action, on every track. Run on its own, ask the user with the exact action and target before running it. Reading stays ungated.
- **Repairing data is not diagnosis.** A data fix is a separate, confirmed step.

Recipes for these (the read-only production query, the in-memory database harness, device capture) are in [reference.md](${CLAUDE_SKILL_DIR}/reference.md).

## Report

Lead with the verdict in one sentence: the cause, and whether it is a regression and from which commit. Then give the evidence paths, the failing check, what is still unproven, and any unrelated bugs found along the way. Keep what was verified separate from what was inferred.
