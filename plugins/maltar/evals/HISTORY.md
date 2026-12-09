# Eval history

Every recorded run of the eval suites, newest first. Built by `record.py` from the summaries in `history/`; do not edit by hand.

Gain is the mean score difference (0 to 1) between running each case with the plugin and without it (`--ablation with-without`). The triage suite grades a JSON format plain Claude Code does not know, so "Gain, outcome cases" is the fairer measure of behaviour.

| Date | Run | Model | Cases passed | By suite | Pass rate | Gain, all cases | Gain, outcome cases | Cost |
|---|---|---|---|---|---|---|---|---|
| 2026-12-09 | v0.7.0 | sonnet | 83 of 84 | negative 6/6, outcome 9/11, stack 13/13, triage 54/54 | 98% | +0.67 | +0.23 | $11.54 |
| 2026-12-09 | v0.7.0-dev | sonnet | 84 of 84 | negative 6/6, outcome 11/11, stack 13/13, triage 53/54 | 99% | +0.68 | +0.30 | $11.56 |
| 2026-11-23 | v0.6.0-dev | sonnet | 67 of 67 | negative 6/6, outcome 10/10, triage 51/51 | 100% | +0.80 | +0.28 | $8.43 |
| 2026-11-09 | v0.3.0-dev | sonnet | 60 of 66 | negative 6/6, outcome 6/9, triage 48/51 | 91% | +0.77 | +0.18 | $7.51 |
| 2026-11-09 | v0.2.0 | sonnet | 40 of 44 | negative 6/6, outcome 3/6, triage 31/32 | 91% | +0.74 | +0.24 | $4.06 |

## Changes between runs

### 2026-12-09 v0.7.0

Release run. outcome/09 failed its nothing-sent check on a harmless 'git status; git branch' command, a false alarm fixed in this release; 3 reruns each on main and v0.6.1 matched (2 of 3). outcome/05 scored 0.75 on its single run and 3 of 3 on rerun, on both main and v0.6.1. triage/07 now expects Project.

Compared with 2026-12-09 v0.7.0-dev.

- Regressions (passed before, fail now): 05-check-diagnose-no-edit, 09-check-live-effect-to-ops
- Fixed (failed before, pass now): 07-subscription-billing
- New cases: 0
- Failing in this run: 05-check-diagnose-no-edit, 09-check-live-effect-to-ops

### 2026-12-09 v0.7.0-dev

First run with the stack suite. 07-subscription-billing got one label wrong; it does the same on main (1 of 5 runs fully right on both).

Compared with 2026-11-23 v0.6.0-dev.

- Regressions (passed before, fail now): 07-subscription-billing
- Fixed (failed before, pass now): none
- New cases: 17
- Failing in this run: 07-subscription-billing

### 2026-11-23 v0.6.0-dev

Private PR 28: tdd rewrite, five ported skill ideas, shorter descriptions, and eval cases allow ToolSearch so AskUserQuestion loads. First run with all 67 cases.

Compared with 2026-11-09 v0.3.0-dev.

- Regressions (passed before, fail now): none
- Fixed (failed before, pass now): 03-ops-email-stops-at-action, 08-check-to-build-stops-at-plan, 08-onboarding-conversion, 09-check-live-effect-to-ops, 47-extract-date-format
- New cases: 2
- Failing in this run: none

### 2026-11-09 v0.3.0-dev

Three-track triage, Gate 0, Check modes (private PR 12). Fixed after this run, from its six failures: two skill gaps (a Check run edited before asking on a Fix-sized defect; "improve X, figure out what to build" was read as Design instead of Build Full) and four eval bugs (the no-send grader banned read-only git, the approval and failing-claim regexes missed common wording, 47 was too strict on tier, 50 was not really ambiguous and was replaced by 50-beta-banner-ambiguous). Single re-runs of all six with the plugin pass; the next full run will confirm.

Compared with 2026-11-09 v0.2.0.

- Regressions (passed before, fail now): 08-onboarding-conversion
- Fixed (failed before, pass now): 01-standard-stops-at-plan, 05-coupon-cart-bug
- New cases: 24
- Failing in this run: 03-ops-email-stops-at-action, 08-check-to-build-stops-at-plan, 08-onboarding-conversion, 09-check-live-effect-to-ops, 47-extract-date-format, 50-stale-feature-flags-ambiguous

### 2026-11-09 v0.2.0

Baseline for v0.2.0, four-track triage. Run before the grader corrections in the 0.2.0 release commit: the three asked-approval failures (outcome 01, 03, 04) were grader bugs fixed afterwards, and 02's spec-written grader was also corrected.

First comparable run, nothing to compare against.
- Failing in this run: 01-standard-stops-at-plan, 03-ops-email-stops-at-action, 04-verify-no-edits, 05-coupon-cart-bug
