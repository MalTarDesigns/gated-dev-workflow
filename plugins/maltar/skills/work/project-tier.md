# Project tier

For work too big for one run: a new product, a multi-phase build, or a request that already lists phases or several separate deliverables. The Project tier writes no code itself. It turns the project into a backlog of stories, each sized to ship as its own Standard or Full run with its own subtasks, and gets the backlog approved. It then asks before it starts the first story.

Contents: [Files](#files) · [Steps](#steps) · [Story rules](#story-rules) · [backlog.md format](#backlogmd-format) · [Continuing a project](#continuing-a-project)

## Files

Choose a short kebab-case `<slug>` for the project. Everything lives in `<project-root>/specs/<slug>/`, per [artifacts.md](artifacts.md):

- `project.md`: the goal, who it's for, what's in and out of scope, key decisions, constraints, the inputs still needed from people, and what "done" means for the whole project. Open it with the Status section from artifacts.md.
- `backlog.md`: the stories, in the format below. It is the source of truth for the project's progress. A ticket system only mirrors it.
- `S-<n>-<story-slug>/`: each story's own run folder, made when that story starts. It holds the story's `plan.md` (Standard) or `spec.md`, `design.md` and `tasks.md` (Full).

Prices, quotes, billing and notes about a client never go in these files, the same as any spec. They go in the ticket.

## Steps

1. **Groom the project.** When the request already states the goal, at least one explicit out, the constraints and a main risk, skip `maltar:grill`: note any shaky assumption in `project.md` and go to step 2. Otherwise run `maltar:grill` on the gaps only. Settled domain terms go through `maltar:domain-glossary`. Ask nothing else before approve-backlog: open questions go in `project.md` under **Needs from people**, and both files are written before the first question.

2. **Write `project.md`.** Keep it to what a story author needs: no implementation detail beyond the decisions the request already made. List inputs that people still owe (credentials, real prices, content, sign-off) under **Needs from people**, each with who owes it.

3. **Write `backlog.md`.** Break the project into stories that follow the story rules below, each with acceptance criteria, a tier, dependencies and subtasks. When the request names its own phases, use them as the grouping, but still split any phase too big for one run.

4. **Gate, approve-backlog.** Show it per "How a gate looks" in [SKILL.md](SKILL.md): never in text before `AskUserQuestion`. Show a compact table (ID, title, tier, depends on, number of subtasks), the paths to both files, and any story blocked on **Needs from people**. Offer:
   - Approve the backlog (Recommended)
   - Revise, with what to change

   When the ticket adapter supports `create_backlog`, split the first option into "Approve and create the tickets" and "Approve, file only". Confirming the first is the approval to create them. Revising rewrites the files and asks again. Approving the backlog never starts a story.

5. **Mirror to the ticket system**, when approved. Run the adapter's `create_backlog` with the project title and the stories. Write each returned ticket id next to its story in `backlog.md`. An adapter without `create_backlog`, or one that fails, leaves the backlog in the file only: say so in one line.

6. **Gate, approve-start.** Pick the first story that is `todo`, has every dependency `done`, and isn't blocked on **Needs from people**. Ask with `AskUserQuestion` before touching anything for it. Show its ID, title, tier, acceptance criteria and subtasks. Offer:
   - Start S-<n> now (Recommended)
   - Start a different ready story, listing them
   - Stop here, and start it later with the command under "Continuing a project"

   On "Stop here" the run goes to close-out, with the backlog approved and nothing built.

7. **Run the story.** Mark it `in progress` in `backlog.md`. Then run it through its tier's playbook ([standard-tier.md](standard-tier.md) or [full-tier.md](full-tier.md), or [fix-tier.md](fix-tier.md) for a Fix story) as a normal run:
   - The story's tier was confirmed at approve-backlog and its start at approve-start, so there is no new Gate 0.
   - The story is the task. Its acceptance criteria are the run's acceptance criteria, and its subtasks are the starting point for the plan or `tasks.md`.
   - The run's working folder is `specs/<slug>/S-<n>-<story-slug>/`, and its ticket is the story's ticket.
   - The story's own gates (approve-plan, or approve-spec and approve-plan) still run.

8. **Close the story.** The story run's close-out also updates `backlog.md`: the story's status, each subtask ticked or marked dropped with the reason, and the PR link. Then name the next ready story in the close-out reply, with the command that starts it. Never start the next story without asking: each story starts only through approve-start.

## Story rules

- **Each story ships on its own.** It ends in a PR that leaves the product working, and can be demonstrated or verified by itself. Prefer thin end-to-end slices (data, API and UI for one capability) over one layer at a time.
- **Setup comes first and is small.** A skeleton story (repo, CI, config loading, interfaces with mocks) is allowed as S-1 when later stories need it. Mark it as setup.
- **Each story fits one run.** Size it as Fix, Standard or Full with the triage rules. A story you would size bigger than Full is two stories.
- **Acceptance criteria are checkable.** Two to six per story, written so a test, a command or a screenshot can prove each one. They carry IDs `S-<n>.AC-<m>`.
- **Subtasks are steps a reviewer can check.** Three to eight per story, each a concrete change ("add the pricing engine with tests for airport flat rates"), not an activity ("work on pricing").
- **Dependencies are explicit.** A story lists the stories that must be done first, or "none". No cycles.
- **Order by dependency, then by value.** The earliest stories should get something real in front of the user.
- **Scope limits from the request stay out.** Anything the request excludes, or that was cut, goes under **Out of scope** in `backlog.md` with the reason.
- **Use the project's words.** Story titles and criteria use the terms in `GLOSSARY.md` when the repo has one.

## backlog.md format

```markdown
# Backlog: <project title>

## Status
<per artifacts.md>

## Stories

### S-1: <title>
Tier: Standard · Depends on: none · Status: todo · Ticket: <id or none> · PR: <url or none>
Setup story.
Outcome: <one sentence: what is true for a user or the team when this ships>

Acceptance criteria:
- S-1.AC-1: <checkable criterion>
- S-1.AC-2: <checkable criterion>

Subtasks:
- [ ] <concrete change>
- [ ] <concrete change>

### S-2: <title>
...

## Out of scope
- <item>: <reason>
```

Status is one of `todo`, `in progress`, `blocked`, `done` or `dropped`. A `blocked` story names what blocks it.

## Continuing a project

A later run continues the project when the request points at it: "`/maltar:work next on <slug>`", "start S-3 of <slug>", or "continue the <project> backlog". Read `backlog.md` and pick the named story, or the next ready one. The story's tier counts as a stated triage, so Gate 0 is skipped. A request that names the story ("start S-3") counts as approve-start. "Next" still asks approve-start, showing the story it picked. If the story's dependencies aren't done, say which, and ask before going ahead. Then run steps 7 and 8.

When a story run discovers that the backlog is wrong (a story is too big, a dependency is missing, or new work turned up), record it in `backlog.md` at close-out and say so. Adding or re-scoping stories goes behind approve-backlog again.
