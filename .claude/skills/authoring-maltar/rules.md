# Rules for building MalTar

Last checked: 2026-11-23, against docs current to Claude Code v2.1.309, for the Opus 5.5, Sonnet 5.5 and Haiku 5.5 models.

Contents: [Sources](#sources) · [Skills](#skills) · [Subagents](#subagents) · [Hooks](#hooks) · [CLAUDE.md and rules files](#claudemd-and-rules-files) · [Plugin packaging](#plugin-packaging) · [Prompting current models](#prompting-current-models) · [Workflow design](#workflow-design) · [Superseded practices](#superseded-practices) · [Decisions for MalTar](#decisions-for-maltar)

A rule marked *(summary)* came from a part of the page that was cut off and summarized during the check, not read word for word. Confirm it on the page before relying on it heavily.

## Sources

| Key | Page |
|---|---|
| S1 | https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices |
| S2 | https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview |
| S3 | https://code.claude.com/docs/en/skills |
| S4 | https://code.claude.com/docs/en/sub-agents |
| S5 | https://code.claude.com/docs/en/hooks-guide |
| S6 | https://code.claude.com/docs/en/memory |
| S7 | https://code.claude.com/docs/en/best-practices |
| S8 | https://code.claude.com/docs/en/plugins/manifest-reference |
| S9 | https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices |
| S10 | https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents |
| S11 | https://www.anthropic.com/engineering/building-effective-agents (Dec 2024; the principles still hold, the tooling has changed) |
| S12 | https://www.anthropic.com/engineering/equipping-agents-for-the-real-world-with-agent-skills |

## Skills

- Only each skill's name and description load at startup, about 100 tokens per skill. The body loads when the skill fires and should stay under 5k tokens. S2
- Keep the `SKILL.md` body under 500 lines, and split it into files as it nears that. S1, S3
- `name`: at most 64 characters, lowercase letters, digits and hyphens. No XML tags, and never the words "anthropic" or "claude". Gerund names (`processing-pdfs`) are preferred. Avoid vague names such as `helper`, `utils` or `tools`. S1, S2
- `description`: not empty, at most 1,024 characters, no XML tags. It says what the skill does and when to use it, in the third person ("Always write in third person"), with specific trigger words. S1, S2
- Claude Code cuts the listing (description plus `when_to_use`) at 1,536 characters. Put the main use case first. S3 *(summary)*
- References sit one level deep from `SKILL.md`. Deeper nesting leads to partial reads. Any reference over 100 lines gets a table of contents. Split references by domain, so irrelevant ones are never loaded. S1
- Match freedom to fragility. Loose guidance when many approaches work, a template when one pattern is preferred, exact commands ("Do not modify the command") when a step is fragile. S1
- Scripts are for deterministic steps. Their code never enters the context, only their output. Say whether to *run* a script or *read* it. Scripts handle their own errors, and every constant needs a reason. S1, S2
- "Default assumption: Claude is already very smart." Add only context Claude does not already have. S1
- Anti-patterns: offering too many alternatives, time-sensitive facts outside an "old patterns" section, inconsistent terms, assuming packages are installed, magic numbers. S1
- Build evaluations before writing extensive docs. Find the gap, write three scenarios, measure a baseline without the skill, then write the least text that fixes it. Test on every model you plan to use. S1
- Use third-party skills only from trusted sources, and audit their scripts and anything they fetch. S2, S12
- Claude Code frontmatter: S3 *(summary)*
  - `disable-model-invocation: true`: Claude cannot load the skill by itself, and it can't be preloaded into subagents.
  - `user-invocable: false`: hides the skill from the `/` menu.
  - `allowed-tools`: pre-approves tools for that turn, but does not restrict other tools.
  - `disallowed-tools`: removes tools while the skill is active.
  - `context: fork`: runs the skill in a subagent without the conversation history; `agent` picks the subagent type.
  - Also available: `model`, `effort`, `argument-hint`, `arguments`, `paths`, `hooks`, `when_to_use`.
  - Unknown fields are silently ignored.
- A skill with side effects should set `disable-model-invocation: true`. S7

## Subagents

- Use one when a side task would flood the main conversation with output, or when you keep spawning the same worker. Subagents give a clean context and can be limited to certain tools. S4
- Have a subagent return a condensed summary, often 1,000 to 2,000 tokens. S10
- Plugin subagents ignore the `hooks`, `mcpServers` and `permissionMode` fields. Ship hooks in `hooks/hooks.json` instead. S4
- `tools: Read, Grep, Glob` makes a read-only reviewer, and Claude Code enforces that. Haiku suits simple subagent work. S7
- `Task` was renamed `Agent`, and the old name still works. S4

## Hooks

- "For production workflows, prefer command hooks." Prompt and agent hooks rely on model judgment, so they aren't deterministic. S5
- Exit code 2 blocks the action, and stderr goes back to Claude. A `PreToolUse` deny still applies in bypass-permissions mode. S5
- A hook cannot loosen permissions. Use the permission system for hard allow or deny. The `if` filter is best effort only. S5
- A Stop hook must check `stop_hook_active`. Claude Code overrides a Stop hook after eight blocks in a row. S5
- A Stop hook that exits 2 until checks pass is the recommended way to stop Claude from ending a turn early. S7

## CLAUDE.md and rules files

- Keep CLAUDE.md under 200 lines. Longer files "consume more context and reduce adherence". S6
- Keep only what Claude can't work out from the code: commands, conventions, non-obvious gotchas. Leave out directory layouts and architecture overviews. Steps that must always happen go in hooks. S6, S7
- `@path` imports organize a file but don't save context. HTML comments are stripped. S6
- `.claude/rules/*.md` files load at startup, unless their `paths:` frontmatter limits them to matching files. `paths` is the only field read. Task-specific instructions belong in skills, not rules. S6

## Plugin packaging

- Only `name` is required in `plugin.json`. Put components at the plugin root, not inside `.claude-plugin/`. Paths start with `./`. S8
- A plugin-root `CLAUDE.md` is not loaded. Put that content in a skill. S8
- In `userConfig`, mark secrets with `sensitive`. Shell hooks read values from `CLAUDE_PLUGIN_OPTION_<KEY>`. Skills, agents and exec-form hooks use `${user_config.KEY}`. S8
- `${CLAUDE_PLUGIN_ROOT}` changes on every update, so persistent state goes in `${CLAUDE_PLUGIN_DATA}`. S8
- Run `claude plugin validate --strict` in CI. S8
- Every enabled skill and agent description costs context on every turn. S8

## Prompting current models

- Current models follow the system prompt more closely. Replace "CRITICAL: You MUST use this tool when…" with "Use this tool when…". There is no general ban on emphasis: keep it for a rule that keeps being missed. S1, S9
- "If in doubt, use [tool]" causes over-triggering. S9
- Explain why: "Claude can generalize from the explanation". Prefer general instructions over step-by-step scripts. S9
- Opus 5 over-verifies when old verification instructions remain. Delete them rather than rewording them. S9 *(summary)*
- Opus 5 delegates to subagents readily. For simple, sequential or single-file tasks, tell it to "work directly rather than delegating". S9 *(summary)*
- Thinking is adaptive and controlled by effort. "Think harder" wording is obsolete. S9
- Ask for action ("Change this function") rather than suggestions when you want changes. S9
- Examples: 3 to 5, varied, inside `<examples>` tags. S9

## Workflow design

- Start with the simplest thing that works, and add complexity only when it's needed. Workflows follow fixed paths; agents choose their own. S11
- Treat context as "a finite resource". Aim for "the smallest possible set of high-signal tokens". Load files just in time by path, rather than up front. S10
- For long work, keep state in files and git (progress notes, JSON), and work on a few things at a time. A fresh context window can beat compaction. S9, S10
- Give Claude a pass or fail check, and ask for evidence: the command and its output. S7
- After two failed corrections, start fresh with `/clear` and one better prompt. S7

## Superseded practices

- ALL-CAPS or IMPORTANT emphasis by default. S7 *(summary)*, S9
- "Think harder" or "don't be lazy" wording. S7 *(summary)*, S9
- Architecture overviews in CLAUDE.md. S6
- `.claude/commands/` files: these are merged into skills, though the old format still works. S3

## Decisions for MalTar

How MalTar applies the rules where they conflict or leave a choice.

- **`work` and `git-ship` stay model-invocable**, despite S7's side-effect rule. The evals call `work` through the Skill tool ("Using maltar's work skill…"), and `work` hands off to `git-ship` through the Skill tool. `disable-model-invocation` would block both. Their own gates protect them: `work` confirms triage, and `git-ship` asks how far to ship.
- **`cleanup` stays model-invocable.** `work` calls it through the Skill tool at close-out. Its dry run and its one question protect it, and remote deletes are left out of its `allowed-tools`, so Claude Code asks for them too.
- **`plugin.json` has no `version`.** Claude Code then uses the git commit as the version, so every merge reaches users on update. A fixed version hides new commits: "Users get a new copy only when the plugin's computed version differs" (code.claude.com/docs/en/plugins/host-marketplace). `claude plugin validate --strict` warns about the missing field, and CI accepts that one warning only. Release numbers live in the CHANGELOG and git tags.
- **`init` is user-only** (`disable-model-invocation: true`). It writes project files, and no skill calls it.
- **Gates use `AskUserQuestion`**, never plain-text questions. Headless runs end at their first gate.
- **A question carries its own facts.** Text written just before `AskUserQuestion` reaches the user as a one-line paraphrase (seen in Claude Code 2.1.358), so what they must read goes inside the `question` as plain lines, or in a reply that ends the turn without the tool. This holds for every skill that asks, not only `work`, whose layout is under "How a gate looks" in its `SKILL.md`.
- **Headless evals have no `AskUserQuestion`.** A gate shows up as a question in the reply text, and the graders allow for that. When a case fails on every run, read its trace (`--keep-temp`) before changing anything, and suspect the skill before the environment.
- **A tool a case needs beyond the defaults must also be granted on the command line** (`--allow-tools Write Edit`). Listing it in the case's `allowed_tools` alone is ignored, and the run logs `not granted`.
- **Commit messages carry no co-author trailer and no email address.** `scripts/scrub.sh --commits` fails CI on either.
- **Ported skills are rewritten, not copied.** `tdd` was rewritten for this reason after v0.5.0.
