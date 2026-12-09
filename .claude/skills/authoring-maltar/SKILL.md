---
name: authoring-maltar
description: Checklist and source-backed rules for changing MalTar itself, meaning its skills, agents, hooks, rule templates, plugin manifest and evals. Use when adding, editing, trimming or reviewing anything under plugins/maltar/, when porting a skill from another repo, or when a new Claude model or Claude Code release may have changed the rules.
---

# Authoring MalTar

The rules, each with its source, are in [rules.md](rules.md). Read it before your first change in a session. This file is the checklist.

## Before you change anything

1. **Are the rules fresh?** Look at "Last checked" at the top of rules.md. If it is more than 3 months old, or a new Claude model or a major Claude Code release has shipped since, re-check the sources first (see "Refreshing the rules" below).
2. **Is there an observed failure?** Change a skill because a run or an eval went wrong, not because a change might help. Name the failure in the commit or changelog entry.
3. **Is there an eval?** For a behavior change, add or update a case in `plugins/maltar/evals/` first and see it fail without the change.

## While you change it

- **Description.** Third person. What it does, then when to use it, with the main use case first. Aim for under 500 characters, and never over 1,024. Every enabled description is loaded on every turn.
- **Body.** Keep `SKILL.md` under 500 lines. Move detail into files one level below `SKILL.md`, and give any file over 100 lines a `Contents:` line under its title.
- **Tone.** Plain instructions with the reason attached. Use MUST, NEVER or capitals only for a rule that runs keep breaking, and say why it matters.
- **Assume a strong model.** Add only what Claude can't work out from the repo: project facts, gates, formats, checks. Delete instructions that tell it how to think.
- **Make enforcement deterministic.** Anything that has to happen every time belongs in a command hook or a script, not in prose.
- **Watch for over-checking and over-delegating.** Current Opus models do both. Don't add "verify everything" or "use agents for everything" instructions. Say when to work directly.
- **Invocation.** Set `disable-model-invocation: true` on a skill with side effects, unless another skill calls it through the Skill tool or an eval invokes it by name. See "Decisions" in rules.md.
- **Ported skills.** Rewrite them in MalTar's voice and flow. Never paste upstream text: a copy brings licence obligations with it. Audit any bundled script before it ships.

## Before you commit

```bash
claude plugin validate plugins/maltar --strict   # one warning expected: no version, on purpose
bash scripts/scrub.sh
```

When a shell script changed, run `shellcheck --severity=warning` on it, and run `scripts/test-init-release.sh` on a Mac with its own `/bin/bash`. Why: users run these scripts with bash 3.2 and BSD tools, CI tests only Linux, and macOS `awk` once rejected a line in `init.sh` that passed everywhere else.

Add a CHANGELOG entry under `[Unreleased]`. When a change affects triage or gates, run the eval suite on Sonnet and on Opus, as in the README.

## Refreshing the rules

Re-read each source URL listed in rules.md. Update any rule that changed, add new ones, and mark anything superseded. Set "Last checked" to today's date. Then grep `plugins/maltar/` for anything the change now breaks, and list those spots in the commit.
