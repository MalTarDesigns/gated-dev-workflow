# Tollgate vs other agent makers' guidance

Lens: OpenAI, GitHub, Kiro, Cursor, Google, AGENTS.md. Every source below was opened. "Inferred" means I read the code but did not run it.

## Findings, ranked

**1. `init` can silently stop Claude Code reading a team's existing AGENTS.md (works for strangers: high).**
- Source, https://code.claude.com/docs/en/memory: "By default, Claude reads `AGENTS.md` only when you have no `CLAUDE.md` in your working directory or above it." The recommended fix is "putting an `@AGENTS.md` import in a `CLAUDE.md` next to it."
- Tollgate today: `init.sh:26` always targets `CLAUDE.md`. `init.sh:91-92` creates the file from the template when it is absent. `init/SKILL.md:31` says "`create` targets need no question". Nothing in the plugin mentions AGENTS.md (grep finds no hits).
- Effect (inferred): in a repo set up for Codex, Cursor or Copilot, which have AGENTS.md and no CLAUDE.md, the next Claude session drops the team's instructions without saying so.
- Change: in `plan`, detect `AGENTS.md`. When there is no CLAUDE.md, create one that starts with `@AGENTS.md`, put the tollgate section under it, and say this in the report.

**2. No portable rules for teams that use several tools.**
- Source, https://agents.md: it lists Codex, Cursor, Gemini CLI, Copilot's coding agent, Jules, Windsurf and others, and says "The closest AGENTS.md to the edited file wins". Kiro "supports providing steering directives via the AGENTS.md standard" (https://kiro.dev/docs/steering/). Cursor "supports AGENTS.md in the project root and subdirectories" (https://cursor.com/docs/context/rules). Copilot reads `AGENTS.md` files "stored anywhere within the repository" (docs.github.com, add-repository-instructions).
- Tollgate today: the team rules exist only as `.claude/rules/tollgate-*.md` (`init/SKILL.md:13`). No other tool reads that path.
- Change: offer an `--agents-md` init option. It writes the four rule sets into a marked section of `AGENTS.md` and has CLAUDE.md import it. The gated workflow can stay Claude-only, but the rules (security, testing, git) are what a mixed team wants shared. This is also a selling point: "your rules follow you to Copilot and Cursor".

**3. The requester can be the only reviewer (works: medium-high).**
- Source, Copilot risks and mitigations: it "Prevents the user who asked Copilot cloud agent to create a pull request from approving it", and agent pushes go to "a new `copilot/` branch".
- Tollgate today: `default_reviewer` is empty by default, and "Empty skips it" (`README.md:56`). So on a fresh install, the only human check is the person who ran the task.
- Change: when `default_reviewer` is empty, say at close-out that the PR has no independent reviewer. Recommend a GitHub ruleset that requires one approval, and document a branch prefix such as `tollgate/` so rulesets can target agent branches.

**4. The guard is a regex backstop. The others ship OS-level sandboxes (works: medium).**
- Source, https://learn.chatgpt.com/docs/agent-approvals-security: "Codex uses an OS-enforced sandbox". "macOS uses Seatbelt", Linux uses "`bwrap` plus `seccomp`", and "By default, the agent runs with network access turned off." Copilot "restricts ... access to the internet".
- Tollgate today: `README.md:102` says the guard "is a backstop, not a sandbox" and lists three known bypasses (`README.md:104-106`). That is honest.
- Change: keep the honesty. Have init recommend turning on Claude Code's own sandbox and permission settings as the real boundary, with the hook as an extra layer. I did not verify the current Claude Code sandbox setting keys in this review (UNCONFIRMED), so check them before writing that text.

**5. EARS is still current, but tollgate's spec has no stable IDs or clarification markers (works: medium).**
- Kiro: requirements use "EARS (Easy Approach to Requirements Syntax) notation", "WHEN [condition/event] THE SYSTEM SHALL [expected behavior]" (https://kiro.dev/docs/specs/feature-specs/).
- GitHub Spec Kit does not use EARS. Its spec template uses "**Given** [initial state], **When** [action], **Then**", "**FR-001**: System MUST", "**SC-001**", and inline "[NEEDS CLARIFICATION: ...]". Its `analyze` command is "STRICTLY READ-ONLY" and maps "each task to one or more requirements".
- Tollgate today: EARS with no ID scheme. `full-tier.md:39` matches criteria "by their EARS identifier or a short quoted fragment", and nothing assigns those identifiers.
- Change: keep EARS, and number the criteria (`AC-1 WHEN ... SHALL`) so Covers, Proof rows and coverage checks match on IDs rather than on fragments. Allow Given/When/Then as the fallback in place of "plain user-story" (`full-tier.md:19`). Add `[NEEDS CLARIFICATION]` so grill gaps stay visible at approve-spec.
- Optional: Kiro uses `requirements.md` where tollgate uses `spec.md`. Renaming would let Kiro users open the same folder. I could not confirm Kiro's spec folder path from the page I opened (UNCONFIRMED).

**6. No async or background mode.**
- Source, Copilot: "Each Copilot session that runs on GitHub Actions has a maximum execution time of 59 minutes". The work runs remotely and the PR is the review point.
- Tollgate today: every gate is an `AskUserQuestion`. Headless runs exist only for triage (`work/SKILL.md:42-52`).
- Divergence: this is a strength for safety and a risk for teams who want to hand work off. Document a "PR-as-gate" mode for headless runs: stop at the spec, open a draft PR with `spec.md`, and resume on approval. Or say plainly that tollgate is interactive-only.

**7. The evals cover triage only.**
- Source, OpenAI's "A practical guide to building agents" (p. ~9): "Set up evals to establish a performance baseline".
- Tollgate today: 32 cases, all triage JSON (`evals/README.md:3`). No eval checks that a gate holds, that delegation follows the routing table, or that proof gets posted. Those are the behaviors `full-tier.md:52` calls "most-missed".
- Change: add a handful of end-to-end cases that use the `run_records` line (`close-out.md:97`) as the grader.

**8. Many agents by default against "single agent first" (risk: low-medium).**
- Source, OpenAI guide: "maximize a single agent's capabilities first ... often a single agent with tools is sufficient."
- Tollgate today: six specialist agents, plus long passages arguing for delegation (`full-tier.md:46-52`).
- Change: none needed for v0.1, because subagents keep context isolated. Have the evals measure whether delegation actually helps.

## Keep these

- **Gate before irreversible actions.** OpenAI: "High-risk actions ... should trigger human oversight". Tollgate's Ops track is "Gated before every action" (`README.md:20`).
- **Retry cap.** OpenAI: "Set limits on agent retries or actions." Tollgate caps fixes at "2 retry rounds" (`full-tier.md:60`).
- **Spec, design and tasks with approval between phases.** This matches Kiro's three files and its gated flow, where Quick Spec runs "without approval gates" for well-understood work. Tollgate's Fix and Standard tiers play the same role as Quick Spec.
- **Task-to-criterion coverage check** (`full-tier.md:44`). This is the same idea as Spec Kit's `analyze` command.
- **Plain-spoken safety limits and local-only run records** (`README.md:102-112`).

Note: the Gemini CLI page says Gemini CLI "was replaced by Antigravity CLI on June 18, 2026", so I did not use Google's guidance beyond its AGENTS.md support (`context.fileName` can include `AGENTS.md`).
