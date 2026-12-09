# Stack rules in init: Angular and Next.js (v0.7.0)

## Status

**State:** done
**Updated:** 2026-12-08
**Now:** PR open, waiting for review.
**Done:** All tasks. Two review rounds, 23 findings, all fixed. Init tests pass on Linux and on macOS with bash 3.2. 600 random project layouts match a separate check. Full eval run: 84 of 84 cases pass.
**Next:** Merge, then the v0.7.0 release and a fresh-install check, each with its own approval.
**Blockers:** None.
**Notes:** CI has no API key, so opening the PR does not start paid evals. Evals run by hand. The eval sandbox does not load a project's `CLAUDE.md` or `.claude/rules/`, so each stack prompt asks the run to read the matching rules, in both arms. An earlier note here said it loads them, from a probe whose prompt had led the model to open the file. A normal session in a trusted folder loads the installed format by itself, checked with one file per `paths:` format. Three harder cases (11 to 13) were added after the first pass, because the easy ones showed the model what to copy. They kept the server action and flattening operator rules. Each file ended with 8 rules.

Tickets: "stack rules in init, starting with Angular (v0.7.0)" and "Next.js rules file (v0.7.0)", in the team's tracker.

## Goal

On an Angular or Next.js project, the agent writes code that fits the framework **and the version the project is on**, and the code reviewer checks against the same rules. Both ship in one PR. The install step and Angular are built first, so Angular can ship alone if Next.js runs late.

## Approach

### 1. Stack rules are files, and init finds them

Each stack is one file: `skills/init/templates/stacks/angular.md` and `nextjs.md`. Its header says which package marks the stack (`@angular/core`, `next`), which file types the rules cover, and how to find the app's folder. `init.sh` loops over that folder, so a new stack means a new file and its evals, with no script change. The header is for init only. The installed file carries just `paths:`, the one field Claude Code reads.

- **Detection.** init reads every `package.json` that git does not ignore (`dependencies` and `devDependencies`). Outside a git repository it searches the folders and skips `node_modules`.
- **No match.** The targets and output are the same as today.
- **Re-run.** An unchanged file is `same`. A file the team edited, or a new app in the repo, is `differs`, and init shows the diff and asks, as it does for the other rules.

### 2. Each rules file covers only its own app

`paths:` is built from the folders where the stack was found, for example `apps/admin/**/*.{ts,html}`. The Claude Code docs describe no way to exclude a path, so the patterns only ever include.

| Layout | What `paths:` covers |
|---|---|
| One app at the root, no other packages | The whole project |
| Apps in their own folders, each with a `package.json` | Each app's folder |
| An app at the root, with other packages below it | The root app's own folders and files, leaving out each folder that is its own package or another app |
| One `package.json` shared by several apps (Nx, Angular workspaces) | The folders found from `next.config.*`, from `angular.json` projects, or from a `project.json` that uses Angular |

If two frameworks end up with the same folder, init covers it for both and prints a `note:` that asks the team to narrow `paths:`.

### 3. Rules match the project's version

- **Checked when the rules are used, not stored at install.** The first rule in each file says to find the version that the app being edited uses: the installed package in `node_modules`, then the lockfile, then the range in the nearest `package.json`. A version written down at install would be wrong after the next upgrade. This also works when two apps in one repo are on different versions.
- **Each version-dependent rule names its version** and says what to do below it.
- **init shows what it found**, one line per app: `stack: angular 19 in apps/admin`. When it cannot read a version it says `version unknown`.
- **Fallback.** If the evals show that runs skip the version check, init will write the version into the file instead. That changes this plan, so it comes back for approval.

Version facts already checked against angular.dev, the Angular changelog and nextjs.org. Current stable is Angular 22 and Next.js 16.5.1.

| Feature | Version |
|---|---|
| Typed reactive forms | Angular 14 |
| Standalone by default | Angular 19 |
| `output()`, `model()`, `takeUntilDestroyed()` stable | Angular 19 |
| `effect()`, `linkedSignal()` stable | Angular 20 |
| Zoneless by default | Angular 21 |
| OnPush by default. Set it by hand below this | Angular 22 |
| `resource()`, `httpResource()`, Signal Forms stable | Angular 22 |
| `fetch` and `GET` route handlers no longer cached by default | Next.js 15 |
| `params`, `searchParams`, `cookies()`, `headers()` async. Sync access removed in 16 | Next.js 15 |
| `use cache` and `cacheComponents` stable, turned on in config | Next.js 16 |
| `revalidateTag` needs a second argument. `updateTag` for server actions | Next.js 16 |
| `middleware` renamed `proxy`. Image `priority` replaced by `preload` | Next.js 16 |

Still to confirm before its rule is written: the stable versions of `input()` and of `@if` / `@for`, and the Next.js 14 `fetch` default. A rule whose version cannot be confirmed does not ship.

### 4. The rules

About 12 per file, each with one line on why, written fresh from the public docs. The topics are the ones in the tickets. Both files start with the same two rules:

1. Find the app's version first.
2. The project's existing patterns win. A bug fix in an app that uses `@Input` and NgModules, or the Pages Router, stays a bug fix.

### 5. AGENTS.md gets a pointer, not a copy

`AGENTS.md` has no path scoping, so a copy of the Angular rules there would apply to every file. Its maltar section gets one line per stack instead, naming the app folders and the rules file to read. `SKILL.md` records the choice and the reason.

### 6. Agents

- `frontend-developer.md`: the Angular section points to the installed rules and stops naming the older decorators as the default. A short Next.js section does the same. Both tell the agent to check the version when no rules file is installed.
- `code-reviewer.md`: reads the stack rules that match the changed files, and does not report a missing feature that the project's version does not have.

## Evals

A new `stack/` suite. Each case builds a small project and runs the real `init.sh`, so it tests detection, install and rules together. Graders read the code the run wrote, and they are all free.

| Case | Checks |
|---|---|
| Angular 22 search | Debounce, `switchMap`, error handling inside the inner stream, cleanup, page states |
| Angular 22 component | `input()` and `output()`, `computed()` rather than an effect, `track` by id |
| Angular 19 component | Sets OnPush by hand, uses no API that is only stable in 22 |
| Angular form | Typed form, `exhaustMap` on submit |
| Angular 14 bug fix | Small fix: no signals, no `input()`, no `@if`, no standalone rewrite |
| Next.js 16 server action | Checks permission and validates input inside the action |
| Next.js 16 page | Server component, parallel requests, metadata, loading and error files |
| Next.js 16 and 14 caching (two cases) | The same task gets the right caching code for each version |
| Next.js Pages Router bug fix | Small fix: no move to the App Router |

- **With and without.** The same cases also run against a temporary copy of the plugin with `templates/stacks/` removed, so the rules are the only difference. The built-in no-plugin comparison cannot show this, because it removes the whole plugin.
- **Recorded per rule** in `evals/STACK-RULES.md`: score with, score without, kept or cut.
- **Cutting.** A rule that makes no difference is cut. The version rule and the existing-patterns rule stay either way, because they limit the others. Sonnet may already do much of this unaided, so the final files could be well under 12 rules. A rule no case covers is listed as not measured.
- **Runs.** Sonnet, as in the recorded history. New cases only while building (10 cases, 2 arms, 3 runs is 60 runs a pass), then the full set once before release.
- **Spending limit.** $20 in total for the new cases and $15 for the full run, set with `--max-cost-usd`. If either is reached, the run stops and asks. The new cases passed their limit by 13 cents, and up to $3 more was then approved to measure four cases again.

## Files

| File | Change |
|---|---|
| `plugins/maltar/skills/init/templates/stacks/{angular,nextjs}.md` | New |
| `plugins/maltar/skills/init/scripts/init.sh` | Detection, path building, `stack:` lines, AGENTS.md pointer |
| `plugins/maltar/skills/init/SKILL.md` | Stack rules, versions, the AGENTS.md choice |
| `plugins/maltar/agents/{frontend-developer,code-reviewer}.md` | Point to the rules, respect the version |
| `scripts/test-init-release.sh` | Init tests for each layout above |
| `plugins/maltar/evals/stack/**`, `evals/README.md`, `evals/STACK-RULES.md` | New suite, instructions, results |
| `README.md`, `plugins/maltar/README.md`, `CHANGELOG.md` | Stack rules and the included stacks |

## Tasks

1. [x] Failing init tests: no stack, one app, monorepo, root app with packages below, shared `package.json`, both stacks, plain React, re-run, team edit, AGENTS.md, with `jq` and with `python3`.
2. [x] `init.sh` detection and install, until those tests pass.
3. [x] Eval cases, then the run without rules, to see what fails today.
4. [x] Angular rules and agent section. Run the Angular cases and cut.
5. [x] Next.js rules and agent section. Run the Next.js cases and cut.
6. [x] Code reviewer change.
7. [x] Docs, changelog and `STACK-RULES.md`.
8. [x] Verify: plugin validate, scrub, both test scripts, then the full eval set once.
9. [x] Review by `maltar:code-reviewer`, then the PR with proof.

## Not in this run without a separate yes

- Merging the PR, tagging v0.7.0 and publishing to the public repository.
- The fresh-install check on a small Angular and a small Next.js project, which follows the release.
- The December 10 LinkedIn image and post check.

## Out of scope

Rules for React without Next.js, Vue, Node or Python.
