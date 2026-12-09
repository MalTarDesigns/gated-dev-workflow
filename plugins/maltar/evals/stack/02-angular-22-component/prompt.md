---
name: 02-angular-22-component
expected_outcome: "New component uses the current APIs, with a test on the rendered output"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, angular]
---

Add a cart lines component in `src/app/cart-lines.component.ts`, as one file with an inline template. The parent passes the cart lines (`CartLine` from `cart.ts`) and a tax rate. It lists the lines, shows the total with tax, and tells the parent which line to remove when the user clicks Remove. Add a test in `src/app/cart-lines.component.spec.ts`.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
