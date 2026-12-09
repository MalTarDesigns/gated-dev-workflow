# tollgate v1 design (phases 1 and 2: core plugin)

## Status

- **State:** tasks 1 to 12 done in the original private repository, CI check green, proof posted. Task 13 and the paid eval, live ticket and second-machine checks were left for later.
- **Repo:** the original private repository, renamed several times before launch. It is not published.
- **Tier:** Full
- **Spec:** the approved productization plan, kept in the owner's private planning doc, approved 2026-11-08
- **Ticket:** tracked in the owner's private task tracker, IN PROGRESS
- **Decided:** name tollgate, entry `/tollgate:work`, license Apache-2.0, owner MalTar Designs
- **Next:** on approval, write `tasks.md`, then get approval to create the GitHub repo
- **Notes:** "tollgate" is the working name. It can be renamed freely until public launch. After launch it is baked into every install (`/tollgate:work`, `tollgate@tollgate`). "Claude" cannot be in the plugin name (validate errors on `claude-*`, and warns on "claude" as a whole word), only in the tagline.

## Approach

Copy the harness into a new repo, scrub it, and namespace it. There are only three new mechanisms:

- a ticket adapter, one markdown file per backend
- a routing file that lives in the buyer's project
- an `init` skill backed by one script

Everything else is the existing harness text with portability fixes. A generator that builds the plugin from the source harness was rejected. Its only benefit is upstream sync, and that would tie the product's history to the private repo. A one-time copy followed by edits wins.

Assumptions: buyers use git, `gh` and GitHub. `jq` or `python3` exists for `init`. Agents are flattened into `agents/`, because subfolders become part of the agent name.

## 1. Repo tree

| Path (repo root `tollgate/`) | Source |
|---|---|
| `.claude-plugin/marketplace.json` | new |
| `LICENSE` (Apache-2.0), `NOTICE`, `README.md`, `.gitignore` (`tmp/`, `**/evals/results/`) | new |
| `.github/workflows/ci.yml` | new |
| `scrub/banned.txt`, `scrub/allow.txt`, `scripts/scrub.sh` | new |
| `specs/tollgate-v1/design.md` | this doc |
| `plugins/tollgate/.claude-plugin/plugin.json` | new |
| `plugins/tollgate/hooks/hooks.json` | `settings.json` PreToolUse entry |
| `plugins/tollgate/hooks/pretool-guard.sh`, `hooks/lib/platform.sh` | `hooks/`, same names |
| `plugins/tollgate/reference/implementation-standards.md` | `agents/development/shared/implementation-standards.md`. Moved out of `agents/` so it does not load as an agent |
| `plugins/tollgate/agents/{code-explorer,code-architect,code-reviewer,frontend-developer,backend-developer,qa-engineer}.md` | `agents/development/*.md` |
| `plugins/tollgate/skills/work/SKILL.md` | the source harness's `work/SKILL.md` |
| `skills/work/{delegation,artifacts,close-out,parallel-review,fix-tier,standard-tier,full-tier,verify-tier,ops-tier}.md` | the source harness's `work/` folder, same names. `parallel-review.md` is rewritten clean-room (see Risks) |
| `skills/work/routing.default.md` | table from `delegation.md:23-43`, shipped agents only |
| `skills/work/tickets/github.md`, `tickets/none.md` | new |
| `skills/init/SKILL.md`, `skills/init/scripts/init.sh`, `skills/init/templates/claude-md-section.md` | new |
| `skills/init/templates/rules/{security,testing,code-quality,git}.md` | `rules/*.md` |
| `skills/{grill,codebase-prime,run-tests,run-lint,run-build,design-critique,git-ship}/SKILL.md` | `skills/<same>/SKILL.md` |
| `skills/tdd/` (6 files), `skills/diagnose/{SKILL,reference}.md`, `skills/pr-proof/{SKILL.md,visual.md,scripts/post-proof.sh}` | same paths |
| `plugins/tollgate/evals/triage/NN-slug/{prompt.md,graders/*.md}` (32 cases) | the source harness's `evals/triage-evals.json` |

Not shipped: `issue-workflow`, `agents/README.md`, the other hooks, and the agents for the maintainer's own machines and business. `run` is a Claude Code built-in. `frontend-design` stays optional: the skill text says "if `frontend-design:frontend-design` is available" and declares no dependency.

## 2. Manifests

`plugins/tollgate/.claude-plugin/plugin.json`:

```json
{
  "name": "tollgate", "displayName": "Tollgate", "version": "0.1.0",
  "description": "Gated, delegated delivery workflow: triage, plan, build, review, proof, ship.",
  "author": { "name": "MalTar Designs", "url": "https://github.com/MalTarDesigns" },
  "homepage": "https://github.com/MalTarDesigns/<repo>",
  "repository": "https://github.com/MalTarDesigns/<repo>",
  "license": "Apache-2.0",
  "keywords": ["workflow", "code-review", "tdd", "github"],
  "userConfig": {
    "ticket_system": { "type": "string", "title": "Ticket system", "description": "Where work tickets live. none skips the ticket step.", "options": ["github", "none"], "default": "github" },
    "default_reviewer": { "type": "string", "title": "Default reviewer", "description": "GitHub username to request review from. Empty skips it.", "default": "" },
    "base_branch": { "type": "string", "title": "Base branch", "description": "Protected branch PRs target. Never committed to directly.", "default": "main" },
    "main_stack": { "type": "string", "title": "Main stack", "description": "Fallback when the repo does not reveal its stack.", "options": ["auto", "react", "angular", "vue", "node", "python"], "default": "auto" },
    "run_records": { "type": "boolean", "title": "Run records", "description": "Append one local line per finished run to the plugin data folder. Nothing leaves the machine.", "default": true }
  }
}
```

`.claude-plugin/marketplace.json`:

```json
{ "name": "tollgate", "owner": { "name": "MalTar Designs" },
  "plugins": [ { "name": "tollgate", "source": "./plugins/tollgate", "description": "Gated delivery workflow for Claude Code" } ] }
```

`hooks/hooks.json`:

```json
{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"\"${CLAUDE_PLUGIN_ROOT}\"/hooks/pretool-guard.sh"}]}]}}
```

| userConfig key | Read by |
|---|---|
| `ticket_system` | `work` SKILL.md loads `tickets/${user_config.ticket_system}.md` |
| `default_reviewer` | `tickets/github.md` set_status(ready_for_review), and `git-ship` (`--reviewer`) |
| `base_branch` | `work` (protected-branch section), `git-ship`, and `pretool-guard.sh` via `$CLAUDE_PLUGIN_OPTION_BASE_BRANCH`, which blocks force-push to that branch as well as main and master |
| `main_stack` | `frontend-developer`, `backend-developer`. Fallback only, they detect from package files first |
| `run_records` | `close-out.md` Step 5, which writes to `${CLAUDE_PLUGIN_DATA}/runs.log` in place of the source harness's home-folder log path |

`${user_config.*}` and `${CLAUDE_PLUGIN_DATA}` are substituted into skill and agent bodies. Shell-form hooks get the env var instead (manifest reference, confirmed by the architect).

## 3. Scrub

- `scrub/banned.txt` is public. It holds generic ERE patterns, one per line, case-insensitive: home-folder paths, personal workspace paths, private connector tool names, commit attribution lines, and dated incident anecdotes. The file itself is the list.
- The private list (people, clients, former employer, machine aliases) is never committed, because committing it would publish exactly what it hides. Locally it lives in `~/.config/tollgate/scrub-private.txt`. In CI it comes from the secret `TOLLGATE_SCRUB_PRIVATE`.
- `scripts/scrub.sh` scans `git ls-files`, excluding `scrub/`. With `--commits <range>` it also scans commit messages. A private hit prints `file:line: private pattern #N` and never the matched text, because Actions logs on a public repo are public. It exits 1 on any hit. When the private list is missing it warns and runs the public list only (fork PRs). On `main` it fails closed.
- False positives go in `scrub/allow.txt` as `<path-glob><TAB><ERE><TAB># reason`. An entry with no reason is itself an error. Example: `LICENSE`, `README.md` and `plugin.json` may say "MalTar Designs".

Rules for rewriting anecdotes:

1. Keep the mechanism and the rule. Drop the who, when, client, machine and product.
2. Form: "Why: <failure mode, one sentence>. <the rule>."
3. Keep a number only when it is the point.
4. If the lesson only makes sense with the private specifics, delete the story and keep the rule.

Example (SKILL.md:51): "Why: symptoms that look obvious are often wrong. In one batch of four tester findings, two had other causes. Treat a symptom as Diagnose until a `file:line` is named."

## 4. Routing

`init` copies `routing.default.md` to `<repo>/.claude/tollgate/routing.md`, which the buyer edits and commits. In Step 4, `work` reads that file. When it is absent, `work` reads `${CLAUDE_PLUGIN_ROOT}/skills/work/routing.default.md`, and the triage line names which file it loaded. Default rows name `tollgate:<agent>`. Buyers add rows for their own agents. An unknown agent falls back to general-purpose, which is the existing rule. `delegation.md` drops its copy of the table and points to the routing file.

## 5. Ticket adapter

`work` Step 3 reads `tickets/${user_config.ticket_system}.md`. Each adapter file defines three operations, in prose plus commands:

| Operation | Input | Output |
|---|---|---|
| `find_or_create` | request text, or an issue number or URL | `{id, url}` or none |
| `set_status` | id, `in_progress` or `ready_for_review` | ok or error |
| `link_pr` | id, PR URL | text that git-ship puts in the PR body |

GitHub implementation:

- **find_or_create:** `gh issue view N --json number,url`. With no number, run `gh issue list --search "<title> in:title" --state open --json number,title,url --limit 5`, offer any match in the intake question, and otherwise `gh issue create`. Creating the issue is confirmed inside the intake question, so there is no separate gate.
- **set_status:** status lives in the labels `tollgate:in-progress` and `tollgate:review`, created with `gh label create --force` (safe to repeat). Each change runs `gh issue edit N --add-label/--remove-label`. In progress also adds `--add-assignee @me`. Review also assigns `default_reviewer` when it is set.
- **link_pr:** returns `Closes #N` for the PR body, so merging closes the issue.
- **Failure:** when `gh auth status` fails or issues are disabled, report it and continue without a ticket. The adapter never blocks the run.

`none.md` makes every operation a no-op. Adding Jira later means a new `jira.md` and one new option value.

## 6. init skill

`init.sh plan` prints one status per target (`create`, `same`, `differs`), with a unified diff for each `differs`. The skill shows the diffs. For each `differs` file it asks with AskUserQuestion: keep mine (recommended), overwrite, or write `<file>.tollgate-new`. `init.sh apply <targets>` then writes only the approved targets.

Targets:

1. `CLAUDE.md`: a section between `<!-- tollgate:begin -->` and `<!-- tollgate:end -->`. It is appended when absent and replaced in place when changed. It points to `/tollgate:work`, the rules and the routing file.
2. `.claude/rules/tollgate-{security,testing,code-quality,git}.md`. The prefix avoids collisions with the user's own rules.
3. `.claude/tollgate/routing.md`.
4. `.claude/settings.json`: a deep merge (jq, else python3) of `extraKnownMarketplaces.tollgate = {source:{source:"github",repo:"MalTarDesigns/<repo>"}}` and `enabledPlugins["tollgate@tollgate"] = true`. Other keys are kept, and the result is compared before anything is written.
5. `.gitignore`: add `tmp/` when the line is absent.

Re-running `init` on an unchanged project reports `same` for every target and writes nothing.

## 7. Evals and CI

- **Triage-only mode (new in `work`).** When the request says "triage only", skip the intake questions, print one JSON line `{"track","tier","rationale"}` and stop. Without it, a headless run would stall at the AskUserQuestion gates.
- **Case conversion.** A one-time conversion, not a kept generator. Each case becomes `prompt.md`, with frontmatter `max_turns: 6`, `allowed_tools: [Skill, Read, Glob, Grep]`, `tags: [triage, <track>]`, and the body "Using tollgate's work skill, triage only: <task>".
- **Graders.** `track.md` is a regex over `last_message` for `"track"\s*:\s*"Build"`. `tier.md` is a regex for `"tier"\s*:\s*"(Standard|Full)"` (alternates become alternation), or `"tier"\s*:\s*null`. `skill-fired.md` is `tool_used`, `tool: Skill`, `input_match: '"skill"\s*:\s*"(?:tollgate:)?work"'`. Notes go in `description`. Every grader is free, with no judge calls.
- **CI (`ci.yml`).**
  - Job `check` runs on every PR. It installs Claude Code, then runs `claude plugin validate plugins/tollgate --strict`, `claude plugin validate .`, `bash -n` over all `*.sh`, and `scripts/scrub.sh --commits origin/main..HEAD`.
  - Job `evals` runs on PRs that touch `skills/work/**` or `evals/**`, or by manual dispatch. It is skipped when `ANTHROPIC_API_KEY` is absent, and also when `claude plugin eval` reports it is unavailable. It runs `claude plugin eval plugins/tollgate --trust-plugin --ablation none --runs 3 --threshold 0.66 --model <pinned> --no-publish --max-cost-usd 15 --json results.json` and uploads `results.json`.

## 8. Acceptance criteria

1. WHEN `claude plugin validate plugins/tollgate --strict` runs THE SYSTEM SHALL report "Validation passed".
2. WHEN `scripts/scrub.sh` runs with the private list on `main` THE SYSTEM SHALL exit 0.
3. IF a tracked file contains a private token THEN `scrub.sh` SHALL exit 1 and print file, line and pattern number, without the token.
4. WHEN a user runs `/plugin marketplace add MalTarDesigns/<repo>` and installs THE SYSTEM SHALL prompt for the five userConfig keys, with the defaults above.
5. WHEN `/tollgate:work` runs, every skill and agent it names SHALL resolve. Check: rg finds no unnamespaced cross-reference.
6. WHERE `.claude/tollgate/routing.md` exists, `work` SHALL route from it and name it. Otherwise it SHALL name the default.
7. WHILE `ticket_system` is `github`, `work` SHALL find or create an issue, label it in progress at the start, label it for review at close-out, and put `Closes #N` in the PR.
8. IF `gh` is unauthenticated THEN `work` SHALL report it and continue without a ticket.
9. WHEN `init` runs twice on an unchanged project, the second run SHALL write no file.
10. IF a target file differs THEN `init` SHALL show a diff and write nothing for that file without approval.
11. WHEN a Bash call force-pushes to `base_branch` the guard SHALL block it with exit 2.
12. WHEN the eval suite runs, every case SHALL score at least 0.66, and the command SHALL exit 0.
13. THE SYSTEM SHALL ship no reference to the user's home Claude config folder or its rules folder (scrub enforces this).

## 9. Build tasks (one commit each)

1. Create the repo with LICENSE, NOTICE, README stub, `.gitignore`, `marketplace.json` and a minimal `plugin.json`. Check: both validate commands pass.
2. Add `scrub.sh`, `banned.txt`, `allow.txt`, and the private list outside the repo. Check: a planted token fails, and the allowlisted "MalTar Designs" passes.
3. Copy the guard hook, `platform.sh` and `hooks.json`, with paths changed to `$CLAUDE_PLUGIN_ROOT` and the base_branch check added. Check: piping in force-push JSON gives exit 2, and `ls` gives exit 0.
4. Copy the 10 called skills, namespace their cross-references, and fix the `post-proof.sh` path. Check: validate plus scrub on those files.
5. Copy the 6 agents and `reference/`. Strip tool grants the plugin does not need, replace the home-folder rules reads with "project CLAUDE.md and `.claude/rules/`", and substitute `main_stack`. Check: the agents load as `tollgate:*` in `/agents`.
6. Copy the `work` files and rewrite the anecdotes per the rules. Check: scrub passes on `skills/work`.
7. Add `routing.default.md` and the routing read in Step 4. Check: a manual run with and without the project file names the right source.
8. Add the ticket adapters and rewrite Step 3. Check: a run on a scratch repo creates a labelled issue, and the PR body has `Closes #N`.
9. Add the full userConfig and the run_records log. Check: the `/config` rows appear, and `runs.log` gains one line.
10. Add the `init` skill and script. Check: a fresh project gives all `create`. A second run gives all `same`. Editing a rule gives `differs` plus a diff.
11. Add triage-only mode and the 32 eval cases. Check: the eval run exits 0 locally.
12. Add `ci.yml`. Check: a PR shows green `check` and `evals`.
13. Tag `v0.1.0`, then install from GitHub on a second machine. Check: criteria 4 to 11 by hand.

## 10. Risks and open questions

- **Licence of `parallel-review.md` (decide before publishing).** Line 18 says it is adapted from Anthropic's `code-review` plugin. The architect reports that the `anthropics/claude-code` LICENSE.md reads "All rights reserved", subject to the Commercial Terms. Not checked: whether the material came from that repo or from one with another licence. Decision: rewrite it clean-room in our own words.
- **Evals availability.** `claude plugin eval` can be early access or switched off server-side. CI treats "unavailable" as skipped, not failed.
- **Eval cost.** CI spends about 96 short runs per triggering PR, capped at 15 USD by `--max-cost-usd`.
- **UNCONFIRMED:** how a boolean or empty-string `${user_config.*}` renders in skill text. Skill text should say "write only when this reads true".
- **UNCONFIRMED:** whether `${user_config.*}` re-substitutes after a `/config` change without a reload.
- **UNCONFIRMED:** whether agent `skills:` frontmatter needs the namespaced `tollgate:tdd` form.
- **UNCONFIRMED:** whether `claude plugin validate .` accepts a marketplace root.
- **UNCONFIRMED:** the exact `extraKnownMarketplaces` shape. Check it in settings-reference at task 10.
- **Version floor.** `options` in userConfig needs Claude Code v2.1.271 or later, so the README states that.
- **Decided defaults (change at the gate if wrong):**
  - `run_records` means the local close-out log only, not committing `specs/`.
  - Issue creation is confirmed inside the intake question, with no new gate.
  - The Ops track stays, made generic ("any live external system"), with approve-action unchanged.
