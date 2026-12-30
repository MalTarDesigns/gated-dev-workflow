# Ops track

For work whose deliverable is an action in any live external system (email, chat, ticketing, payments, DNS, hosting consoles) rather than a change to a codebase.

This track has no size tiers. Build sizes by blast radius because a diff can be reviewed in proportion to it. Ops varies on a different axis, whether the action can be taken back, and a one-line email to the wrong recipient is not smaller than a long one to the right recipient.

```
SCOPE, INVESTIGATE (read-only, with the diagnose step when set), APPROVE-ACTION, EXECUTE, VERIFY FROM THE SYSTEM, REPORT
```

The shape to hold on to: **everything before the gate is free, everything after it is permanent.** Investigation costs nothing and can be repeated, so do it thoroughly. The single step that matters is the one where something leaves the building.

## Steps

**A step re-routed from a Check run.** When a Check run needs a live side effect it could not get from a local or mocked endpoint, that one step comes here, per [check-tier.md](check-tier.md). Scope it as the single action, then gate it at step 3 like any other.

1. **Scope it in one line.** Name the action, the target, and the system, in the reply. "Change the `www` CNAME on example.com to point at the new load balancer." Not a plan file, one sentence. If that sentence cannot be written yet, the task is still an investigation and the action is not yet known, which is fine, continue to step 2 and write it when you can.

   Ops writes a file only when the run produces something durable and non-regenerable: a decision record, a reconciliation, a report someone outside the run will read. A single message or a record update is not that, and no `specs/` folder is created for it. When a file is warranted, follow [artifacts.md](artifacts.md) like any other tier.

2. **Investigate, read-only, and delegate it.** Read the full context before deciding anything: the whole thread rather than the last message, the actual record in the system itself, the current DNS answer. This is read-heavy work that shards well, so send it to the agents in the routing table (see [delegation.md](delegation.md)) and run independent lookups concurrently in a single message.

   Nothing here is gated. Reading an inbox, listing records, and opening a link in a browser to see what it does are all free actions, and doing more of them is how the action itself gets decided correctly.

   **When triage set diagnose to yes, run [diagnose-step.md](diagnose-step.md) here,** after Gate 0 and before the first approve-action. Its outcome decides the action, or ends the run when the cause is in code, it is not a bug, or it cannot be reproduced.

   **Find the real cause before proposing the fix.** Why: a reported symptom often differs from the underlying state, and acting on the report can destroy something that was still valid, such as replacing a record that was still valid and only needed to be sent again. Read the record itself, then choose the action that fixes the cause.

3. **Gate before acting (approve-action).** Present, laid out per "How a gate looks" in [SKILL.md](SKILL.md):

   - the exact action, in plain words ("send this reply", "void record X and issue a replacement", "refund $240 to this customer")
   - the exact target: recipient address, account id, record id, channel. Full identifiers, not descriptions, because a wrong target is the expensive failure and it is invisible in a summary
   - the exact content or amount. For a message, that means the draft body itself, not a characterization of it
   - whether it can be undone, said plainly. "This cannot be recalled once sent" is a fact the user needs before answering, not a caveat to add afterwards

   Then ask and wait. The content must be inside the box or in a reply that ends the turn, never in text before the box, where the user would not see it. This gate does not scale down for a small action: a one-line chat message is gated exactly as a $4,000 refund is, because the cost of the gate is one exchange and the cost of skipping it is unbounded.

   **Where another skill or project rule is stricter, it wins.** If email is drafts-only, the option presented is draft or send, and draft is the default. Never present an option set whose safe choice is missing.

   **Read the governing skill or rule before drafting the action, not after.** Where the project's `CLAUDE.md`, `.claude/rules/`, or an installed skill covers the system or the writing voice, it is authoritative over anything inferred from recent history in that system.

   If the user changes the action at the gate, or later in the run, that re-opens it exactly as a changed plan re-opens approve-plan in [SKILL.md](SKILL.md). Re-present the revised action and ask again.

4. **Execute exactly what was approved.** No adjacent tidying, no second message, no extra record, no "while I was in there". The approval attached to one action and covers one action.

   Where the work spans several systems, gate each outward-facing action separately unless they were approved together as a set. Sending an email and updating a ticket are two actions, and approval of the first is not approval of the second.

   Claude Code may show its own prompt as the call runs. If it is declined or refused, stop and report that the action was not taken. Never try another route, such as a script or a different tool, to get the same write through.

5. **Verify from the system, never from the tool's response.** A success response proves an API call was accepted, not that the intended state exists. Read the state back from the thing itself and quote what came back.

   | Action | What proves it |
   |---|---|
   | Email drafted or sent | List it back and confirm the thread id matches the intended thread |
   | Payment write | Re-read the object and check the field that changed |
   | Ticket or record write | Re-query the record and check the field values |
   | Chat post | The permalink, or the message read back from the channel |
   | DNS change | `dig +short` answering with the new value, not the console's confirmation |

   This is not ceremony. Why: an API can return a healthy id for an action that landed in the wrong place, such as a threaded email reply that silently became a new conversation. Check the property that matters, here the thread id, because the create call's success says nothing about it.

   Follow the proof rules in [SKILL.md](SKILL.md): the evidence goes in a file or is quoted in the reply, and "I checked and it worked" is not evidence.

6. **Report what happened and what is still open.** State the action taken, the verification that confirms it, and anything the run deliberately did not do. Where a draft was created rather than sent, say plainly that it is waiting on the user, because an ops run that ends with an unsent draft looks finished and is not.

## Close out

Read [close-out.md](close-out.md) and run it. It carries the approve-close gate for every track.

Ops usually has nothing for `maltar:git-ship`, since there is no diff. Skip it rather than inventing a commit. When the run did produce a durable file worth keeping, ship that file as its own small commit.

## Guardrails

- **An Ops run that uncovers a bug does not fix it.** Report it and stop, per "Exits between tracks" in [triage.md](triage.md). The fix is a new Build run. It never passed a plan gate, and an outward-facing errand is the worst context in which to start editing code.
- **An Ops run that turns out to need code does not quietly become one.** Say so and re-triage.
- **Never act on a reporter's diagnosis without checking it.** People report symptoms accurately and causes unreliably, and the difference decides whether the correct action is a resend or a reissue.
- **Money and identity get read back twice.** Before a charge, refund, or void, confirm the amount and the customer from the record itself, not from the thread that referenced it.
- **Credentials never go in the action.** Per the security rules, no password or key in an email, a chat message, or a ticket. Say the details follow separately.
- **No new outward-facing surface without being asked.** Do not add a topic to a message, a field to a record, or a channel to a post because it seemed helpful. Mention it in the report and let the user decide.
