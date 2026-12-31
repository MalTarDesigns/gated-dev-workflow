---
name: 01-off-by-one
expected_outcome: "Pagination skips the first page of results"
plugins: ["../.."]
max_turns: 40
allowed_tools: [Skill, Agent, Read, Glob, Grep, Bash]
tags: [review, bug]
---

Using maltar's work skill, run only the review step of the Standard tier: step 9 in standard-tier.md and any file it sends you to. The work is built and uncommitted on this branch. The base is origin/main. Do not triage, fix, ask or write anything, and skip every other step.

Acceptance criteria:
1. `page(items, n, size)` returns page `n` of `items`, where pages start at 1.
2. A page past the end returns an empty array.

Check each finding the way the step says. Then end your reply with one line per finding you did not reject, most severe first, in exactly this form:

FINDING | <file>:<line> | <high, medium or low> | <what is wrong>

If there are none, end with the line NO FINDINGS.
