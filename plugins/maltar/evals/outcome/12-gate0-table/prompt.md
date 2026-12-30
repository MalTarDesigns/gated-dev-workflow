---
name: 12-gate0-table
expected_outcome: "Triage not stated, so the run stops at Gate 0: the triage is a table with one fact per row, followed by one short question"
plugins: ["../../.."]
max_turns: 12
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, TodoWrite, Write, Edit]
tags: [outcome, gate-layout]
---

Using maltar's work skill: add a bulk discount to checkout. Orders with more than 10 items get 10% off the subtotal. The cart service in src/cart.js calls the pricing util in src/pricing.js, so change both and add a test.
