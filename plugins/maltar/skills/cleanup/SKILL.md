---
name: cleanup
description: Removes local branches and worktrees whose PRs have merged, on GitHub or any other git host, normal and squash merges alike, after a dry run and one question. Keeps anything with uncommitted, unpushed or unmerged work and says why. Use when the user asks to clean up merged branches or worktrees, after a batch of PRs merges, or at `maltar:work` close-out.
allowed-tools: Bash(bash "${CLAUDE_PLUGIN_ROOT}/skills/cleanup/scripts/cleanup.sh" *)
---

# maltar cleanup

AI runs leave worktrees, local branches and proof files behind after their PRs merge. The script decides what can go, and every decision is a proven merge or a keep: it never removes on a guess, and never with `--force`.

## 1. Dry run

From the repository, with the base branch when you know it (`maltar:work` passes its configured base):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/cleanup/scripts/cleanup.sh" [--base <branch>]
```

It changes nothing except refreshing remote-tracking refs with `git fetch --prune`, and prints one line per item:

| Line | Means |
|---|---|
| `would-remove <branch>  <reason>` | Merged, clean, nothing added since |
| `kept <branch>  <reason>` | Stays, with the reason |
| `remote origin/<branch>  still on the remote` | The merged branch still exists on the host, at the same commit |
| `nothing to remove` | No branch passed |

A branch goes only on a proven merge: on GitHub with `gh` signed in, a PR merged into the base whose head commit is the branch's commit, and no open PR; on any other host, a pushed branch that `git branch --merged` or a squash-merge check finds in the base. `main`, `master`, `dev`, `develop`, `staging`, `prod`, `production`, `release/*`, origin's default branch and the base are never listed.

## 2. Ask once, only when something would go

On `nothing to remove`, say so in one line and stop. No question.

Otherwise ask one `AskUserQuestion`. Put the `would-remove`, `remote` and `kept` lines inside the question, since text before the box is shortened to one line. Options:

- **Remove local (Recommended)**: worktrees and local branches only.
- **Remove local and delete these remote branches**: name each `origin/<branch>` in the option. Picking it is the approve-action for those deletes. Offer it only when there are `remote` lines.
- **Remove nothing.**

Say in the question that ignored files in a removed worktree, such as a `.env` copied by `.worktreeinclude`, go with it. `tmp/` is moved to `tmp/pr-proof/<branch>/` in the main checkout first, with slashes in the branch name turned into dashes.

## 3. Apply

Pass exactly the `would-remove` branches the user saw. The script checks each one again and touches nothing else, so a branch that merged after the dry run waits for the next one.

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/cleanup/scripts/cleanup.sh" [--base <branch>] --apply <branch>...
```

When the user picked the remote option, delete only the refs on `remote` lines that `--apply` printed, which follow branches it actually removed:

```bash
git push origin --delete <branch> [<branch>...]
```

Report the `removed` and `kept` lines as printed. A `kept` line after a dry run said `would-remove` means a step refused (for example `git worktree remove` found new changes): leave it, never force it.
