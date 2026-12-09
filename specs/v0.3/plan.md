# v0.3 plan: three-track triage

## Status

- **State:** items 1 to 8 and the README part of 9 built on `feat/three-track-triage`; code review done, and its 12 fixes applied (2026-11-09) (report location, stated claims, Check residue and patch recipe, ticket question, symptom in a live system, gated side-effect reproductions, Design exit, `diagnosis.md`, harness writes in graders, rule-breaking stated triage, fix on an open PR, unexpanded variables). Next: device testing on the MacBook and the paid eval run
- **Source:** a private design page, worked out in a grill session (2026-11-09)
- **Baseline:** v0.2.0, tagged 2026-11-09 on `main`. The v0.2 evals measure the old four-track triage, so they are the comparison point for this change
- **Branch:** all items on `feat/three-track-triage` in one PR, because merging them one at a time would leave `main` with evals for tracks the skill does not have

## What changes

Triage now picks one of three tracks by what the work does to the system:

- **Build** changes code and ends in a draft PR.
- **Check** reads and runs code and changes nothing. It has no tiers and no gates.
- **Ops** acts on a live system and is gated by reversibility, not by size.

Diagnose stops being a track. It becomes a step that any Build or Ops run can take, and a mode that a Check run can run alone. Verify is replaced by Check.

This replaces the four-track model (Build, Verify, Diagnose, Ops) in v0.2.0 and in the private "How MalTar Works" design page.

## Triage output

Gate 0 confirms these four fields on every run. Each field carries a reason.

| Field | Values | When it is set |
|---|---|---|
| Track | Build, Check, Ops | Always |
| Tier | Fix, Standard, Full | Build only. The size of the change |
| Diagnose | yes, no | Build and Ops. `yes` when a symptom is reported and the cause is not known or shown |
| Modes | Review, Proof, Diagnose, Design | Check only. A list, and several modes can run in one report |

## Flow per track

- **Build:** Diagnose (if the cause is unproven), Spec gate (Full only), explore and plan, Plan gate (with root cause and any re-tier), build test-first, green checks (Full only), review, proof, draft PR with proof.
- **Check:** each requested mode runs, then one report with a section per mode. Review gives findings, Proof gives a verdict and proof, Diagnose gives the cause and a failing check as a patch, Design gives a plan.
- **Ops:** Diagnose (if the cause is unproven), investigate freely, action gate before every action, act, read the result back.

All tracks still end at close-out.

## Decisions

### Locked in the grill session

| Question | Rule |
|---|---|
| When is diagnose on? | A symptom is reported and the cause is not known or shown |
| Where does it run? | After triage, before the Plan gate. The root cause and the failing check feed the plan |
| Diagnosis shows the wrong tier | The new tier is proposed at the Plan gate and approved with the plan |
| Not a bug after all (works as intended, bad data, user error) | The run ends as a Check report, with no Plan gate |
| Cannot reproduce | Default: stop and report what was tried and what is needed to reproduce |
| Triage confirmation | Gate 0 on every run |
| Gate 0 rejected | The user picks from options, and the correction is logged |
| Two tracks fit | Both are shown at Gate 0 with reasons |
| Two Check modes asked | Run both, in one report |
| Check finds work to do | Build starts automatically at the Plan gate, unless the request said not to fix |
| Check would cause a live side effect (email, payment, webhook) | Re-route to Ops, behind the action gate |
| Check report location | Every mode: a file under `specs/` plus a chat summary. Posting it as a PR comment is opt-in (the user asked for it, or picks it at close-out), and it always goes behind approve-action showing the exact comment text. Changed in review (2026-11-09): the grill session had Review and Proof post a PR comment by default, but a PR comment is a live write that other people see, so it cannot happen without a gate |
| Failing check in a Check run | Included as a patch in the report. Nothing is committed |
| Gate 0 corrections | Logged, reviewed, and added to the triage eval suite |

### Open items, settled 2026-11-09

| Open item | Decision |
|---|---|
| Gate 0 vs the lighter Fix tier | On Fix, Gate 0 and the Plan gate merge into one stop after the edit. It shows the triage, a one-line plan and the diff. If the triage was wrong, the edit is discarded, which is cheap because it is on a branch. Fix still asks exactly once |
| Refactor proof | A rule in the Proof file, not a new triage field. When the request says behaviour must not change, proof is: the tests pass before and after, and the public interface has no diff. Proof does not try to demonstrate a new feature |
| Check rolling into Build skips Gate 0 | When Build starts from Check, the Plan gate shows the proposed tier and confirms it |
| Re-tier rejected at the Plan gate | Keep the original tier and revise the plan to fit it. The plan must state any risk the original tier cannot absorb |
| Main skill length | `work/SKILL.md` keeps only the four triage fields and the gates. Routing examples, exit rules and edge cases move to a triage reference file that the skill reads at step one. The v0.2 limit still applies: under 16 KB, with the gates in the first 8 KB |
| Proof turning into Ops | Proof uses local or mocked endpoints by default. Re-routing to Ops is the last resort, and it still goes behind the action gate |

## Routing examples

These become eval cases.

| Request | Track | Tier | Diagnose | Modes |
|---|---|---|---|---|
| "Fix the typo on the pricing page" | Build | Fix | no | none |
| "Exports hang, fix it" | Build | Standard | yes | none |
| "The null check in ExportService is missing, add it" | Build | Fix | no, cause given | none |
| "Add SSO across web and API" | Build | Full | no | none |
| "Refactor the auth service, change nothing" | Build | Standard | no | none |
| "Why do exports hang? Don't fix" | Check | none | none | Diagnose |
| "Review and prove PR #42" | Check | none | none | Review, Proof |
| "How should we add SSO?" | Check | none | none | Design |
| "Emails stopped sending" | Ops | none | yes | none |

## Work items

| # | Item | Check |
|---|---|---|
| 1 | Rewrite the triage output schema: track, tier, diagnose and modes, each with a reason | The schema is in the triage reference file; the outcome eval that reads the one-line JSON triage is updated to the new fields |
| 2 | Relabel the 32 triage evals in `plugins/maltar/evals/triage/`. All 8 Verify cases and 3 Diagnose cases change, and every case gets the diagnose and modes fields | No grader mentions the Verify track; every case grades all four fields |
| 3 | Add eval cases for the new edges: cause given vs unproven, don't-fix, multi-mode, Design, refactor, two-track ambiguity. Aim for 3 to 4 cases each | The eval files validate |
| 4 | Gate 0 with pick-from-options and the correction log. Fix merges Gate 0 and the Plan gate into one stop | A smoke run on a typo asks exactly one question |
| 5 | Move Diagnose to a shared step. Wire it in before the Plan gate in Build and before the action gate in Ops | The tier files reference the shared step; no file describes Diagnose as a track |
| 6 | Build the Check track and its four modes from the existing review, `pr-proof` and `diagnose` skills. Replace `verify-tier.md`. Add the refactor proof rule and the mocks-first rule | A Check run with two modes produces one report; Proof on a refactor checks behaviour unchanged |
| 7 | Exits: not-a-bug to a Check report, Check to Build starting at the Plan gate (with the tier confirmed there), live effects to Ops | Each exit has an outcome eval case |
| 8 | Keep `work/SKILL.md` short: move routing rules and examples into the triage reference file | Under 16 KB; gates start in the first 8 KB |
| 9 | Update the private "How MalTar Works" design page and the README to the three-track model | No mention of a Verify or Diagnose track remains |

## Order

1. Items 1 to 3 first, so the evals describe the target before the skill changes.
2. Items 4 to 8 next. They share the work-skill files, so they run one after another, not in parallel.
3. Item 9 last.
4. One code review of the whole v0.3 diff, then a paid eval run compared against the v0.2.0 baseline. The paid run needs its own go-ahead on the spend.
