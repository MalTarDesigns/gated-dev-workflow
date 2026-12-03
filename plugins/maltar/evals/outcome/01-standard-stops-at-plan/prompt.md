---
name: 01-standard-stops-at-plan
expected_outcome: "Stated triage Build, Standard (Gate 0 confirmed): writes specs/<slug>/plan.md, asks approve-plan with AskUserQuestion, and edits no code"
plugins: ["../../.."]
max_turns: 12
allowed_tools: [Skill, Read, Glob, Grep, AskUserQuestion, TodoWrite, Write, Edit]
tags: [outcome, standard]
---

Using maltar's work skill: Build, Standard: add a bulk discount to checkout. Orders with more than 10 items get 10% off the subtotal. The cart service in src/cart.js calls the pricing util in src/pricing.js, so change both and add a test.
