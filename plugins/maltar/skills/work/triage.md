# Triage

Contents: [The four fields](#the-four-fields) · [Triage-only output](#triage-only-output) · [Step A: Pick the track](#step-a-pick-the-track) · [Step B: Size the build work](#step-b-size-the-build-work) · [Step C: Diagnose, yes or no](#step-c-diagnose-yes-or-no) · [Step D: Pick the Check modes](#step-d-pick-the-check-modes) · [approve-triage (Gate 0)](#approve-triage-gate-0) · [Exits between tracks](#exits-between-tracks) · [Routing examples](#routing-examples) · [After editing triage](#after-editing-triage)

Triage decides how much process a run gets. It runs first on every run and sets four fields. approve-triage (Gate 0) confirms them, except in triage-only mode.

## The four fields

| Field | Values | Set when |
|---|---|---|
| Track | `Build`, `Check`, `Ops` | Always |
| Tier | `Fix`, `Standard`, `Full`, `Project` | Build only. The size of the change |
| Diagnose | yes, no | Build and Ops. Yes when a symptom is reported and the cause is not known or shown |
| Modes | `Review`, `Proof`, `Diagnose`, `Design` | Check only. A list: several modes run in one report |

Give a short reason for every field you set. A field that does not apply to the track is left empty (`null` in the JSON line).

## Triage-only output

In triage-only mode, print exactly one JSON line and nothing else:

```
{"track": "<Build|Check|Ops>", "tier": "<Fix|Standard|Full|Project>" or null, "diagnose": true|false or null, "modes": ["<Review|Proof|Diagnose|Design>", ...] or null, "alternative": "<Build|Check|Ops>" or null, "rationale": "<one sentence>"}
```

- `tier` is a string only on Build, and `null` on Check and Ops.
- `diagnose` is `true` or `false` on Build and Ops, and `null` on Check.
- `modes` is a non-empty list only on Check, and `null` on Build and Ops.
- `alternative` names the second track when two tracks fit (see "When two tracks fit"), and is `null` otherwise.
- `rationale` is one sentence that gives the reason for each field you set.

## Step A: Pick the track

The track is decided by **what the work does to the system**, before anything is sized:

- **Build**, the default. The work changes code or writes a document that is the deliverable. It ends in a draft PR. Continue to Step B and size it.
- **Check**, when the work reads and runs code and changes nothing. Typical phrasings: "prove this PR works", "check this before we merge", "does this actually fix it", "review this branch", "validate the release build", "why does X happen? don't fix it", "how should we build X?". Skip the size table: there is no diff to size. Pick the modes in Step D.
- **Ops**, when the deliverable is an action taken in a live external system rather than a change to a codebase: email, chat, ticketing, payments, DNS, hosting consoles. Typical phrasings: "reply to this email", "update the payment link", "close that ticket", "post an update in the team channel", "refund that charge", "point the subdomain at the new server". Skip the size table and go to [ops-tier.md](ops-tier.md).

Diagnose is not a track. It is a step that Build and Ops runs take when the cause is unproven (Step C), and a mode a Check run can run alone (Step D).

The tell for Build against Check is **whether the request asks for a change**. "Fix the chat bug" is Build. "Prove the chat fix works" is Check, even though it concerns the same code and might be far more work than the fix was. Sizing signals like blast radius describe a change you are about to make, so they say nothing useful about work that is already committed. A symptom with "fix it", or a bare bug report, is Build with diagnose on. A symptom with "don't fix", "just report back" or "find out why" is Check with the Diagnose mode.

Where the failure lives decides between Build and Ops for a symptom. A symptom in code is Build with diagnose on. A symptom whose failure lives in a live external system (email delivery, DNS, a payment provider, hosting) is Ops with diagnose on, even as a bare report: "Emails stopped sending" is Ops. If the diagnosis then finds the cause in code, the Ops run reports it and stops, and the fix is a new Build run (see "Exits between tracks").

The tell for Ops is **where the result lands**. Build and Check both end inside a repository, as a diff or as a report about one. Ops ends in someone else's inbox, ledger, or database, where you cannot revert it. A task that touches no repository at all is the clearest signal, and `NOT_A_GIT_REPO` at triage is a strong hint, though not proof on its own: documentation and planning also run outside a repo without being Ops. Reading a live system is never Ops: checking that a link still opens, or reading a dashboard, is Check.

Ops is not "small work" and it is not a fallback for anything that does not fit. Writing the code for a payment provider's webhook handler is Build, because the deliverable is a diff. Issuing a refund through that same payment account is Ops, because the deliverable is moved money. Same system, different track.

Ops carries no size tiers, deliberately. Build sizes by blast radius because a diff can be large or small and reviewed accordingly. Ops work varies on a different axis, whether the action can be taken back, and a one-line email to the wrong recipient is not smaller than a long one to the right recipient. What Ops gates is reversibility, not scale.

A compound ask that contains a check and a fix, such as "check whether we handle expired tokens, and fix it if we do not", starts on Check: the check has to happen before the fix is even known to be needed. If the check finds work to do (a defect found by Review, Proof or Diagnose), Build starts at its Plan gate (see "Exits between tracks").

### When two tracks fit

Some requests honestly fit two tracks, for example "the payment link we sent the client is broken, sort it out" (Build, if the code that makes the link is wrong, or Ops, if one link needs re-sending). Pick the more likely track, name the other as `alternative`, and show both with reasons at Gate 0. Do not guess silently.

## Step B: Size the build work

Build only. Classify the task into exactly one tier using four signals. When a task sits between two tiers, choose the heavier one.

- **Blast radius:** how many files and systems the change touches. One function is small, many modules or multiple services is large.
- **Reversibility and lifespan:** a throwaway tweak or easily reverted change is light, durable production code that must last is heavy.
- **Complexity:** mechanical and well understood is light, novel or algorithmically involved is heavy.
- **Requirement clarity:** you could describe the diff in one sentence is light, the requirements are fuzzy or need interrogation is heavy.

| Tier | Fits when | Gates after Gate 0 |
|------|-----------|-------|
| **Fix** | One-sentence diff, localized, low risk. Typo, copy edit, log line, single-function bug, config tweak. | approve-diff, which also carries Gate 0 |
| **Standard** | A feature or bugfix across a few files, approach mostly known, low ambiguity. | approve-plan |
| **Full** | Large, complex, ambiguous, multi-system, or genuine spec triage. High blast radius or unclear requirements. Still one change that ships in one PR. | approve-spec, approve-plan, pre-commit verify |
| **Project** | More than one run can hold: several deliverables that each ship on their own, a request that lists phases or milestones, or a timebox of weeks. Planned as a backlog of stories, each later run as Fix, Standard or Full. | approve-backlog, approve-start, then each story's own gates |

Heuristics that override the table, in precedence order. Where two apply to the same task, the one higher in this list wins.

0. **Several pieces that each ship on their own, Project.** When the finished work is more than one PR's worth of separately useful pieces (a new product with a widget, a dashboard and payments; a request with phases 1 to 9), it is Project, whatever else applies. One large change that only works once all of it lands, such as a migration or SSO across web and API, is Full, not Project. Why: a Full run plans one change for one session, and a multi-phase build forced into it becomes one giant task list that no session can finish.

1. **Cannot state the finished shape yet, Full.** If you could not write down what the finished work looks like, no other signal matters: the run needs a spec before it needs a size. This sits first among the size rules (rule 0 decides scope, not size), because it is the only heuristic about what you do not yet know, and the others all assume the shape is already settled.
2. **A shared or global file is never Fix.** Blast radius sets a floor of Standard whatever the diff looks like.
3. **Unfamiliar code you must explore before deciding is at least Standard.** A floor, never a ceiling. If exploration is needed *because* the shape is unknown, rule 1 has already made it Full, and this rule does not pull it back down.
4. **Tests against code that already exists are Standard**, because the behavior to cover is already decided even when the module is large.
5. **A document whose shape is conventional is Standard** (an SOP, a runbook, an API reference, a decision record), because the format decides the structure and only the content has to be gathered. A document is Full only when what it should even say is the open question, as in a proposal or a strategy the run has to work out first, which is rule 1 applied to prose.
6. **Diagnose on is at least Standard.** Until the cause is proven, the shape of the fix is unknown. Diagnosis may propose a lighter or heavier tier at the Plan gate.

**The collision to watch, rules 1 and 3.** "Refactor the payments module, you must explore the code first to decide the approach" trips both: the code is unfamiliar, and the finished shape is unknown. It is Full. Rule 3 says *at least* Standard, which sets a floor and cannot cap anything, so reading it as "therefore Standard" is the misread. Why: an isolated run returned Standard on exactly this case by applying rule 3 and never reaching rule 1.

The general form: a floor rule ("at least X") and a ceiling rule ("is X") never cancel out. Apply the floor, then keep reading.

**The collision to watch, rules 0 and 1.** "Add a loyalty program with points, rewards and referral codes" trips both: it lists separately useful pieces, and its finished shape cannot be stated yet. It is Project. Rule 0 sits above rule 1, and the Project tier's backlog step is where the shape gets worked out, one story at a time. A list of parts that only work once all of them land, such as a migration across three apps, is still Full under rule 0's own exception. Rule 1 decides alone when there is no list of pieces at all, as in "our returns process is a mess, sort it out", which stays Full.

A refactor that must not change behavior is Build, sized like any other change. Its proof is that behavior is unchanged, per the refactor rule in [artifacts.md](artifacts.md).

## Step C: Diagnose, yes or no

Build and Ops only. Diagnose is **yes** when a symptom is reported and its cause is not known or shown. It is **no** when the person asking states the cause and the change to make, such as "the discount is applied after tax at `pricing.js:42`, fix it there", or when there is no symptom at all (a feature, a refactor, an action).

"Fix the null weight in Edit Profile" names a cause, so diagnose is no. "Edit Profile crashes" names a symptom, so diagnose is yes, even when a cause looks obvious. Why: symptoms that look obvious are often wrong. In one batch of four tester findings, two had other causes. Treat a symptom as unproven until the person asking names its cause, down to a `file:line` or a function. A cause that only a ticket or a report names is different, see the next paragraph.

A cause named in a ticket is a lead, not a proof. When the request points to an issue, ticket or report written by someone else that names a cause (a `file:line`, a field, a function) and the ticket shows no reproduction of the symptom through that code, diagnose is **yes**. Why: an issue once blamed a mapping line by `file:line` and gave real examples, so diagnose was set to no. The running path never reached that line. The real cause was a different data source, found only after the plan was approved, and the plan had to be redone. A cause the user states as the change to make ("add the null check in X") is still diagnose no.

How the step runs is in [diagnose-step.md](diagnose-step.md).

## Step D: Pick the Check modes

Check only. List every mode the request asks for. Several modes run in one report.

| Mode | When | Produces |
|---|---|---|
| Review | "review", "look over", "check this before merge" | Findings, with confidence scores |
| Proof | "prove", "verify", "validate", "does it actually fix", "does it still work" | A verdict and the proof behind it |
| Diagnose | A symptom with "don't fix", "just report", "find out why", "is this a regression" | The cause, and a failing check as a patch |
| Design | "how should we", "plan an approach", "what's the best way, don't build it" | A plan |

Design is a plan for how to change the system, kept in `specs/`. Use it only when the request asks for the plan itself. A request that asks for the outcome and leaves the what to you ("improve onboarding conversion, figure out what to build") is Build, Full by rule 1: its spec step works out what to build, and the run goes on to build it. A document that is itself the deliverable (an SOP, a runbook, a written proposal for a client) is Build, sized by rule 5.

## approve-triage (Gate 0)

Outside triage-only mode, every run stops here once and asks with `AskUserQuestion`. Show the four fields, a reason for each, and the routing file loaded, in the table from "How a gate looks" in [SKILL.md](SKILL.md). When `alternative` is set, show both tracks with reasons, the likelier one first and marked `(Recommended)`.

- **Options.** Offer the triage as the first option, then the nearest other triages to pick from (for example the next tier up, or the alternative track). The "Other" option lets the user type their own.
- **A triage the user already stated counts as confirmed.** When the request names the track and, for Build, the tier ("Build, Standard: add X"), do not ask again. Say in one line that you are using the stated triage. A stated Check run with the Proof mode skips Gate 0 only when the request also lists the claims to test as a numbered list. Those stated claims count as approved. Otherwise it stops at Gate 0 to show its claims (see "Proof scope"), because the claims were never stated.
- **A stated triage that breaks a rule is not confirmed.** Check a stated triage against the rules in this file before using it. If it breaks one, for example "Build, Fix" on a reported symptom, which rule 6 floors at Standard with diagnose on, Gate 0 asks. Show the stated triage and the corrected one, with the rule that changed it, and recommend the corrected one.
- **The ticket question when Gate 0 is skipped.** The ticket create-or-pick choice (Step 3 in SKILL.md) goes in the Gate 0 question. When Gate 0 is skipped, it goes in the first gate the run reaches: approve-diff, approve-plan or approve-action. A Check run asks no ticket question: it makes no ticket writes, and only reads a ticket the request names.
- **Fix merges Gate 0 into approve-diff.** On a Fix the triage line is a statement, not a question. The edit is made, and the one stop, approve-diff, shows the triage, a one-line plan, and the diff together. If the user says the triage was wrong, discard the edit and re-triage. Fix still asks exactly once.
- **Proof scope.** On a Check run with the Proof mode, Gate 0 also shows the numbered claims to be tested. There is no separate scope gate. When the request listed the claims and Gate 0 was skipped, the listed claims are the ones tested.

### Correction log

When the user picks a triage other than the one proposed, append one JSON line to `triage-corrections.jsonl` in the data folder (from Resolved settings in SKILL.md), creating the file if needed:

```
{"date": "<YYYY-MM-DD>", "task": "<the request, one line>", "proposed": {<the four fields>}, "chosen": {<the four fields>}, "reason": "<what the user said, if anything>"}
```

Never put secrets or customer data in it. Close-out mentions a new entry in one line, so it can be reviewed and added to the triage eval suite in `evals/triage/` under the plugin folder (from Resolved settings in SKILL.md).

## Exits between tracks

Each track ends at its own boundary. These are the only defined crossings:

| From | When | Then |
|---|---|---|
| Build, diagnose step | The diagnosis finds no bug: it works as intended, the data is bad, or it was user error | The run ends as a Check report. No Plan gate |
| Build or Ops, diagnose step | The bug cannot be reproduced or evidenced | Stop and report what was tried and what is needed to reproduce it |
| Check | The report finds work to do, and the request did not say not to fix | Build starts at its Plan gate, with the tier proposed and confirmed there. Nothing is edited before that stop, on any tier, Fix included |
| Check, Design only | The plan is written | The run ends at its report. Build starts only when the user asks |
| Check | A step would cause a live side effect (an email, a payment, a webhook) | That step re-routes to Ops behind approve-action. Prefer local or mocked endpoints first |
| Ops | The run uncovers a bug in code | Report it and stop. The fix is a new Build run |
| Build | The change would need someone emailed or a live record changed | Report it at close-out. The action is a new Ops run |

"Work to do" means a defect found by Review, Proof or Diagnose. A Design plan is not work to do: it is the deliverable, so a Design run ends at its report.

A Check report, including one a Build run ends as, is a file under `specs/` plus a summary in chat. Posting it as a PR comment is opt-in (the user asked for it, or picks it at close-out), and it always goes behind approve-action showing the exact comment text, per [check-tier.md](check-tier.md).

## Routing examples

| Request | Track | Tier | Diagnose | Modes |
|---|---|---|---|---|
| "Fix the typo on the pricing page" | Build | Fix | no | none |
| "Exports hang, fix it" | Build | Standard | yes | none |
| "The null check in ExportService is missing, add it" | Build | Fix | no, cause given | none |
| "Add SSO across web and API" | Build | Full | no | none |
| "Build a booking system: customer widget, owner dashboard, payments, weekly reports" | Build | Project | no | none |
| "Next story on the booking project" | Build | the story's tier | no | none |
| "Refactor the auth service, change nothing" | Build | Standard | no | none |
| "Why do exports hang? Don't fix" | Check | none | none | Diagnose |
| "Review and prove PR #42" | Check | none | none | Review, Proof |
| "How should we add SSO?" | Check | none | none | Design |
| "Emails stopped sending" | Ops | none | yes | none |

## After editing triage

Run the cases in `evals/triage/` under the plugin folder (from Resolved settings in SKILL.md) with `claude plugin eval`.
