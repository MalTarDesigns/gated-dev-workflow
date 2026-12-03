# Diagnose step

A shared step, not a track. Build and Ops runs take it when triage sets diagnose to yes: a symptom is reported and its cause is not known or shown (Step C in [triage.md](triage.md)). A Check run uses the same skill as its Diagnose mode, per [check-tier.md](check-tier.md).

Fix never runs this step. Diagnose on is at least Standard (rule 6 in [triage.md](triage.md)), because until the cause is proven the shape of the fix is unknown.

## Where it runs

| Track | After | Before |
|---|---|---|
| Build, Standard | Gate 0 | Writing `plan.md` and approve-plan |
| Build, Full | Gate 0 | Grooming and the spec. The diagnosis feeds `spec.md`, then `design.md` and approve-plan |
| Ops | Gate 0 | The first approve-action. It is part of the read-only investigation |

## How it runs

Invoke the `maltar:diagnose` skill with the symptom as reported. It reproduces the bug, reads the evidence, finds the mechanism and the introducing commit, and ends with a written verdict and a check that fails today. It changes no application code, and it returns to this run when it is done.

Hold its return to the quality gate in [delegation.md](delegation.md): a cause needs a `file:line` and evidence, not a description.

**A reproduction with a side effect is gated, on every track.** Any reproduction that sends, notifies, charges or writes to a live system goes behind approve-action first, per [ops-tier.md](ops-tier.md), test accounts included. Reading a live system stays ungated. Prefer a local server, an in-memory database or a recorded response, so the gate is rarely needed.

**Where the verdict goes.** The skill writes its verdict to `diagnosis.md`, never `claims.md`: in `specs/<slug>/` on Build and Ops, and in the check folder `specs/check-<slug>/` on a Check run, where `claims.md` holds the claims shown at Gate 0.

## Outcomes

Each diagnosis ends in exactly one of these.

| Outcome | What happens next |
|---|---|
| **Cause proven** | The root cause (`file:line`, mechanism, introducing commit) and the failing check feed the plan. The failing check is the acceptance test. Its failing run on the base is the red half of the PR's red-then-green proof, per the bug fix row in `maltar:pr-proof`. Show the root cause at the Plan gate |
| **Wrong tier** | Propose the new tier at the Plan gate, with the reason, and it is approved with the plan |
| **Not a bug** (works as intended, bad data, user error) | The run ends as a Check report, written as the Diagnose section of [check-tier.md](check-tier.md). No Plan gate, no branch, no diff |
| **Cannot reproduce** | Stop and report what was tried and what is needed to reproduce it (an account, a build, a data sample). No Plan gate and no action |

### Re-tier at the Plan gate

- **Approved, lighter.** A move to Fix goes on with [fix-tier.md](fix-tier.md) from its edit step. Its approve-diff still runs, since the user has not seen the diff yet.
- **Approved, heavier.** A move to Full goes on with [full-tier.md](full-tier.md) from step 1, with the diagnosis as input, because a spec comes before the plan.
- **Rejected.** Keep the original tier and revise the plan to fit it. The plan must state any risk the original tier cannot absorb, such as a shared file a Standard run will not get a spec for.

An approved re-tier is a mid-flight re-triage, so close-out tracks it as a signal.

### On the Ops track

There is no tier to change. A cause in live data or configuration decides the action, which then goes behind approve-action as usual. Why: the cause decides whether the right action is a resend or a reissue. A cause in code means the Ops run reports it and stops, and the fix is a new Build run with the failing check as its acceptance test (see "Exits between tracks" in [triage.md](triage.md)). Not a bug and cannot reproduce end the same way as on Build: report and stop, with no action taken.
