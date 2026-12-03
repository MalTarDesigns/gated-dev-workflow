<!-- maltar:begin -->
## maltar

- Run `/maltar:work <task>` to triage a task and take it through the gated workflow to a reviewed PR.
- Team rules live in `.claude/rules/maltar-security.md`, `maltar-testing.md`, `maltar-code-quality.md` and `maltar-git.md`.
- Delegation follows `.claude/maltar/routing.md`. Edit it to route work to your own agents.
- Disposable output (screenshots, logs, build artifacts) goes in `tmp/`, which is git-ignored.

This section is managed by `/maltar:init`. Edits between the markers are shown as a diff on the next run.
<!-- maltar:end -->
