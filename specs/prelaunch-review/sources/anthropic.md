# Tollgate vs Anthropic's own guidance

Ranked by impact on working for a stranger's team. Repo paths are relative to `plugins/tollgate/` unless noted.

## 1. A blocker for directory submission: there is no README in the plugin folder
- **Source:** https://claude.com/docs/plugins/pre-submission-checklist: "Put a README of at least 40 words in the plugin folder... Blocks". It also says "Describe in the README everything the plugin runs, sends, or fetches."
- **Today:** the plugin folder has `agents, .claude-plugin, evals, hooks, reference, skills` and no README. The only README is at the repo root, and per the same page "People who install the plugin get only the plugin folder."
- **Also likely held for a reviewer (not blocking):** `hooks/pretool-guard.sh:16-35` sources `lib/platform.sh` and uses `$(...)` and other variables, and the checklist says those are "Held for a reviewer, Scripts the validator couldn't follow". Five agents set `memory: project`, which the subagent docs describe as "shareable via version control" and which "Read, Write, and Edit tools are automatically enabled". So agents write files into the user's repo, and `code-reviewer` ("never edits code") gets Write and Edit. The README does not mention this. `init` merges `enabledPlugins` into `.claude/settings.json`. Whether the security scan counts that as "changing Claude's permission settings" is UNCONFIRMED.
- **Change:** add `plugins/tollgate/README.md` with a disclosure section (memory files, settings merge, run records, `gh` writes). Drop `memory` from code-reviewer, or disclose it. Inline `platform.sh` into the guard script.

## 2. The gates get dropped after compaction
- **Source:** https://code.claude.com/docs/en/skills: "re-attaches the most recent invocation of each skill after the summary, keeping the first 5,000 tokens of each."
- **Today:** `skills/work/SKILL.md` is 33,238 bytes. `## Never work on a protected branch` starts at byte 20,964 and `## Gates` at byte 23,408 (line 247). At roughly 4 characters per token (an estimate, UNCONFIRMED), both fall past 5,000 tokens. So on long Full runs, which compact most, the product's namesake is what gets cut.
- **Change:** put a 15-line gate summary right after the frontmatter. Move Visual, Proof, protected-branch and changed-plan detail into supporting files. Target under 150 lines.

## 3. Too much verification and delegation on small tasks for current models
- **Sources:** https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/prompting-claude-opus-5 says instructions like "use a subagent to verify" "cause over-verification on Claude Opus 5". It also says "Do not delegate work you can finish yourself in a handful of tool calls, and do not use subagents to verify or double-check your own work", and to "check in only when different readings of the request would lead to materially different work". https://www.anthropic.com/engineering/multi-agent-research-system: "multi-agent systems use about 15× more tokens than chats" and "most coding tasks involve fewer truly parallelizable tasks than research." https://www.anthropic.com/engineering/building-effective-agents: "only increasing complexity when needed."
- **Today:** a typo takes up to four human prompts: the intake/triage confirm (`SKILL.md:116,126`), approve-plan (`fix-tier.md:13`), the git-ship depth question, and approve-close, which asks a question even on a clean run (`close-out.md:60`). It also spawns an Opus reviewer that is "not skippable" (`fix-tier.md:21`), runs a red/green proof on base and branch (`fix-tier.md:23`), and fires the routing gate on every file (`delegation.md:101-111`). The default to "Delegate: development work, bug fixes" (`delegation.md:91`) hands work that needs shared context to a fresh agent.
- **Change:** on Fix, merge plan approval and ship depth into one question, make the reviewer optional, and close silently on a clean run. Keep fan-out conditional (it already is in `parallel-review.md:7-14`). Point users at `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`.

## 4. The reviewer prompt contradicts current model guidance and tollgate itself
- **Source:** the Opus 5 page says prompts like "only report high-severity issues" make the model "report less; ask it to report everything and filter in a separate pass instead."
- **Today:** `agents/code-reviewer.md:54` says "Only report issues with confidence >= 80". `parallel-review.md:48` says "Do not filter by confidence before this step."
- **Change:** have the reviewer report everything with a severity, and filter in the orchestrator.

## 5. The gates are prompts but sold as gates
- **Source:** https://code.claude.com/docs/en/best-practices: "If something has to happen every time, make it a hook, a deny rule, or a managed setting."
- **Today:** `SKILL.md:249` says "None of them is enforced by a hook". The README pitches "stops for your approval at gates".
- **Change:** add a PreToolUse hook that blocks Edit and Write on the base or protected branch, and one on `git commit` that blocks it until tests are green. Keep approve-plan and approve-action as prompts, which Building Effective Agents supports: "pause for human feedback at checkpoints".

## 6. The evals show consistency, not value
- **Sources:** https://code.claude.com/docs/en/plugin-evals: "A high score on its own doesn't tell you the plugin helped". Its init "proposes prompts that should and shouldn't trigger the plugin". The checklist's "Compare output with and without the plugin."
- **Today:** `evals/README.md` covers 32 triage-only cases run with `--ablation none`, and there are no negative trigger cases.
- **Change:** add 5 to 6 end-to-end cases with a baseline Δ. Add should-not-trigger cases for broad descriptions: run-tests ("test"), git-ship ("commit"), diagnose ("X is broken").

## 7. Rules overfitted from incidents
- **Source:** https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents warns against "hardcoding complex, brittle logic in their prompts".
- **Today:** incident "Why:" lines at `SKILL.md:75,112,261`, a floor and ceiling rule-collision essay at `SKILL.md:104-114`, and repeated failure-mode paragraphs.
- **Change:** keep the heuristic and move the stories to the eval cases.

## Keep
- One-level-deep tier files, and a table of contents in `delegation.md` (best-practices page: "Keep references one level deep").
- Almost no shouting: all-caps imperatives appear only in grill (twice) and qa-engineer's "NOT for proactive use". The prompting guide warns that "CRITICAL: You MUST" causes overtriggering.
- The `work` description is explicit-invoke only, which avoids overtriggering the heaviest skill.
- Triage-only mode for headless grading.
- Gating Ops on reversibility, which matches the checkpoints advice.
- Haiku for fan-out exploration (subagents docs: "routing tasks to faster, lower-cost models like Haiku").
- A guard that fails closed, and `license` set in `plugin.json`.
