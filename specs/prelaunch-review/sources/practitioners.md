# Tollgate review: practitioner lens

Sources opened and quoted: Willison (2), Beck, Harper Reed, Ronacher, Hashimoto, Cognition (Walden Yan), HumanLayer, METR (2), Anthropic engineering + Claude Code best-practices docs (vendor, not practitioner). Not consulted: Osmani, Ball, Yegge, Huntley.

## Speed evidence

- METR, 10 Jul 2025 (16 devs, 246 issues): "developers ... take 19% longer than without". They "expected AI to speed them up by 24%" and afterwards "still believed AI had sped them up by 20%." https://metr.org/blog/2025-07-10-early-2025-ai-experienced-os-dev-study/
- METR update, 24 Feb 2026 (57 devs, 800+ tasks): the signal was "unreliable". Point estimates ranged from a 4% to an 18% speedup, with confidence intervals that cross zero, and METR calls them "only very weak evidence". https://metr.org/blog/2026-02-24-uplift-update/
- I found no study measuring heavy agent process against light process. That gap does not show process helps or hurts. What METR does show is that self-reported speed is unreliable, so tollgate cannot claim it saves time without measuring it.

## Findings, ranked

**1. The Fix tier carries ceremony that practitioners use agents to avoid.** (Works: high.)
- Practice: Willison says "any small maintenance task is something that's worth trying with a coding agent" (https://simonwillison.net/2025/Oct/5/parallel-coding-agents/). Anthropic's best-practices page: "If any other advice on this page ever starts to feel like busywork, that's probably a sign it belongs in this table too" (https://code.claude.com/docs/en/best-practices).
- Today: a typo goes through all of these in order. An AskUserQuestion approval before any edit (fix-tier.md:13). A ticket `find_or_create` (SKILL.md:126). A feature branch (fix-tier.md:17). Tests and lint. A code-reviewer subagent that is "not skippable" (fix-tier.md:21). git-ship, then pr-proof (SKILL.md:212), then an approve-close gate (close-out.md:3).
- Change: let the Fix tier edit first, then show the diff and ask once. Make the reviewer run only when logic changes, and skip it for strings and config. Fold close-out into that same single question. A trial user's first run will usually be a Fix, and this is where tollgate will feel slow.

**2. Implementation is delegated by default, against the clearest guidance on coding agents.** (Works: high.)
- Practice: Cognition says Claude Code's subagent "is usually only tasked with answering a question, not writing any code", and that parallel multi-agent setups "only result in fragile systems" (https://cognition.com/blog/dont-build-multi-agents, 12 Jun 2025). Anthropic: "Handing the same task to a subagent doesn't make the answer any better. A fresh reviewer does help" (best-practices). Anthropic again: multi-agent systems use "about 15× more tokens than chats", and coding is a weak fit (https://www.anthropic.com/engineering/multi-agent-research-system).
- Today: the orchestrator's job "is not to do the work in its own context" (SKILL.md:150). Implementation routes to backend and frontend specialist agents (routing.default.md:7-8, standard-tier.md:15).
- Change: on Standard, implement in the main context by default. Keep delegation for exploration, research and independent review, which the sources support. On Full, delegate implementation only for tasks that are truly independent, ideally in worktrees.

**3. The instruction volume is far past what practitioners recommend.** (Works: high.)
- Practice: frontier models "can follow ~ 150-200 instructions with reasonable consistency", and "< 300 lines is best, and shorter is even better" (https://www.humanlayer.dev/blog/writing-a-good-claude-md, 25 Nov 2025). Anthropic: "piling on emphasis mostly makes Claude over-apply the rule ... the file needs to be shorter."
- Today: work/SKILL.md is 299 lines, and the skill text totals about 197 KB. Many lines are repeated "do not skip this" warnings (fix-tier.md:15, 19, 21; delegation.md:49, 63).
- Change: cut SKILL.md down to the router and move the restated warnings out. Before trimming, measure gate compliance with evals so the cut can be checked.

**4. The gates are prose, while the docs say rules that must hold every time belong in hooks.** (Works: medium-high.)
- Practice: "If something has to happen every time, make it a hook, a deny rule, or a managed setting." The docs suggest a `Stop` hook for "a check that has to pass." Hashimoto: "If you give an agent a way to verify its work, it more often than not fixes its own mistakes" (https://mitchellh.com/writing/my-ai-adoption-journey, 5 Feb 2026).
- Today: "None of them is enforced by a hook" (SKILL.md:249). The only hook is a Bash danger guard (hooks/hooks.json).
- Change: add one opt-in `Stop` hook that runs the project's test command, and make pr-proof's check script hard-fail. Keep the enforced set small, as the docs advise.

**5. TDD exists but is not wired into any tier.** (Works: medium.)
- Practice: Beck's rules include "Always write one test at a time, make it run, then improve structure". His warning signs include tests being disabled or deleted (https://newsletter.kentbeck.com/p/augmented-coding-beyond-the-vibes, 25 Jun 2025). Willison: with "a robust, comprehensive and stable test suite agentic coding tools can fly" (https://simonwillison.net/2025/Oct/7/vibe-engineering/).
- Today: `tollgate:tdd` is listed (SKILL.md:9), but no tier invokes it. Verify only runs the existing tests (standard-tier.md:37).
- Change: on Standard and Full bug fixes, require a red-then-green test through `tollgate:tdd`. Add "tests deleted or skipped" to the code-reviewer agent's checklist.

**6. The evals grade triage labels, not outcomes.**
- Practice: METR's gap between belief and measurement (above).
- Today: 32 cases, each graded by regex on track and tier (evals/README.md:3-9).
- Change: add a small outcome suite that compares a plain Claude Code baseline against tollgate on 5 to 10 tasks. Record pass rate, wall time and tokens per tier., not the 19% headline.

## Keep these, they match practice

- **Plan written to a file.** Harper Reed: "Brainstorm spec, then plan a plan, then execute ... Discrete loops", using spec.md, prompt_plan.md and todo.md (https://harper.blog/2025/02/16/my-llm-codegen-workflow-atm/). Beck: "Always follow the instructions in plan.md." This matches artifacts.md and the Standard and Full tiers.
- **The changed-plan gate and the guardrail against scope creep.** Beck flags "Functionality I hadn't asked for." This matches fix-tier.md:31 and SKILL.md:252.
- **Proof as a file, and the Verify track.** Willison lists "really good manual QA" and code review. Hashimoto stresses verification tooling. This matches SKILL.md:176-215.
- **Close-out lessons.** These match Hashimoto's harness engineering: "Each line in that file is based on a bad agent behavior."
- **Feature branches and protected branches.** Willison: "Good version control habits."
- **Committed routing.md and ticket adapters.** These answer Harper Reed's complaint that such workflows are "largely a solo endeavor" and "not easy to use as a team."
- **Read-only parallel review.** This fits Willison's point that "the natural bottleneck ... is how fast I can review", and Cognition's view that subagents suit question-answering.
- **Tiering itself.** Sizing the process to the task is right. The problem is that the bottom tier is not small enough yet.
