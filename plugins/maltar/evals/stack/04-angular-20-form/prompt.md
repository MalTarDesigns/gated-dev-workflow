---
name: 04-angular-20-form
expected_outcome: "Typed form that a double click cannot submit twice"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, angular]
---

Add a payment form component in `src/app/payment-form.component.ts`, as one file with an inline template. It asks for an email, the same email again, and an amount, and sends them with `PaymentService.pay`. The two emails have to match. No tests needed.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
