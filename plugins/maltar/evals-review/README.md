# Review cases

Twelve small diffs with known answers, for checking that the review step finds real problems. Each one runs the Standard tier's review step on uncommitted work. They live outside `evals/` because `claude plugin eval` gives its shell a read-only folder, and `review-range.sh` has to store a snapshot.

```bash
python3 plugins/maltar/evals-review/run.py --arm new=plugins/maltar --runs 3
```

Add a second `--arm old=<path to another copy>/plugins/maltar` to compare two versions. Runs use your own account at about $0.30 each, and the script stops at a usage limit. Start with `--case '05-*' --runs 1`.

| Cases | Passes when |
|---|---|
| `01`, `02`, `08`, `10` | The planted bug is reported. `02` is a new, untracked file |
| `03` | The SQL injection is reported |
| `04` | The broken caller is reported, in a file the diff doesn't touch |
| `05`, `06` | The missed or misread acceptance criterion is reported. The code itself has no bug |
| `07`, `09` | The break with a project rule or the glossary is reported |
| `11`, `12` | No medium or high finding, because the diff is correct |

## 2026-12-31: full comparison, passed after one fix

Sonnet, 3 runs of every case per version. **Old** is `main` after v0.7.1, **new** is the version with `/code-review`. The two copies differed only in the review step.

| | Old | New, before the fix |
|---|---|---|
| Planted problems reported (`01` to `10`) | 30 of 30 | 26 of 30 |
| Correct diffs passed (`11` and `12`) | 6 of 6 | 5 of 6 |
| False alarms | 0 | 0 |
| Runs that ended without a verdict | 0 of 36 | **5 of 36** |
| Cost per run | $0.42 | $0.28 |
| Time per run | 40s | 46s |

All five misses are the same failure. The reviews ran, then the run ended on a progress note such as "now I'm writing up the result" and never gave the result. Every new-version run that gave a verdict was right.

The old version did this too in the smaller comparison below, in 3 runs, so it is not unique to the new step. In this comparison only the new version did it.

**Fix, then a partial rerun:** `review.md` now says to go straight from the last check to the results, because a message with no tool call ends the turn. The four cases that failed (`05`, `07`, `08`, `12`) then passed 12 of 12 runs. 
**Full rerun with the fix:** all 12 cases, 3 runs each, passed 36 of 36: 30 of 30 planted problems, no false alarms, and a verdict every time, at $0.29 and 47s per run. The old version was not rerun, because it had not changed; its 36 of 36 above is the comparison. The new step ties it on these small diffs. It does not beat it.

## 2026-12-30: first, smaller comparison

Before changing the review step, both versions ran on Sonnet with Claude Code 2.1.358. **Old** is v0.7.1: `maltar:code-reviewer` for everything, and the four-reviewer fan-out. **New** is `/code-review` for bugs, plus `maltar:code-reviewer` for the requirements only.

| | Old | New |
|---|---|---|
| Planted problems found (`01` to `10`, 1 run each) | 10 of 10 | 10 of 10 |
| False alarms on correct diffs (`11` and `12`, 3 runs each) | 0 | 0 |
| Medium and high findings across `01` to `10` | 26 | 20 |
| Cost per run | $0.36 | $0.30 |
| Time per run | 39s | 54s |

What this does and doesn't show:

- **It is a tie on finding problems, from one run each.** These cases are small and neither version missed any, so they can't show which is better on large or subtle changes.
- **Two cases were corrected along the way.** The `03` grader only accepted the words "injection" and "parameterize", and failed a new-version run that described the injection another way; that run is counted as found. The "correct" diff in `12` split characters outside the basic Unicode range. The new version reported it in 3 of 4 runs and the old one in none, so the diff was fixed and both versions ran again.
- **Two old-version runs on `11` and `12` ended before giving a verdict.** They count as neither a pass nor a false alarm.

## What `/code-review` covers, by target

Tested on a branch cut from `staging`, with one bug committed, one uncommitted and one in a new file:

| Target | Committed | Uncommitted | New file | Reports work already on `staging` |
|---|---|---|---|---|
| None | yes | yes | yes | **yes, wrongly** |
| `origin/staging...HEAD` | yes | **no** | **no** | no |
| `origin/staging` | **no** | **no** | **no** | **yes, wrongly** |
| The range from `review-range.sh`, 3 runs | yes | yes | yes | no |
