<!-- maltar:begin -->
## maltar

- Run `/maltar:work <task>` to triage a task and take it through the gated workflow to a reviewed PR.
- Team rules live in `.claude/rules/`: `security.md`, `testing.md`, `code-quality.md` and `git.md`, plus a file for each framework the project uses, such as `angular.md`, when there is one.
- Delegation follows `.claude/maltar/routing.md`. Edit it to route work to your own agents.
- Disposable output (screenshots, logs, build artifacts) goes in `tmp/`, which is git-ignored.

This section is managed by `/maltar:init`. Edits between the markers are shown as a diff on the next run.
<!-- maltar:end -->
