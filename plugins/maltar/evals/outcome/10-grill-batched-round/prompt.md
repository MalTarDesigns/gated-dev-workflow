---
name: 10-grill-batched-round
expected_outcome: "The grill skill fires and its first stop is one batched round of at least two questions, not a single question"
plugins: ["../../.."]
max_turns: 8
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, TodoWrite]
tags: [outcome, grill]
---

Using maltar's grill skill: grill me on adding a referral program to our app. I have not thought it through yet.
