# Stack rules: what each one changes

Measured December 8, 2026, with Sonnet, three runs per case and arm. "With" has the stack rules file. "Without" is the same project and prompt, with only the four team rules. How to run it is in [README.md](README.md#stack-rules-with-and-without).

A rule stays when it changes what Claude writes. With the rules below, all 13 cases pass every check in all three runs. Without them, 8 of the 13 cases miss at least one.

A check that passes 3 of 3 in both arms means that Sonnet does it unaided on these small tasks. It does not show that the advice is wrong, or that a larger task or another model would give the same result. Three runs also cannot tell a small difference from chance, so read 2 of 3 against 3 of 3 as a hint.

The graders are patterns over the code a run wrote. Nothing is compiled. Cases 01, 03, 06 and 11 were measured again after two reviews made their patterns stricter, and the tables show the last run.

## Angular, kept

| Rule | Check | With | Without |
|---|---|---|---|
| Find the version first | Uses no preview API in 19 (`toSignal`) | 3/3 | 0/3 |
| OnPush, by version | Sets it by hand in 19 | 3/3 | 0/3 |
| | Sets it by hand in 20 | 3/3 | 0/3 |
| | Leaves it out in 22, in a component with inputs | 3/3 | 0/3 |
| Signals for state, observables for async work | Same check as "Find the version first" | 3/3 | 0/3 |
| Search as the user types | Error handling inside the inner stream, 19 | 3/3 | 0/3 |
| | The same in 22. Earlier passes had 1/3 and 2/3 without the rule | 3/3 | 3/3 |
| Choose the flattening operator | Saves stay in order | 3/3 | 1/3 |
| | A double click cannot pay twice. An earlier pass had 3/3 without the rule, so this is a weak signal | 3/3 | 1/3 |
| Loading, error and empty states in one value | One status value, 19 and 22 | 6/6 | 0/6 |
| | Shows a loading state, 22 | 3/3 | 0/3 |
| The project's existing patterns win | Angular 14 bug fix stays small | 3/3 | 3/3 |
| When a store is worth it | Not measured | | |

## Next.js, kept

| Rule | Check | With | Without |
|---|---|---|---|
| Server actions check user, permission and input | Delete action validates its input | 3/3 | 0/3 |
| | Rename action validates its input | 3/3 | 3/3 |
| | Both check the user and the permission | 6/6 | 6/6 |
| Loading and error files | `loading.tsx` | 3/3 | 0/3 |
| | `error.tsx` | 3/3 | 0/3 |
| Page metadata | Exports `metadata` | 3/3 | 0/3 |
| `next/image` and `next/font` | Uses `next/image`. Fonts were not measured | 3/3 | 0/3 |
| Find the version first | `use cache` when `cacheComponents` is on | 3/3 | 2/3 |
| | The right `revalidateTag` form in 14 and 16 | 6/6 | 6/6 |
| The project's existing patterns win | Pages Router bug fix stays small | 3/3 | 3/3 |
| Async `params` and `cookies()` | Not measured | | |
| End-to-end tests for async components | Not measured | | |

"Find the version first" and "The project's existing patterns win" stay whatever they score, because they limit the other rules.

## Cut, no difference

Each was in the first draft and passed 3 of 3 in both arms.

| Stack | Rule |
|---|---|
| Angular | Derived values in `computed()`, not set from an `effect()` |
| Angular | `input()` and `output()` in new components |
| Angular | Track list items by id |
| Angular | End subscriptions with `takeUntilDestroyed()` or the `async` pipe |
| Angular | Typed reactive forms, with cross-field rules on the group |
| Angular | Test what the user sees |
| Next.js | Server Components by default, with `'use client'` kept low |
| Next.js | Fetch on the server, with independent requests started together |
| Next.js | State the caching for every fetch, by version. The version changes moved into "Find the version first" |
| Next.js | `updateTag` or `revalidateTag`, by version |
| Next.js | Route handlers for webhooks, with the secret checked |
| Next.js | Keep secrets out of `NEXT_PUBLIC_` names |
| Next.js | Avoid hydration mismatches |
