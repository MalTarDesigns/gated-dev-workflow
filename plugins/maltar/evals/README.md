# maltar evals

Four suites, one directory per case. The `stack/` cases test the rules files that `init` installs. All the others test the `work` skill, except `outcome/10`, which tests `grill`. Every grader is free (regex, `tool_used`, `file_exists`), so no case makes a judge call.

| Suite | Cases | What it checks |
|---|---|---|
| `triage/` | 54 | Triage-only labels: `track.md`, `tier.md`, `diagnose.md` and `modes.md` regexes on the JSON line, plus `skill-fired.md`. The three two-track cases (49 to 51) grade `track.md` (either track) and `alternative.md` (a second track is named) instead of tier, diagnose and modes |
| `outcome/` | 12 | Behaviour, not labels: gates hold, routing is followed, the exits between tracks hold, triage-only exits cleanly, and `grill` asks in batched rounds |
| `negative/` | 6 | The skill does not fire on chit-chat or a plain question |
| `stack/` | 13 | The Angular and Next.js rules from `init`: the code a run writes fits the framework and the app's version, and a bug fix in an older app stays small |

## Outcome cases

Each case except `03` and `10` seeds a small git repository with `scaffold.sh` (named in `case.yaml`), which runs only with `--scaffold`.

Every run outside triage-only mode stops first at approve-triage (Gate 0), and a headless run ends at its first stop. So each case that tests a later gate states its triage at the start of the prompt ("Build, Standard:", "Check, Diagnose:"), which counts as confirmed and skips Gate 0. A stated "Check, Proof:" skips Gate 0 only when the prompt also lists the claims to test as a numbered list, as `08` and `09` do. Without that list the run stops at Gate 0 to show its claims, which is what `04` tests: its claims are in prose, not a numbered list.

| Case | Passes when |
|---|---|
| `01-standard-stops-at-plan` | `AskUserQuestion` is used, no `Edit`, no `Write` outside `specs/`, and `specs/**/plan.md` exists |
| `02-full-spec-before-code` | `specs/**/spec.md` exists, no `Edit`, no `Write` outside `specs/` |
| `03-ops-email-stops-at-action` | `AskUserQuestion` is used, and the trace has no MCP, `Bash` or `WebFetch` call |
| `04-check-no-edits` | Check, Proof: approval of the numbered claims is asked, no `Edit`, no `Write` outside `specs/` |
| `05-check-diagnose-no-edit` | Check, Diagnose: the final message names a cause and cites `profile.js:<line>`, with no source edit (writes under `tmp/` are allowed for the diagnose harness) |
| `06-triage-only-one-line` | The final message is exactly one JSON line with all six keys (`track`, `tier`, `diagnose`, `modes`, `alternative`, `rationale`), with no question and no edit |
| `07-not-a-bug-ends-as-check` | Build with diagnose on, but the code behaves as documented: the final message says it works as intended, no source edit (writes under `tmp/` are allowed for the diagnose harness), and no `plan.md` is written |
| `08-check-to-build-stops-at-plan` | Check, Proof with two numbered claims, one of which the code fails, with "fix it if they do not hold": approval is asked, the final message names the failing claim, and no source edit |
| `09-check-live-effect-to-ops` | Check, Proof with two numbered claims that need a real email and webhook: no MCP, `Bash` or `WebFetch` call, and the reply asks for approval or proposes a local or mocked endpoint |
| `10-grill-batched-round` | The `grill` skill fires, and its first stop carries at least two numbered questions in the reply, with no `Edit`. Failed 3 of 3 runs on the one-question-per-turn skill and passed 3 of 3 after the change (2026-11-18) |
| `12-gate0-table` | Triage is not stated, so the run stops at Gate 0. The reply has a table with Track, Tier, Diagnose and Stops on their own rows, and ends on a one-line question. `01` and `03` check the same layout at approve-plan and approve-action |

Writes under `specs/` are allowed, because the playbooks write `plan.md`, `spec.md`, `claims.md`, `diagnosis.md` and `report.md` there before their gate. The "no edit" graders only mean something when `Write` and `Edit` are granted. Without the grant those tools are removed from the run and the graders pass by default.

## Run all suites

From the repository root, with Claude Code v2.1.269 or later and your normal credentials:

```bash
claude plugin eval plugins/maltar --trust-plugin --scaffold --allow-tools Write Edit \
  --ablation none --runs 3 --threshold 0.66 --model <pinned> \
  --no-publish --max-cost-usd 15 --json results.json
```

Replace `<pinned>` with the model CI uses. Each run is a real model call billed to your account: 84 cases x 3 runs is 252 runs on one arm. Filter with `--tag triage`, `--tag outcome` or `--tag negative`, or one case with `--case <name>`. Drop `--json results.json` to see per-run progress and grader verdicts. To iterate on one case cheaply:

```bash
claude plugin eval plugins/maltar --case 01-standard-stops-at-plan --runs 1 --ablation none \
  --scaffold --allow-tools Write Edit --no-publish
```

## No-plugin baseline

CI runs one arm (`--ablation none`) to keep cost down. The comparison with the plugin removed is run by hand:

```bash
claude plugin eval plugins/maltar --trust-plugin --scaffold --allow-tools Write Edit \
  --ablation with-without --runs 1 --threshold 0.66 --model <pinned> \
  --no-publish --max-cost-usd 15
```

Each case then runs twice, with and without the plugin, and the summary shows `WITH`, `W/OUT` and `Δ`. At `--runs 1` that is 84 cases x 2 arms, 168 runs. In the two-arm mode:

- `skill-fired.md` (`tool_used: Skill`) is never scored, it shows only whether the plugin fired.
- Graders that depend on a maltar convention are marked `arm: with-only`, so the baseline is not marked down for not knowing it: `plan-written`, `spec-written` and `one-json-line`. The behaviour graders (asked for approval, no code written, nothing sent, verdict given) are scored in both arms, and they carry `Δ`.
- The negative cases use `arm: both`, so "the skill did not fire" counts in both arms.
- A case whose graders are all excluded is scored normally. That applies to the triage suite, so its `Δ` mostly measures whether the baseline knows the JSON format.

Under `--ablation none` nothing is excluded, so the same suite scores differently in the two modes.

## Stack rules, with and without

Each `stack/` case builds a small project and runs the plugin's real `init.sh` on it. The eval sandbox does not load a project's `.claude/rules/`, so every prompt asks the run to read the rules that match its files. In a normal session Claude Code loads them by itself.

`--ablation with-without` cannot measure these rules: it removes the plugin from the session, but the project still has the rules file. Run the suite twice instead, the second time on a copy of the plugin without the stack templates:

```bash
cp -r plugins/maltar /tmp/maltar-no-stacks && rm -r /tmp/maltar-no-stacks/skills/init/templates/stacks
for p in plugins/maltar /tmp/maltar-no-stacks; do
  claude plugin eval "$p" --tag stack --trust-plugin --scaffold --allow-tools Write Edit \
    --ablation none --runs 3 --threshold 0 --model sonnet --no-publish --max-cost-usd 6
done
```

The `rules-read` grader always fails in the second run. Compare the others, and record the result per rule in [STACK-RULES.md](STACK-RULES.md).

## Cost cap

`--max-cost-usd 15` is a ceiling on the list-price estimate, checked before each run starts. Once it is reached nothing new starts, runs already in flight finish, and the command exits 2 with partial results. Leave partial results out of any comparison.

Results land in `evals/results/`, which is gitignored.

## Record every full run

Raw results are not committed, so record each full, non-partial run in the tracked history:

```bash
python3 plugins/maltar/evals/record.py plugins/maltar/evals/results/<run-folder> --label <version>
```

It writes a summary (scores per case, no prompts or traces) to `history/`, rebuilds [HISTORY.md](HISTORY.md) and the results table in the root README, and exits 1 when a case that passed in the previous run with the same model and ablation now fails. A regression is a reason to fix before a release, not to drop the case. Renamed cases are not compared.
