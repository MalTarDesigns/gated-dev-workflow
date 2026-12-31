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
| `confirm_outbound` | boolean | `true` | Claude Code asks you before a command or MCP tool writes to something outside your machine. See [Outbound writes](#outbound-writes). |
| `outbound_skip` | string | empty | MCP tool names never asked about, separated by spaces. `*` matches anything, as in `mcp__memory__*`. |
| `outbound_always_ask` | string | empty | MCP tool names always asked about, whatever their name says. Wins over `outbound_skip`. |
| `next_steps` | boolean | `false` | Shows a band above the prompt after each reply: where things stand, and up to three next actions you run by pressing 1, 2 or 3. Off by default because it sends text to a model and costs one small model call per reply. See [Next-steps band](#next-steps-band). |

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

The plugin adds a PreToolUse hook on Bash and PowerShell. It blocks:

- `rm` with a recursive or force flag aimed at `/` or your home folder
- force-push to `main`, `master` or your `base_branch`, including `--all`, `--mirror` and a bare force-push from one of those branches
- `git commit` while the current branch is `main`, `master` or your `base_branch`
- `chmod -R 777`
- fork bombs
- `dd` writing to a raw block device

The guard is a backstop, not a sandbox. It reads the command text, so some forms get past it. For example, `$'...'` quoting is not decoded, and a `cd` to a path with spaces is not followed. Hooks run with your user's permissions.

### Outbound writes

A second hook makes Claude Code show its own permission prompt before a call that writes to something outside your machine. The approve-action gate shows you the content first. This prompt is the floor if a run skips that gate. It covers:

- `gh`: commenting, merging, closing, reopening and reviewing, creating or deleting issues, releases, repos and gists, `workflow run`, secrets and variables, and `gh api` with a write method or fields
- `curl` and `wget` with a write method or a body, unless the target is `localhost`
- MCP tools whose name says they write, such as `send`, `create`, `update`, `delete`, `post`, `reply` or `transfer`

Reads pass, and so do `git push`, `gh pr create`, `gh pr edit` and `gh issue edit`, which are ordinary steps of shipping. On an approved action you are asked twice, once at the gate and once here.

It asks in every permission mode, `bypassPermissions` included, and even when an allow rule covers the call. **A run with nobody to ask (`claude -p`, CI) is refused instead.** For those, list the MCP tools in `outbound_skip`, or turn `confirm_outbound` off.

It reads names and command text, so some writes get past it: a script or program that calls an API itself, a browser tool, another command-line client, or an MCP tool with an unusual name. Add that last kind to `outbound_always_ask`.

### Sandbox

For real isolation, turn on Claude Code's own sandbox: run `/sandbox`, or set `sandbox.enabled` to `true` in your settings. By default it lets shell commands write only inside the working directory and a temp folder, leaves most reads open, and sends their network traffic through a proxy that allows only the domains you list. It covers shell commands only, not Claude's file tools, MCP servers or hooks, and it runs on macOS, Linux and WSL2. See [Sandboxing](https://code.claude.com/docs/en/sandboxing).

## Next-steps band

An optional band above the prompt, off by default. After each reply, the Status row says where things stand and the Next row lists up to three actions. Press 1, 2 or 3 into an empty prompt to run one, or click it where the app shows buttons without keys, such as VS Code. It sends "Go ahead:" and the action as your prompt.

- **What it sends:** after each reply, the last 2,000 characters of your request and the last 6,000 characters of the reply go to Anthropic's Haiku model, through your own Claude Code account.
- **What it costs:** one small model call per reply, counted against your plan or API bill. Scripted runs (`claude -p`) make the call too, though they show no band, so leave the setting off where you run those.
- **When it is off:** it makes no model call, reads nothing and draws nothing.
- **Gates:** it is built not to offer approval of a triage, spec, plan, backlog, diff, action or close-out. The model is told to leave those out, and any option that mentions approving, or says to accept, confirm or keep a plan, diff or other gate item, is dropped. Read an option before you press its number, since the model could still word one badly.
- **Needs:** Claude Code v2.1.287 or later in the terminal. See [mods](https://code.claude.com/docs/en/plugins/mods/overview.md) for the desktop app and VS Code. It has been tested on Linux only.

To turn it on, run `/plugin configure maltar@maltar-designs` and set `next_steps` to `true`. To turn it off, set it back to `false`.

## Run report

`/maltar:report` summarises the run records: runs by track and tier, their outcomes, how often a gate re-opened, and which runs missed one of their track's fixed stops. It needs Python 3. Add a date, as in `/maltar:report since 2026-11-01`, to cover a period. A run that ended before close-out writes no record, so it is not counted.

## Cleanup after a merge

`/maltar:cleanup` removes worktrees and local branches whose PRs have merged, and moves their `tmp/` proof files to `tmp/pr-proof/<branch>/` first. A branch goes only on a proven merge: on GitHub with `gh` signed in, a PR merged into the base whose head commit is the branch's commit; on any other host, a normal or squash merge of a pushed branch that plain git can see. Anything with uncommitted, unpushed or unmerged work is kept, with the reason. It shows a dry run, asks once, and then removes only the branches it showed, and deletes remote branches only if you pick that. `/maltar:work` runs it at close-out.

## Privacy

Run records are a local log in the plugin's data folder. They never leave your machine. Set `run_records` to `false` to turn the log off. The ticket and pull request steps write to GitHub through `gh`. The plugin has no telemetry of its own. The [next-steps band](#next-steps-band) is off by default. When you turn it on, it sends the end of your request and of each reply to Anthropic's Haiku model through your account. Claude Code itself works as usual with your account.

MalTar is an independent project by MalTar Designs. It is not affiliated with, endorsed by or sponsored by Anthropic. Claude and Claude Code are trademarks of Anthropic, PBC.

## License

Apache-2.0. Copyright MalTar Designs.
