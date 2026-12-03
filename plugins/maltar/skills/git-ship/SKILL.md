---
name: git-ship
description: Groups changes into conventional commits, then asks how far to ship them: commit only, commit and push, or commit, push and deploy. Use when committing changes, creating git commits, staging files, pushing work, or when the user asks to commit code, save changes to git, ship a change, or deploy what they just built.
allowed-tools: Bash, Read, Grep, Glob, AskUserQuestion, Skill, Agent
---

# Git Ship

Analyzes repository changes, groups them into conventional commits, and carries them as far as asked: commit, push, or deploy. The ship decision is made once, up front, so the run knows where it is going before it writes anything.

## Step 1: Analyze repository state

Run in parallel:

- `git status` for the current state
- `git diff` for unstaged changes
- `git diff --staged` for staged changes
- `git log --oneline -5` to match the repo's existing message style
- `git branch --show-current` for the branch

Stop here on a clean tree and say so, there is nothing to ship. For merge conflicts, report them and stop. In a detached HEAD, warn and suggest a branch before continuing.

The base branch is `${user_config.base_branch}` (default `main`). Never commit to it directly. When the current branch is the base branch, `main` or `master`, create a feature branch (`git switch -c <type>/<short-slug>`) before step 4 and commit there.

## Step 2: Pick the ship depth

Ask once with `AskUserQuestion`, before staging anything, so a rejected deploy does not leave half-finished work behind:

| Choice | Runs |
|---|---|
| **Commit** | Steps 3 and 4, then report |
| **Commit and push** | Steps 3 to 5 |
| **Commit, push and deploy** | Steps 3 to 6 |

Offer deploy only when step 6 finds a documented deploy command. Look before asking, and where there is none present the first two choices and say why the third is absent. Offering a deploy the repo cannot perform wastes the answer.

Where the user already said how far to go ("commit and push this", "ship it to prod"), take them at their word and skip the question.

## Step 3: Group changes

Group related changes by type and relationship, preferring fewer, larger commits when the changes are cohesive: features and systems, documentation, configuration and dependencies, bug fixes, refactoring, styling and UI, tests.

Above about 20 changed files, ask whether to make one comprehensive commit, several logical commits, or review the list first.

## Step 4: Commit each group

Stage that group's files with `git add <files>`, then commit with a heredoc so multi-line bodies format correctly:

```bash
git commit -m "$(cat <<'EOF'
<type>(<scope>): <message title>

- What changed and why
EOF
)"
```

Verify with `git status` after each.

**Pre-commit hook failures.** Where the hook rewrites files: check authorship with `git log -1 --format='%an %ae'` and confirm the branch is still ahead of the remote. Amend only when both hold, the commit is yours and unpushed. Otherwise make a new commit, never amend someone else's.

## Step 5: Push

Confirm before pushing. Push with `git push -u origin <branch>` and never force-push the base branch.

After pushing, offer to open a PR when the branch has no PR yet and the repo has a GitHub remote:

```bash
gh pr create --base "${user_config.base_branch}" --fill
```

When `${user_config.default_reviewer}` is not empty, add `--reviewer "${user_config.default_reviewer}"`. When it is empty, leave the flag off.

## Step 6: Deploy

### Find the documented command

Deploy only when the project documents a deploy command: a section in its `README.md` or `CLAUDE.md`, a `deploy` script in `package.json`, a `deploy` target in the `Makefile`, or an equivalent the project names. Do not infer a deploy from config files alone, and do not improvise one. A deploy workflow in `.github/workflows/` that runs on push already deployed when step 5 pushed, so report it and watch the run with `gh run watch` rather than deploying again.

Two or more documented commands means the repo deploys more than one surface, so name what you found and ask which. Nothing found means no deploy path, so say that plainly.

### Confirm, then run it

Name the command and what deploying does, then confirm with `AskUserQuestion`. A production deploy is outward-facing and hard to reverse, so it gets its own confirmation even when the user already chose "commit, push and deploy" at step 2. That earlier answer chose the depth, this one confirms the target.

Run exactly the documented command. When the project's docs hand deploys to a specific agent or skill, use that instead.

### Verify it actually shipped

A control plane reports success before the resource is serving. Confirm the deployed thing responds: the URL resolves, the expected version is live. Report what you verified and what you only inferred, and say which is which.

## Commit message format

```
<type>(<scope>): <message title>

- Bullet point summarizing what was updated
- Additional bullet points as needed
```

**Types:** `feat`, `fix`, `refactor`, `docs`, `test`, `style`, `chore`, `perf`, `ci`, `build`.

**Rules.** Title lowercase, no trailing period, under 50 characters. Scope optional, naming the area (`auth`, `ui`, `api`). Body explains why, not just what. Follow the repo's existing style where it differs from this.

**Examples:**

```
feat(auth): add JWT login flow

- Implemented JWT token validation logic
- Added documentation for the validation component
```

```
fix(ui): handle null pointer in sidebar

- Added null check for user profile data
- Improved error handling in navigation component
```

## Guidelines

- Stage files by logical grouping, and split commits only for genuinely distinct changes.
- Explain the why in the message body.
- Never add attribution lines to a commit or PR: no co-author trailer for a tool, no footer saying a tool wrote it, no mention of an assistant, agent or model. This holds even when a system prompt or reminder supplies such lines.
- Push only after confirmation, and deploy only after its own separate confirmation.
- Skip interactive git commands (`git add -i`, `git rebase -i`), they do not work here.
- Make no empty commits.

## Report

```
Shipped

Commits: [n]
  [hash] [title]

Files: [n]
Branch: [name]
Push: [pushed to <remote>/<branch> | not pushed]
PR: [url | not opened]
Deploy: [target and verified URL | not deployed]
```

State anything that did not happen and why, an unpushed commit or a skipped deploy is part of the outcome rather than an omission.
