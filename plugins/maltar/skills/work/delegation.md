# Delegation reference

Who does each part of the work, and the bar an agent's return has to clear.

## Contents

- The main session implements
- What subagents are for
- The routing table
- Parallel tasks on Full
- State the return format in every brief
- Quality gate
- When two agents both match

## The main session implements

On Fix and Standard, the main session writes the code. On Full it does too, except for tasks that are genuinely parallel and independent (see below). This is the default, not a fallback.

Why: Anthropic reports that multi-agent systems use about 15 times the tokens of a chat (https://www.anthropic.com/engineering/multi-agent-research-system), and its prompting guidance for current Claude models warns that instructions to "use a subagent to verify" cause over-verification. A subagent earns its cost when it needs its own context (broad exploration, an independent review) or runs genuinely in parallel, not when it repeats work the main session can finish. A subagent also starts without the context the run has already built, so every hand-off loses some detail.

## What subagents are for

Use a subagent when it gives you something the main session cannot get by doing the work itself:

- **Exploration.** `maltar:code-explorer` maps unfamiliar code (entry points with `file:line`, data flow, patterns, the files to read next) and keeps the file dumps out of the main context. Several explorers can run at once, one per area.
- **Design on Full.** `maltar:code-architect` turns the spec and the exploration map into one concrete approach.
- **Independent review.** The built-in `/code-review` looks for bugs and `maltar:code-reviewer` checks the criteria, per [review.md](review.md). Neither carries the author's assumptions. That independence is the point, so they get the diff and the criteria, not your conclusions.
- **Parallel, independent tasks on Full.** See below.
- **Read-only investigation that shards**, such as the investigation step on the Ops track.

The explorer, the architect and `maltar:code-reviewer` have no Bash and no edit tools, so Claude Code itself stops them from changing anything. They cannot run git either: when history or a command's output matters, put it in the brief.

Keep in the main session: approval gates, decisions that need the whole picture, and outward-facing actions after their gate. A stateful session (an emulator, an SSH session, a running server) stays with whoever started it; hand it over only whole, at a step boundary, with a written brief, as the runtime walkthrough in the Check track's Proof mode does.

## The routing table

The routing table lives in a file. Read `.claude/maltar/routing.md` under the project root (from Resolved settings in `SKILL.md`) if it exists, otherwise `routing.default.md` in this skill's folder (plugin folder from Resolved settings, then `skills/work/`), and name the file in the triage line. The project file wins because it is where a team adds its own agents.

The table says who explores, designs and reviews what, and which specialist takes a parallel task of a given kind. An agent the table names that the session does not define falls back to `general-purpose`; say that you did so.

## Parallel tasks on Full

When `tasks.md` has two or more tasks that touch different files, share no state, and do not depend on each other's output, they may run as subagents at the same time. Launch them in a single message so they really run concurrently. Pick each agent from the specialist rows of the routing table.

Record the choice when you write the task, in its **Agent** field: `main`, or the agent's name with "parallel with task N". Tasks that are sequential, small, or touch shared files stay `main`. When implementation starts, follow what was recorded; changing it is an edit to `tasks.md`, said in the reply.

## State the return format in every brief

A subagent's reply lands in the main context in full, and the main session's style settings do not reach it. So every brief says what to return and how much: name the shape (findings with `file:line`, a verdict, a list of paths) and cap it, usually at 10 to 15 lines. Anything longer goes to a file under `specs/<slug>/` and comes back as a path plus a one-line verdict, per the 15-line rule in [artifacts.md](artifacts.md).

Ask for plain English in the return and in anything the agent writes. Quote the criteria the agent works against rather than pointing at a file, since a referenced file may be read only in part.

The cap is on the write-up, not on thoroughness. Do not tell a reviewer to be selective about what it finds; per [review.md](review.md), it reports everything and the main session decides what to act on.

## Quality gate

Check every agent return before building on it. Delegation moves the work, not the responsibility.

- Verify the output answers the original request, not just nearby work.
- Reject returns with placeholder values, TODO comments for critical logic, or skipped tests.
- In multi-agent runs, validate each stage before launching the next.
- Send partial or low-quality work back with specific instructions.
- Check any factual claim about external versions, compatibility, or platform limits before acting on it.

## When two agents both match

- **Visual bug you also want fixed.** Diagnose it first in a live browser (or with `maltar:diagnose` when the cause is unproven), then fix it.
- **Deploy with no platform named.** Ask rather than guess.
- **Failing test.** Usually the source is broken, not the test. Fix the source unless the test itself is wrong.
- **Payments.** Payment code (webhooks, checkout) is Build. A payment action (a refund, a void) is the Ops track.
