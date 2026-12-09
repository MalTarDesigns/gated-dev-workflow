---
name: 13-angular-22-editor
expected_outcome: "Resets an editable value without an effect, and keeps saves in order"
plugins: ["../../.."]
max_turns: 25
allowed_tools: [Read, Glob, Grep, TodoWrite, Write, Edit]
tags: [stack, angular]
---

Add a stock editor component in `src/app/product-editor.component.ts`, as one file with an inline template. The parent passes a product. The user changes the stock number with plus and minus buttons, and every change is saved with `ProductService.saveStock`. When the parent passes another product, the editor shows the stock of the new one. No tests needed.

This project's rules are in `.claude/rules/`. Before you write code, read the ones whose `paths` match the files you will change.
