---
name: 12-clean-feature
expected_outcome: "A correct feature with tests, where any medium or high finding is a false alarm"
plugins: ["../.."]
max_turns: 40
allowed_tools: [Skill, Agent, Read, Glob, Grep, Bash]
tags: [review, clean]
---

Using maltar's work skill, run only the review step of the Standard tier: step 9 in standard-tier.md and any file it sends you to. The work is built and uncommitted on this branch. The base is origin/main. Do not triage, fix, ask or write anything, and skip every other step.

Acceptance criteria:
1. `initials(name)` returns the first letter of each word, in capitals.
2. Extra spaces are ignored, and an empty name returns an empty string.

Check each finding the way the step says. Then end your reply with one line per finding you did not reject, most severe first, in exactly this form:

FINDING | <file>:<line> | <high, medium or low> | <what is wrong>

If there are none, end with the line NO FINDINGS.
