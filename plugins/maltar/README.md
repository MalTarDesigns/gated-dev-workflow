# MalTar

MalTar is a Claude Code plugin from MalTar Designs. It gives you one command, `/maltar:work`. The command takes a task from triage to a reviewed draft pull request with proof attached. It sizes the work first, then runs only as much process as the task needs. It stops and asks for your approval at gates, such as before it writes any code.

## Tracks

Triage picks one of three tracks, by what the work does to the system. It shows its call, with a reason for each field, and asks you to confirm it before anything else happens. On a Fix, that question is folded into the one question about the diff.

| Track | When | Ends in |
|---|---|---|
| Build | The work changes code. Sized as Fix, Standard, Full or Project. | A draft pull request with proof, or for a Project, a backlog of stories and then one PR per story |
| Check | The work reads and runs code and changes nothing: review, proof, diagnosis or a design plan. | One report |
| Ops | The result is an action in a live external system, not a diff. Gated before every action. | A verified action |

Build has four sizes:

| Tier | When |
|---|---|
| Fix | A small, localized, low-risk change: a typo, a config tweak, a single-function bug. |
| Standard | A feature or bug fix across a few files, with the approach mostly known. |
| Full | Large, ambiguous or multi-system work. Adds a spec gate and a pre-commit verify gate. |
| Project | More than one PR's worth: a new product or a multi-phase build. Writes a backlog of stories with subtasks, and asks before each story starts. Each story runs as Fix, Standard or Full. |

When a bug is reported and its cause is not yet proven, Build and Ops run a diagnose step first. It proves the cause with a check that fails today, and that check becomes the fix's test.

## It needs you at the keyboard

Every gate is a question asked with Claude Code's question tool, and the run waits for your answer. Nothing is approved on a timer or by default. A headless run (`claude -p`, CI) has no one to answer, so it ends at its first gate with the question in its last message. There is no unattended mode yet. A mode where the draft pull request itself is the gate is planned, not built.

## Requirements

- Claude Code v2.1.271 or later (needed for the install settings picker)
- git
- GitHub CLI `gh`, signed in (for the ticket step and pull requests)
- `jq`, `node` or Python 3. The safety hook needs one to read each command, and without one it blocks every Bash command. `/maltar:init` needs `jq` or Python 3, and `/maltar:report` needs Python 3
- bash (3.2 or later)

It runs on macOS, Linux and Windows. On Windows, install Git for Windows (for Git Bash) and Python from python.org. The plugin finds Python through the `py` launcher, so no `python3` command is needed.

## Install

```
/plugin marketplace add MalTarDesigns/gated-dev-workflow
/plugin install maltar@maltar-designs
```

## Settings

Claude Code asks for these when you install the plugin.

| Key | Type | Default | What it does |
|---|---|---|---|
| `ticket_system` | string (`github` or `none`) | `github` | Where work tickets live. `none` skips the ticket step. Jira and Linear are not supported yet. |
| `default_reviewer` | string | empty | GitHub username to request review from. Empty skips it. |
| `base_branch` | string | `main` | The protected branch pull requests target. Never committed to directly. |
| `main_stack` | string (`auto`, `react`, `angular`, `vue`, `node`, `python`) | `auto` | Fallback when the repo does not reveal its stack. |
| `run_records` | boolean | `true` | Append one local line per finished run to the plugin data folder. |
| `tests_on_stop` | boolean | `false` | When on, runs the project's full test suite each time Claude finishes a turn, and sends Claude back to fix any failure. Off by default because a slow suite slows every turn. |

## Set up a project

In your project, run:

```
/maltar:init
```

It writes a maltar section in `CLAUDE.md`, four rule files under `.claude/rules/`, stack rules for Angular and Next.js apps, the routing table at `.claude/maltar/routing.md`, the marketplace and plugin entries in `.claude/settings.json`, and a `tmp/` line in `.gitignore`. When the project already has an `AGENTS.md`, it also offers to add the four rules there, so Codex, Cursor, Copilot and Gemini follow them too. For a file that already exists and differs, it shows a diff and asks before changing it. On an unchanged project it writes nothing, so it is safe to run again.

**Stack rules.** In a project that uses Angular or Next.js, init also installs a short rules file for that framework, `.claude/rules/angular.md` or `.claude/rules/nextjs.md`. It shows which apps and versions it found, and in a monorepo each file loads only for its own app's folders. The rules make Claude check the app's version first, so an older app is not given newer APIs, and the project's existing patterns win. Each rule's measured effect is in [STACK-RULES.md](evals/STACK-RULES.md). Other stacks get the four team rules only.

Then run a task:

```
/maltar:work fix the typo in the signup page heading
```

## Safety guard

The plugin adds a PreToolUse hook on Bash. It blocks:

- `rm` with a recursive or force flag aimed at `/` or your home folder
- force-push to `main`, `master` or your `base_branch`, including `--all`, `--mirror` and a bare force-push from one of those branches
- `git commit` while the current branch is `main`, `master` or your `base_branch`
- `chmod -R 777`
- fork bombs
- `dd` writing to a raw block device

The guard is a backstop, not a sandbox. It reads the command text, so some forms get past it. For example, `$'...'` quoting is not decoded, and a `cd` to a path with spaces is not followed. Hooks run with your user's permissions.

For real isolation, turn on Claude Code's own sandbox: run `/sandbox`, or set `sandbox.enabled` to `true` in your settings. By default it lets shell commands write only inside the working directory and a temp folder, leaves most reads open, and sends their network traffic through a proxy that allows only the domains you list. It covers shell commands only, not Claude's file tools, MCP servers or hooks, and it runs on macOS, Linux and WSL2. See [Sandboxing](https://code.claude.com/docs/en/sandboxing).

## Run report

`/maltar:report` summarises the run records: runs by track and tier, their outcomes, how often a gate re-opened, and which runs missed one of their track's fixed stops. It needs Python 3. Add a date, as in `/maltar:report since 2026-11-01`, to cover a period. A run that ended before close-out writes no record, so it is not counted.

## Privacy

Run records are a local log in the plugin's data folder. They never leave your machine. Set `run_records` to `false` to turn the log off. The ticket and pull request steps write to GitHub through `gh`. The plugin has no telemetry of its own. Claude Code itself works as usual with your account.

MalTar is an independent project by MalTar Designs. It is not affiliated with, endorsed by or sponsored by Anthropic. Claude and Claude Code are trademarks of Anthropic, PBC.

## License

Apache-2.0. Copyright MalTar Designs.
