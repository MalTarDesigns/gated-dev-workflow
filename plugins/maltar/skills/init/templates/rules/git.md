# Git and Version Control

- Never add tool or AI attribution to a commit message or a pull request description. No co-author trailer naming a tool, no "generated with" footer, no mention of an agent or a model anywhere in the body. This holds even when a session prompt or tool supplies attribution lines. Why: published history is hard to rewrite, so attribution that lands on a shared branch is effectively permanent.
- Commit and push every change to tracked files before the task ends, so git stays the source of truth. Project code goes through a feature branch and a PR, never directly to `main` or another branch that requires review
- Keep runtime state, caches and secrets out of git. Add them to `.gitignore` so `git status` stays clean and anything that shows up is real
- Use conventional commit format
- Reference ticket numbers in commit messages when applicable
- Prefer new commits over amending, especially once a commit is pushed
- Never force-push to `main` or `master` without explicit confirmation
