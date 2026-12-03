---
name: tdd
description: Build a change test-first, one failing test and one minimal fix at a time, and keep the red output as proof. Use when a bug has a reproducible failure, a feature has clear testable behavior, `maltar:work` runs a task test-first, or the user asks for TDD, "red-green-refactor", "test-first", or "write the test first".
---

# Test-first

Every cycle: one failing test, the least code that makes it pass, then tidy up while green. The failing run is evidence. Keep it, because `maltar:pr-proof` needs it.

## 1. Pick the test points

Before any test, write down where the tests will touch the code. A test point is a public entry a caller already uses, or will use: an exported function, an HTTP route, a CLI command, a component's props and rendered output. List each one with the behavior it pins down.

- Under `maltar:work`, the list goes in the plan and is approved at the plan gate. Don't ask again.
- Run on its own, show the list and get one yes before writing tests.
- Prefer one test point high in the stack to several low ones. Every test point is an interface you promise to keep.
- When the diagnose step ran, its failing check is the first test. Don't write a second test for the same bug.

Name tests after the behavior, in the project's own words: `rejects a coupon past its expiry date`, not `test validateCoupon branch 3`.

## 2. Loop

Repeat for each behavior on the list, one at a time:

1. **Red.** Write one test. Run it with `maltar:run-tests`, scoped to that file. It must fail, and fail for the reason you expect: a wrong value or a missing behavior, not an import error or a typo. A test that passes at once proves nothing. Fix the test, or drop it as already covered.
2. **Green.** Write the smallest change that passes it. Don't add code for the next test.
3. **Tidy.** With everything green, clean up what this cycle added: names, duplication, a helper that wants to move. Run the tests after each step. Never restructure while a test is red.

Write the next test only after the current one is green. Writing all the tests up front locks in guesses about an interface you haven't built yet.

Keep tidying to this cycle's code. A wider restructure is a separate task, and the reviewer agent can flag it.

## 3. Hand off

Report:

- The command, and the red output of the first failing run. For a bug fix this is the "before" that `pr-proof` posts.
- The same command passing.
- The full suite result. A test you skipped or deleted is a finding, so name it and say why.

## A test is worth keeping when

- It goes through the test point, not around it. Read results back the way a caller would, not by querying the database or reading private fields.
- It survives a rewrite of the internals. If renaming a private helper breaks it, it was testing the helper.
- Its expected value comes from outside the code: a worked example, the spec, a known-good literal. `expect(total(items)).toBe(items.reduce(...))` repeats the code and can't disagree with it.
- It fails for one reason, and its name tells you which.

For mocks, interface shape and examples, see [test-design.md](${CLAUDE_SKILL_DIR}/test-design.md). Read it when a test needs a fake, or when the code is hard to reach from a test point.
