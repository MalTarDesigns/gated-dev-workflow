# Ticket adapter: none

Loaded by `work` Step 3 when `ticket_system` is `none`. There is no ticket system, so every operation is a no-op and the run continues.

- **find_or_create:** returns none. Do not search for or create a ticket, and do not ask about one at Gate 0 or at any later gate.
- **set_status:** does nothing and returns ok.
- **link_pr:** returns empty text. `maltar:git-ship` adds no `Closes` line to the PR body.
- **create_backlog:** not supported. On the Project tier, `backlog.md` is the only copy of the backlog, and approve-backlog offers no ticket option.

Say "Ticket: none (ticket_system is none)" once in the triage line, and do not mention tickets again.
