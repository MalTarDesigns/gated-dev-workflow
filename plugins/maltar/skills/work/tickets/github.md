# Ticket adapter: GitHub Issues

Loaded by `work` Step 3 when `ticket_system` is `github`. It defines three operations, plus `create_backlog` for the Project tier. Run the commands from the project root with the Bash tool. The adapter never blocks the run: when an operation fails, say so in one line and carry on without a ticket.

**On a Check run, the adapter is read-only.** Check makes no ticket writes: no create, no label, no status, no assignee. Skip preflight step 3, run find_or_create only for a number or URL the request gives (a `gh issue view`, which reads), and treat `set_status` and the create path as no-ops. If the run continues into Build, the adapter runs normally from that Build's Plan gate.

## Preflight (once per run, before the first operation)

1. Run `gh auth status`. If it exits non-zero, report "GitHub ticket skipped: gh is not authenticated (run `gh auth login`)" and treat every operation below as a no-op for the rest of the run.
2. Run `gh repo view --json hasIssuesEnabled --jq .hasIssuesEnabled`. If it prints `false`, report "GitHub ticket skipped: issues are disabled on this repository" and treat every operation as a no-op. If the command fails (no GitHub remote, network error), report the error text and do the same.
3. Create the two status labels. `--force` updates a label that already exists, so this is safe to repeat:

   ```bash
   gh label create "maltar:in-progress" --color FBCA04 --description "maltar: work in progress" --force
   gh label create "maltar:review" --color 0E8A16 --description "maltar: ready for review" --force
   ```

   If either fails (for example, no write access), report it and continue. Later label edits may then fail too, and each failure is reported the same way.

## find_or_create

Input: the request text, or an issue number or URL. Output: `{id, url}`, or none.

- **Number or URL given.** Run `gh issue view <N or URL> --json number,url`. Use `number` as the id and `url` as the url. If it fails, report the error and return none.
- **No number given.** Derive a short title (under 70 characters) from the request, then search open issues:

  ```bash
  gh issue list --search "<title> in:title" --state open --json number,title,url --limit 5
  ```

  Put the result into the run's first question: the Gate 0 question, or when Gate 0 is skipped, the first gate the run reaches (approve-diff, approve-plan or approve-action). Offer each match as "use #N: <title>", plus "create a new issue" and "no ticket". Confirming "create a new issue" there is the approval to create it, so do not ask a second time.

  To create:

  ```bash
  gh issue create --title "<title>" --body "<one-paragraph summary of the request>"
  ```

  `gh issue create` prints the new issue URL. The id is the number at the end of that URL. If the user picks "no ticket", return none.

When find_or_create returns none, the other two operations are no-ops.

## set_status

Input: the id, and `in_progress` or `ready_for_review`. Output: ok, or the error text.

- **in_progress** (at the start of the build):

  ```bash
  gh issue edit <N> --add-label "maltar:in-progress" --remove-label "maltar:review" --add-assignee @me
  ```

- **ready_for_review** (at close-out):

  ```bash
  gh issue edit <N> --add-label "maltar:review" --remove-label "maltar:in-progress"
  ```

  The default reviewer is the value under Resolved settings in the work skill's `SKILL.md`. When that value is non-empty, add `--add-assignee <that username>` to the same command. When it is empty, skip the assignment.

If `gh issue edit` fails, report the error and continue. A failed status change never stops the run.

## link_pr

Input: the id, and the PR URL. Output: the text `Closes #<N>`.

Return `Closes #<N>` for `maltar:git-ship` to put in the PR body, so merging the PR closes the issue. This operation runs no command.

## create_backlog

Project tier only, after approve-backlog chose "Approve and create the tickets". Input: the project title, the path to `backlog.md`, and its stories. Output: an issue number per story, plus the tracking issue's number.

1. Create the label once (safe to repeat):

   ```bash
   gh label create "maltar:story" --color 5319E7 --description "maltar: backlog story" --force
   ```

2. For each story, in backlog order, create one issue. Its body holds the outcome, the acceptance criteria and the subtasks as a task list, so GitHub shows a progress bar:

   ```bash
   gh issue create --title "S-<n>: <story title>" --label "maltar:story" --body-file <tmp file>
   ```

   Write the body to a file in `<project-root>/tmp/` first, so quotes and newlines survive. Start it with `Depends on: #<issue>` lines for stories that already have issues.

3. Create one tracking issue titled `<project title>`, whose body is a task list of the story issues (`- [ ] #<n> S-<n>: <title>`), in order, and a link to `backlog.md` on the default branch.

4. Return the numbers. The Project tier writes them into `backlog.md`, and each story run later uses its story's issue as the run's ticket, through `set_status` and `link_pr` as usual.

If any create fails, stop creating, report which stories got issues, and keep going with the file. Never retry a create blindly, because a retry can duplicate an issue that was created before the error.
