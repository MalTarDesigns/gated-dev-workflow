# Parallel review

A heavier review for changes where one reviewer pass is not enough. Several reviewers each look at the same diff through one lens, then every finding is checked before it reaches the report.

## When to fan out

Use this instead of a single `maltar:code-reviewer` pass when any of these holds:

- the diff is large, or spans several subsystems or services
- it touches auth, permissions, payments, secrets, or user data
- it changes a shared file or a public interface other code depends on
- a single review already came back clean on a change that still feels risky

For a small, local change, one reviewer is the right cost. Fanning out a one-file fix spends four agents to find what one would have found.

## Step 1: Build one brief

Every reviewer gets the same context, so their findings can be compared. Gather it once:

- the base and head refs, spelled out (`origin/<base>` and the branch), and the diff between them
- what the change is for: the plan, spec acceptance criteria, PR body, or ticket, quoted rather than linked
- the project's own rules: its `CLAUDE.md` and any `.claude/rules/` files that apply to the changed paths
- the return format: each finding as `file:line`, severity (high, medium, low), one sentence on the problem, and one on why it is a problem, capped at about 15 lines; anything longer goes to a file and comes back as a path

Tell each reviewer to `git fetch` first and to report the commit it read. Tell it to report everything it finds in its lens. The cap limits how findings are written up, not how hard the reviewer looks.

## Step 2: Launch one reviewer per dimension, together

Start all four in a single message so they run at the same time. Each is a `maltar:code-reviewer` agent with the shared brief plus one lens:

| Dimension | The reviewer asks |
|---|---|
| **Correctness** | Does the code do what it claims? Logic errors, wrong conditions, off-by-one, unhandled errors and edge cases, race conditions, resource leaks |
| **Security** | Can it be abused? Injection, missing auth or permission checks, secrets in code or logs, unsafe input handling, data exposed to the wrong user |
| **Regressions** | What else does this change break? Callers of changed functions, changed defaults, removed behavior, migrations, config, and tests that no longer test what they did |
| **Requirement gaps** | Does it do everything that was asked? Each acceptance criterion or stated goal, checked against the diff, plus anything done that was not asked for |

Each reviewer stays inside its lens. Overlap is fine; the next step handles it.

## Step 3: Merge and verify

Reviewer output is a list of claims, not facts. Before anything goes in the report:

1. **Dedupe.** Merge findings that point at the same `file:line` and the same problem. Keep the clearest wording and the highest severity, and note which dimensions raised it.
2. **Verify each one.** Open the cited code at the commit the reviewer read and confirm the problem is real. For anything that turns on runtime behavior, prove it with a command, a test, or a trace. Do this yourself for a short list, or hand the list to one fresh reviewer that did not write any of the findings, for a long one.
3. **Sort what is left.** A finding is *confirmed* when you saw it hold, *rejected* when the code shows it does not hold (say why in one line), and *unproven* when you could not settle it either way. Do not quietly drop an unproven finding.

Do not filter by confidence before this step. A finding that sounds unlikely is checked like any other; the check decides, not the tone.

## Step 4: Report

Write the result to `specs/<slug>/review.md`:

- confirmed findings, highest severity first, each with `file:line`, the problem, the evidence, and the fix direction
- unproven findings, each with what would settle it
- rejected findings, one line each with the reason, so the same claim is not raised again

The reply carries the counts and the path, plus one line per high-severity confirmed finding. Confirmed correctness, security, and requirement-gap findings send the run back to implement, under the tier's retry cap. Regressions are fixed the same way. Low-severity items can be deferred, and the report says which ones were.
