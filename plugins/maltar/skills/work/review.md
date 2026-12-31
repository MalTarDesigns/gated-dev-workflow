# Review step

Contents: [Get the range](#1-get-the-range) · [Start the reviews together](#2-start-the-reviews-together) · [Check every finding](#3-check-every-finding) · [Act and report](#4-act-and-report) · [After the fixes](#after-the-fixes) · [When a review cannot run](#when-a-review-cannot-run)

Every tier and the Check track review a diff this way. Claude Code's `/code-review` looks for bugs. `maltar:code-reviewer` checks the change against what was asked, which the built-in skill doesn't do.

A project whose routing file names its own agent for "Independent review of a diff" uses that agent for the requirements part.

## 1. Get the range

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/work/scripts/review-range.sh" origin/<base>
```

Use the plugin folder from Resolved settings in [SKILL.md](SKILL.md), and the base the work merges into. The script leaves the branch and the staging area alone, and prints two lines:

1. The range, which covers commits, uncommitted edits and new files.
2. The path of a file with the changed-file list and the full diff. `maltar:code-reviewer` has no Bash, so that it cannot edit anything, and it reads this file instead of running git.

Always pass this range. Why: reviews run before the commit. `/code-review` with a plain `<base>...HEAD` range skipped uncommitted and new files in testing, and with no target it compared against the repo's default branch, which is wrong when work merges into `staging` or `develop`.

For someone else's PR or branch that is already pushed, run `git fetch origin`, then give the script both refs: `origin/<base> origin/<head>`. The files on disk may not match that diff, so the script also makes a folder that does, and prints its path on a third line. Name that folder in the brief.

**Clean up** with the same script, `--clean` and the path from the second line of each run. Do it once every agent you gave a path to has returned and step 3 is done, and before the next test, lint or build run in the project itself. On a pushed head, open the cited code and test a finding inside that folder, because the project's own files may be another version. Why clean up: the folder is a second copy of the project that a test runner can pick up, and the diff can hold a secret from a file nobody meant to keep.

## 2. Start the reviews together

Start these in a single message, so they run at the same time:

| Review | When | How |
|---|---|---|
| Bugs | Always | The `code-review` skill, args `<level> <range>` |
| Requirements | Standard, Full, and any Check run with criteria, a spec or a ticket | The `maltar:code-reviewer` agent, briefed with the path of the diff file and the acceptance criteria, quoted rather than linked |
| Security | The diff changes auth, permissions, payments or secrets, or passes outside input to a query, a shell, a file path or HTML. Handling ordinary records doesn't count | The `security-review` skill, args `<range>` |

Pick the level by size and risk: `low` for a Fix, `medium` for a normal change, and `high` when the diff is large, spans several subsystems, changes a shared file or public interface, or needs the security review.

- Always name the level. Without one, the skill reuses the last level the user typed.
- Never pass `--fix` or `--comment`. Fixes and posting go through this workflow's own gates.
- Never pass `max` or `ultra` unless the user asked for it. `ultra` is a paid cloud review.
- On a Check run, add `--include-nits --include-pre-existing` when the user wants everything listed.
- Read the security review's notes below its threshold as well as its findings. In testing it reported "no findings" and listed two real injection flaws underneath, because nothing called the functions yet.

## 3. Check every finding

Review output is a list of claims, not facts. Merge the ones that describe the same problem, then open the cited code for each and sort it:

- **Confirmed:** you saw it hold. For anything that turns on runtime behavior, prove it with a command or a test.
- **Rejected:** the code shows it doesn't hold. Say why in one line.
- **Unproven:** you could not settle it. Say what would.

Don't drop a finding because it sounds unlikely or has a low score. The check decides.

**Go straight from the last check to the results.** A message with no tool call ends the turn, so a note such as "now I'm writing up the findings" is the last thing the user gets. In testing, 5 of 36 reviews ended that way and never gave a result. When the checks are done, the next message is the step 4 report itself, or the tool call that starts the fixes.

## 4. Act and report

Confirmed bugs, security problems, and partial or unmet criteria go back to implement, under the tier's 2-round cap. Low-severity items can be deferred, and the reply says which ones were.

The reply carries the counts and one line per high-severity finding. When there are more than about five findings, or on the Full tier, write all of them to `specs/<slug>/review.md`: confirmed first, then unproven, then rejected with the reason, so the same claim isn't raised twice.

## After the fixes

Fixes are code nobody has reviewed. When they changed logic, redrew a component or touched a shared file, review the fixes alone. Give the script the snapshot from the earlier range, which is the part after the `...` on its first line:

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/work/scripts/review-range.sh" --since <snapshot>
```

Run `/code-review` on the range it prints. Add the requirements check only when a criterion was partial or unmet. The earlier review still stands for everything the fixes didn't touch.

## When a review cannot run

Never skip a review silently. If the `code-review` skill is missing, turned off or fails, say so in one line and send the same range to a `general-purpose` agent, asking for bugs, regressions in callers, and security problems, each with `file:line` and a severity. Do the same for `security-review`. If the script fails, because this is not a git repository or there is no base, give the reviewers the list of changed files instead.
