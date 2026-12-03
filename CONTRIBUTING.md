# Contributing

Issues and pull requests are welcome.

- **Bugs:** open an issue with what you ran, what happened and what you expected. For a run that went wrong, include the triage line and the gate it stopped at, or failed to stop at.
- **Pull requests:** keep each one to one change and say why it is needed. Changes to triage come with an eval case under `plugins/maltar/evals/triage/`, so the next change cannot quietly undo them.
- **How changes land:** MalTar is developed in a separate working repository, and this repository receives each release as one commit. An accepted pull request is applied there and ships in the next release, credited in the changelog. That is why your pull request is closed rather than merged here.

Before changing a skill, agent or hook, read [.claude/skills/authoring-maltar/rules.md](.claude/skills/authoring-maltar/rules.md): Anthropic's current rules for skills, agents and hooks, each with its source, and how MalTar applies them. Claude Code picks the checklist up automatically as the `authoring-maltar` project skill.

Run the checks before opening a pull request:

```bash
claude plugin validate plugins/maltar
bash scripts/scrub.sh
bash scripts/test-init-release.sh
```

By contributing you agree that your work is licensed under the Apache-2.0 license in [LICENSE](LICENSE).
