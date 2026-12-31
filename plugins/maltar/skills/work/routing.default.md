# Routing table (default)

Which agent explores, designs, or reviews what, and which specialist takes a parallel task on Full. `/maltar:work` reads `.claude/maltar/routing.md` in the project when it exists, and this file otherwise. The triage line names the file it loaded.

Implementation defaults to the main session on every tier. The specialist rows apply only to genuinely parallel, independent tasks on Full, per `delegation.md`.

| Work | Agent |
|---|---|
| Mapping how code works before a plan or design (Standard when the area is unfamiliar, Full) | `maltar:code-explorer` |
| Architecture and implementation design (Full) | `maltar:code-architect` |
| Independent review of a diff against its requirements (Standard, Full, Check). Bugs go to the built-in `/code-review`, per `review.md` | `maltar:code-reviewer` |
| Parallel task on Full: backend APIs, database, auth, server logic, payment integration code | `maltar:backend-developer` |
| Parallel task on Full: frontend components, state, routing, styling, responsive work | `maltar:frontend-developer` |
| Parallel task on Full: tests and coverage for code that already exists | `maltar:qa-engineer` |
| Anything else worth handing off: research, read-only investigation, infrastructure, docs | `general-purpose` |

## How to add your own agents

1. Run `/maltar:init`, or copy this file to `.claude/maltar/routing.md` in the project root yourself. Commit it, so everyone on the project routes the same way.
2. Add a row per agent: a short description of the work it owns, then its name exactly as Claude Code lists it in `/agents`. A plugin agent is `<plugin>:<agent>`; a project or user agent is its bare name.
3. Put the more specific row above the more general one. When two rows match, the first wins.
4. Keep the `general-purpose` row last as the catch-all.

An agent named here that the session does not define falls back to `general-purpose`, and the run says so, so a typo costs a fallback rather than a stopped run.
