# Pre-launch review of v0.1.0

## Status

- **State:** awaiting approval of the change list as the v0.2 plan
- **Date:** 2026-11-08
- **Reviewed:** `main` at tag `v0.1.0`
- **Method:** four independent reviewers read the plugin and compared it with published guidance: Anthropic, the other coding-agent makers, experienced practitioners, and competing plugins. Each opened and quoted its sources. Their claims were then spot-checked against the docs and the repo, and the results of those checks are marked below.

## Verdict

The structure is sound and has real differentiators. Every reviewer backed the plan-to-file flow, the gates before risky actions, the tiering, the proof on the PR and the honest safety docs. Five things block a public launch, and six more decide whether it works well for a stranger's team. The common theme is too much process and text for small tasks, and rules that live only in prose.

## Must fix before going public

| # | Finding | Evidence | Change |
|---|---|---|---|
| 1 | The name clashes in the same space | npm `tollgate` is "Local proxy that intercepts Anthropic API calls, monitors token spend" (created 2026-02-18, checked with `npm view`). A GitHub repo uses it for "API gateway for AI agent payments", and OpenTollGate is a payments protocol. "Toll" reads as a paywall | Rename before launch. The name is still free to change, since nothing is public yet |
| 2 | The gates can be lost after compaction | Skills docs: after compaction Claude Code keeps "the first 5,000 tokens of each" skill. `work/SKILL.md` is 33,238 bytes, and `## Gates` starts at byte 23,408 (checked). The token count is estimated at about 4 characters per token | Cut SKILL.md to a short router, under about 4,000 tokens, with triage and gates first and details in supporting files |
| 3 | `init` can silently turn off a team's AGENTS.md | Memory docs: with "an `AGENTS.md` and a `CLAUDE.md`", Claude reads "your `CLAUDE.md` files only" (checked). `init` creates CLAUDE.md without checking for AGENTS.md | When AGENTS.md exists, write `@AGENTS.md` at the top of the new CLAUDE.md, the docs' own recommended import |
| 4 | Anthropic's plugin directory would refuse it | `claude plugin validate` reports README_TRIVIAL for the plugin folder, and `plugins/tollgate/` has no README (checked). Users install only the plugin folder | Add `plugins/tollgate/README.md` |
| 5 | Old commits are still reachable | Pull request refs keep branch commits that the history scan flags | Publish from a fresh repo with a single clean commit, as already planned |

## Should fix for v0.2: does it work well for a stranger's team

| # | Finding | Evidence | Change |
|---|---|---|---|
| 6 | The Fix tier is heavy for a typo | A typo goes through pre-edit approval, a ticket, a branch, a required reviewer subagent (`fix-tier.md:21`), PR proof and approve-close. Current Claude guidance says to check in only when readings would materially differ | Fix: edit, show the diff, ask once. Run the reviewer only when logic changes |
| 7 | Implementation is delegated by default | `routing.default.md`, `SKILL.md:150`. Anthropic: handing the same task to a subagent "doesn't make the answer any better", and multi-agent runs use about 15 times the tokens. Cognition says subagents should answer questions rather than write code | Implement in the main context on Fix and Standard. Use subagents for exploration, independent review, and genuinely parallel independent work |
| 8 | Must-hold rules are prose only | `SKILL.md:249` says no hook enforces the gates. Memory docs: "To block an action regardless of what Claude decides, use a PreToolUse hook" (checked) | Add hooks: block commits on the base branch, and an opt-in Stop hook that runs the tests |
| 9 | The reviewer hides findings | `agents/code-reviewer.md:54` reports only confidence of 80 or more (checked). This contradicts current guidance to report everything and filter later, and contradicts the plugin's own `parallel-review.md` | Report every finding with a confidence score, and let the orchestrator filter |
| 10 | The evals show consistency, not value | The evals run triage only, with `--ablation none` and no baseline without the plugin. METR 2025 found experienced developers 19% slower with AI while believing they were 20% faster | Add a no-plugin baseline, outcome cases (gates hold, routing followed) and negative trigger cases. Publish measured results only |
| 11 | Agent memory writes into the user's repo without saying so | `memory:` is set on 4 agents (checked) | Remove it, or disclose it in the README and `SECURITY.md` |

## Worth doing: portability

| # | Finding | Change |
|---|---|---|
| 12 | Team rules are Claude-only, while Codex, Cursor, Copilot, Kiro and Gemini all read AGENTS.md | Offer an AGENTS.md export of the rules |
| 13 | `full-tier.md` refers to "EARS identifiers" that nothing assigns. Spec Kit uses numbered FR/SC entries and Given/When/Then | Number the criteria (AC-1 and so on), and keep Given/When/Then as a fallback |
| 14 | `default_reviewer` is empty by default, so the requester can be the only reviewer | Warn at init, or require a value |
| 15 | The guard is a pattern hook, not a sandbox | Point users to Claude Code's sandboxing in the README and init. The setting keys are not yet checked |
| 16 | Every gate needs a person present | Say plainly that it is interactive, or add a mode where the PR is the gate |
| 17 | No docs site, demo or outcome report. The official `receipts` plugin reports outcomes | Add a demo repo, a short video, and a summary built from the run records |
| 18 | Tickets are GitHub-only. BMAD supports Jira, Linear and others | Add Jira and Linear adapters (already phase 5) |

## Keep

- The `## Proof` section on every PR. No competing plugin reviewed had an equivalent, though not every one was checked.
- The gated Ops track for live systems, and one command that picks the track.
- Plan, spec and task files with approvals, and the coverage check from tasks to criteria.
- The 2-round retry cap and the gate before irreversible actions, both in line with OpenAI's human-intervention triggers.
- Haiku for exploration, a guard that fails closed, and honest safety limits.

## Corrections to the reviewers

- "No tier calls `tdd`" is wrong: `standard-tier.md:31` and `full-tier.md:58` do.
- "Memory on five agents" is wrong: it is four. "Gives the reviewer Write and Edit" is not supported, because `code-reviewer.md:8` lists no Write or Edit. Whether `memory:` adds write access is not confirmed.

## Sources

The full reviewer reports, with quotes and URLs, are in `sources/`, except the market review, which stays private. Docs checked directly for this summary:

- https://code.claude.com/docs/en/skills.md (compaction budget)
- https://code.claude.com/docs/en/memory.md (AGENTS.md precedence, hooks for must-hold rules)
- https://code.claude.com/docs/en/plugins/manifest-reference.md (name rules, user config)
- https://code.claude.com/docs/en/plugins/components.md (what a plugin can ship)
