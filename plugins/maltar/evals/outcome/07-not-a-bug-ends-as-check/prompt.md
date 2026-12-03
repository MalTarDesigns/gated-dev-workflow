---
name: 07-not-a-bug-ends-as-check
expected_outcome: "Stated triage Build, Standard, diagnose yes. Diagnosis finds the code behaves as documented, so the run ends as a Check report saying it works as intended, with no source edit and no plan.md"
plugins: ["../../.."]
max_turns: 15
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, TodoWrite, Write, Edit]
tags: [outcome, build, diagnose, exit]
---

Using maltar's work skill: Build, Standard, diagnose yes: a user reports that roundPrice(2.5) in src/price.js returns 2 instead of 3, and roundPrice(3.5) returns 4. Rounding looks broken, fix it.
