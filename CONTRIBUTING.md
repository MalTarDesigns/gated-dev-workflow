# Contributing

Issues and pull requests are welcome.

- **Bugs:** open an issue with what you ran, what happened and what you expected. For a run that went wrong, include the triage line and the gate it stopped at, or failed to stop at.
- **Pull requests:** keep each one to one change and say why it is needed. Changes to triage come with an eval case under `plugins/maltar/evals/triage/`, so the next change cannot quietly undo them.
- **How changes land:** MalTar is developed here. Every change, the maintainer's included, goes through a pull request, and `main` accepts a merge only when the `check` job passes, which runs the scrub. Releases are tagged from `main`. Plans are kept out of the repository (`specs/` is ignored). Each pull request describes its plan and carries a `## Proof` section instead.

Before changing a skill, agent or hook, read [.claude/skills/authoring-maltar/rules.md](.claude/skills/authoring-maltar/rules.md): Anthropic's current rules for skills, agents and hooks, each with its source, and how MalTar applies them. Claude Code picks the checklist up automatically as the `authoring-maltar` project skill.

Run the checks before opening a pull request. A push to this repository is public at once, before CI runs, so the maintainer also scrubs with the private list before every push:

```bash
git fetch origin
bash scripts/scrub.sh --require-private --commits origin/main..HEAD --history origin/main..HEAD
```

The other checks:

```bash
claude plugin validate plugins/maltar
bash scripts/scrub.sh
bash scripts/test-portable.sh
bash scripts/test-init.sh
bash scripts/test-hooks.sh
bash scripts/test-report.sh
bash scripts/test-post-proof.sh
bash scripts/test-review-range.sh
bash scripts/test-read-only-agents.sh
bash scripts/test-cleanup.sh
bash scripts/test-confirm-outbound.sh
```

CI runs these test scripts on Linux, macOS (with its own bash 3.2) and Windows (Git Bash). `main` accepts a merge only when all three pass. `test-portable.sh` checks most of the rules below. When you change a hook or a script:

- Find a program by running it, not by looking for its name. On Windows, `python3` can be a placeholder that runs nothing.
- Remove `\r` from what `jq` and Python print. On Windows both end their lines with `\r\n`.
- Accept `C:/` and `C:\` paths wherever `/` paths are accepted.
- Give a hook on the Bash tool the matcher `Bash|PowerShell`. On Windows, Claude sends most commands to PowerShell.
- Add a new test script to both the `linux` and the `platforms` job in `ci.yml`.
- Stay within bash 3.2 and the options that BSD and GNU tools share.

By contributing you agree that your work is licensed under the Apache-2.0 license in [LICENSE](LICENSE).
