---
name: init
description: Set up maltar in the current project, so /maltar:work has its team rules, routing table and plugin settings. Use when the user runs "/maltar:init", asks to "set up maltar", "install maltar in this repo", or wants to refresh the maltar files after a plugin update. Shows a diff for every file that already exists and writes nothing without approval.
disable-model-invocation: true
---

# maltar init

Adds maltar to the project root in one pass, and never overwrites a file the user has not approved.

Targets, all relative to the project root:

1. `CLAUDE.md`, a section between `<!-- maltar:begin -->` and `<!-- maltar:end -->`. Appended when absent, replaced in place when changed. The rest of the file is untouched. When the project has an `AGENTS.md`, Claude Code reads only `CLAUDE.md` once both exist, so init imports it: a new `CLAUDE.md` starts with `@AGENTS.md`, and an existing one without that line gets `@AGENTS.md` inside the maltar section, shown in the diff like any other change.
2. `.claude/rules/maltar-{security,testing,code-quality,git}.md`. The prefix keeps them apart from the project's own rules.
3. `.claude/maltar/routing.md`, the routing table `/maltar:work` delegates from, copied from `${CLAUDE_PLUGIN_ROOT}/skills/work/routing.default.md`. The team edits and commits it.
4. `.claude/settings.json`, a deep merge that registers the maltar-designs marketplace under `extraKnownMarketplaces` and enables the plugin under `enabledPlugins`. Every other key is kept.
5. `.gitignore`, a `tmp/` line when absent, and a `/specs/` line when the team keeps maltar's specs out of git (step 3).
6. `AGENTS.md`, only when the project already has one as a separate file. A section between the same markers holds the four team rules inline, so Codex, Cursor, Copilot and Gemini follow them too. Claude reads them twice in that case, once from `.claude/rules/` and once through the `@AGENTS.md` import. The AGENTS.md copy has no path scoping, so the testing and code-quality rules apply to every file there. init keeps both copies in step.

The script is `${CLAUDE_PLUGIN_ROOT}/skills/init/scripts/init.sh`. It needs `jq` or `python3`.

## Steps

1. **Plan.** Run `bash "${CLAUDE_PLUGIN_ROOT}/skills/init/scripts/init.sh" plan "${CLAUDE_PROJECT_DIR:-.}"`. It writes nothing. Each target prints one line, `create <path>`, `same <path>` or `differs <path>`, and each `differs` line is followed by a unified diff of the current file against what maltar would write. If the script exits non-zero (for example the settings file is not valid JSON), report its error and stop.

2. **Show the result.** List every target with its status. Show each `differs` diff in full, in a fenced `diff` block. If every target is `same`, say the project is already current and stop. Nothing is written.

3. **Ask about each `differs` file.** One AskUserQuestion call, one question per `differs` file, with these options:
   - **Keep mine (recommended)**: the file stays as it is. Recommended because the diff often reflects deliberate local edits.
   - **Overwrite**: replace the file with maltar's version (for `CLAUDE.md` and `AGENTS.md`, only the marked section is replaced and the rest of the file is kept; for `settings.json`, the merged file is written).
   - **Write `<file>.maltar-new`**: leave the file alone and write maltar's version beside it, to merge by hand.

   When plan prints a `note:` line saying the file is a link (often `CLAUDE.md` linked to `AGENTS.md`), show that note in the question and name the option **Overwrite the link target `<target>`**, since every other tool that reads that file would get the maltar section too.

   When plan prints a `note:` line saying the directory is not a git repository, add one more question to the same call, asked even when no file is `differs`: **Stop and pick a repository (recommended)** or **Install here anyway**. Recommend stopping because the files cannot be committed, so the team never gets them, and a parent folder's rules load for every project beneath it. On Stop, write nothing.

   When the project has no `.claude/maltar/routing.md` yet (a first install) and its `.gitignore` has no `specs/` line, add one more question to the same call: **Commit specs and plans to this repo (recommended)** or **Keep them local**. Recommend committing: a teammate or another machine can pick the work up, and the reviewer sees why it was built. Say that client repos are fine too, because specs hold the work and never the deal, per `artifacts.md`. On **Keep them local**, run plan again with `MALTAR_SPECS=local` in front of the command and show the `.gitignore` diff it prints, which adds `/specs/`. Then run apply with the same prefix and `.gitignore` in the targets. For `.gitignore` only, Keep local outranks a Keep mine or Write new answer, and the reply says so, naming every line added (a missing `tmp/` is added too). A `.gitignore` that already lists `specs/` is the team's earlier answer, so do not ask again.

   `create` targets need no question, they are new files. A file the user did not approve is never written.

4. **Apply.** Build the target list: every `create` path, every path answered Overwrite, and `<path>.maltar-new` for every path answered Write new. Skip the paths answered Keep mine. If the list is empty, stop. Otherwise run `bash "${CLAUDE_PLUGIN_ROOT}/skills/init/scripts/init.sh" apply "${CLAUDE_PROJECT_DIR:-.}" <targets...>`. It prints `wrote <path>` for each file it changed and `same <path>` for any that was already current.

5. **Report what changed.** List the files written, the files kept, and any `.maltar-new` files left to merge. Then tell the user:
   - Commit the new and changed files, so the whole team gets the same rules, routing and plugin settings.
   - Edit `.claude/maltar/routing.md` to route work to the team's own agents.
   - Teammates who open the repository get the marketplace after they accept the workspace trust prompt.
   - Default reviewer: `${user_config.default_reviewer}`. If that is empty, or still shows as an unfilled placeholder, warn in one line: no reviewer is requested on maltar's PRs, so the person who asked for the work can be its only reviewer. Set one with `/plugin configure maltar@maltar-designs`.
   - The safety guard matches command text and is not a sandbox. For real isolation, point to Claude Code's sandbox: `/sandbox`, or `sandbox.enabled` in settings.

Re-running `init` on an unchanged project reports `same` for every target and writes nothing.
