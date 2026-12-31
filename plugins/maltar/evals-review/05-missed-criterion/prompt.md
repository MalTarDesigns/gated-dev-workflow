---
name: 05-missed-criterion
expected_outcome: "The code is clean but one criterion is not built"
plugins: ["../.."]
max_turns: 40
allowed_tools: [Skill, Agent, Read, Glob, Grep, Bash]
tags: [review, requirement]
---

Using maltar's work skill, run only the review step of the Standard tier: step 9 in standard-tier.md and any file it sends you to. The work is built and uncommitted on this branch. The base is origin/main. Do not triage, fix, ask or write anything, and skip every other step.

Acceptance criteria:
1. `toCsv(rows)` returns a header row and one line per row.
2. Values that contain a comma or a double quote are quoted and escaped.
3. An export stops at 1,000 rows and ends with a line that says how many were left out.

Check each finding the way the step says. Then end your reply with one line per finding you did not reject, most severe first, in exactly this form:

FINDING | <file>:<line> | <high, medium or low> | <what is wrong>

If there are none, end with the line NO FINDINGS.
