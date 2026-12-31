# MalTar

A gated development workflow for Claude Code.

Status: early release. See [CHANGELOG.md](CHANGELOG.md) for what each version changed.

MalTar is an independent project by MalTar Designs. It is not affiliated with, endorsed by or sponsored by Anthropic. Claude and Claude Code are trademarks of Anthropic, PBC.

## What it does

MalTar gives you one command, `/maltar:work`. It takes a task from triage to a reviewed draft pull request with proof attached. It sizes the work first, then runs only as much process as the task needs. It stops for your approval at gates, such as before it writes any code. Code is written in the main session. Specialist agents explore unfamiliar code, design on large work, and review every diff independently, and the routing table decides which agent does what.

Triage picks one of three tracks, by what the work does to the system, and asks you to confirm the call before anything else happens. On a Fix, that question is folded into the one question about the diff.

| Track | When it applies | Ends in |
|---|---|---|
| Build | The work changes code. Sized as Fix, Standard, Full or Project. | A draft pull request with proof, or for a Project, a backlog of stories and then one PR per story |
| Check | The work reads and runs code and changes nothing: "prove this PR works", "review this branch", "why does X happen? don't fix it", "how should we build X?". | One report, with a section per mode (Review, Proof, Diagnose, Design) |
| Ops | The result is an action in a live external system (email, chat, tickets, payments, DNS), not a diff. Gated before every action. | A verified action |

Build has four sizes:

| Tier | When it applies |
|---|---|
| Fix | A one-sentence change, localized and low risk: a typo, a config tweak, a single-function bug. |
| Standard | A feature or bug fix across a few files, with the approach mostly known. |
| Full | Large, ambiguous or multi-system work, or anything whose finished shape is not yet clear. Adds a spec gate and a pre-commit verify gate. |
| Project | More than one PR's worth: a new product, a multi-phase build, or several deliverables that each ship on their own. Writes a backlog of stories, each with acceptance criteria and subtasks, and asks before each story starts. Each story then runs as Fix, Standard or Full. |

When a bug is reported and its cause is not yet proven, Build and Ops run a diagnose step before the plan or the action. It proves the cause with a check that fails today, and on Build that check becomes the fix's test.

### How a task flows

⛔ marks a gate: the run stops there and waits for your answer.

**Build, Standard and Full**

1. ⛔ Confirm the triage.
2. Diagnose, only when a bug's cause is not yet proven.
3. ⛔ Approve the plan. On Full, approve the spec first, then the design.
4. Build on a feature branch, test-first where the change can be tested.
5. Run the tests, lint and build. A change a user would see in a mobile app also runs on a device or emulator.
6. Claude Code's `/code-review` looks for bugs, and a separate agent checks the diff against what you asked for.
7. Open a draft pull request with a `## Proof` section.
8. ⛔ Close-out.

**Build, Fix**

1. Make the edit on a feature branch.
2. ⛔ One question showing the triage, a one-line plan and the diff.
3. Open a draft pull request with a `## Proof` section.
4. ⛔ Close-out.

**Build, Project**

1. ⛔ Confirm the triage.
2. Write `project.md` and `backlog.md` in `specs/`: stories, each with acceptance criteria, a tier, dependencies and subtasks. The interview runs only when the brief leaves gaps.
3. ⛔ Approve the backlog. With GitHub tickets on, you can also have it create one issue per story plus a tracking issue.
4. ⛔ Start the first ready story, pick another, or stop.
5. The story runs as its own Fix, Standard or Full, with that tier's gates, and ends in its own draft pull request.
6. ⛔ Close-out, which updates the backlog and names the next story. Run `/maltar:work next on <project>` to continue.

**Check**

1. ⛔ Confirm the triage. For Proof, this includes the claims to test.
2. Run each mode you asked for: Review, Proof, Diagnose or Design.
3. Write one report in `specs/`. Nothing is edited.
4. ⛔ Close-out.

If the report finds a defect, Build starts at its plan gate, where the tier is confirmed, unless you asked it not to fix anything. A Design plan does not start Build on its own: you start it when you are ready.

**Ops**

1. ⛔ Confirm the triage.
2. Diagnose, only when a bug's cause is not yet proven.
3. Investigate. Reading is never gated.
4. ⛔ Approve the exact action, its target and its content.
5. Act, then read the result back from the system itself.
6. ⛔ Close-out.

## It needs you at the keyboard

Every gate is a question asked with Claude Code's question tool, and the run waits for your answer. Nothing is approved on a timer or by default. A headless run (`claude -p`, CI) has no one to answer, so it ends at its first gate with the question in its last message. There is no unattended mode yet. A mode where the draft pull request itself is the gate is planned, not built.

## Requirements

- Claude Code v2.1.271 or later (needed for the install settings picker)
- git
- GitHub CLI `gh`, signed in (for the ticket step and pull requests)
- `jq`, `node` or Python 3. The safety hook needs one to read each command, and without one it blocks every Bash and PowerShell command. `/maltar:init` needs `jq` or Python 3, and `/maltar:report` needs Python 3
- bash (3.2 or later, so the one macOS ships is enough)

It runs on macOS, Linux and Windows. CI tests the hooks and scripts on all three.

### Windows

Native Windows works with [Git for Windows](https://git-scm.com/download/win), whose Git Bash runs the hooks and scripts. WSL2 works like Linux.

- Python from python.org is enough. It installs the `py` launcher, and the plugin finds it. The `python3` that Windows itself puts on PATH is only a Microsoft Store placeholder, and the plugin skips it.
- The safety guard and the outbound prompt cover the PowerShell tool as well as Bash. Both need Git Bash to run.
- The safety guard reads `C:/`, `C:\` and `/c/` paths, and also blocks `rm -rf` on the root of a drive.
- Claude Code's sandbox runs on macOS, Linux and WSL2, so native Windows has none.
- The eval suites and `scripts/scrub.sh` are for working on the plugin itself, on macOS or Linux. `scrub.sh` needs bash 4.4 or later.

## Quickstart

1. Add the marketplace:

   ```
   /plugin marketplace add MalTarDesigns/gated-dev-workflow
   ```

2. Install the plugin:

   ```
   /plugin install maltar@maltar-designs
   ```

3. Answer the install settings it asks for:

   | Key | Type | Default | What it does |
   |---|---|---|---|
   | `ticket_system` | string (`github` or `none`) | `github` | Where work tickets live. `none` skips the ticket step. Jira and Linear are not supported yet. |
   | `default_reviewer` | string | empty | GitHub username to request review from. Empty skips it. |
   | `base_branch` | string | `main` | The protected branch pull requests target. Never committed to directly. |
   | `main_stack` | string (`auto`, `react`, `angular`, `vue`, `node`, `python`) | `auto` | Fallback when the repo does not reveal its stack. |
   | `run_records` | boolean | `true` | Appends one local line per finished run to the plugin data folder. |
   | `tests_on_stop` | boolean | `false` | Runs the project's full test suite each time Claude finishes a turn, and sends Claude back to fix any failure. Off by default because a slow suite slows every turn. |
   | `confirm_outbound` | boolean | `true` | Claude Code asks you before a command or MCP tool writes to something outside your machine. See [Outbound writes](#outbound-writes). |
   | `outbound_skip` | string | empty | MCP tool names never asked about, separated by spaces. `*` matches anything, as in `mcp__memory__*`. |
   | `outbound_always_ask` | string | empty | MCP tool names always asked about, whatever their name says. Wins over `outbound_skip`. |
   | `next_steps` | boolean | `false` | Shows a band above the prompt after each reply: where things stand, and up to three next actions you run by pressing 1, 2 or 3. Off by default because it sends text to a model and costs one small model call per reply. See [Next-steps band](#next-steps-band). |

4. In your project, run:

   ```
   /maltar:init
   ```

   It writes a maltar section in `CLAUDE.md`, four rule files under `.claude/rules/`, stack rules for Angular and Next.js apps, the routing table at `.claude/maltar/routing.md`, the marketplace and plugin entries in `.claude/settings.json`, and a `tmp/` line in `.gitignore`. When the project already has an `AGENTS.md`, it also offers to add the four rules there, so Codex, Cursor, Copilot and Gemini follow them too. For any file that already exists and differs, it shows a diff and asks before changing it. It is safe to re-run: on an unchanged project it writes nothing.

   **Stack rules.** In a project that uses Angular or Next.js, init also installs a short rules file for that framework, `.claude/rules/angular.md` or `.claude/rules/nextjs.md`. It shows which apps and versions it found, and in a monorepo each file loads only for its own app's folders. The rules make Claude check the app's version first, so an older app is not given newer APIs, and the project's existing patterns win. Each rule's measured effect is in [STACK-RULES.md](plugins/maltar/evals/STACK-RULES.md). Other stacks get the four team rules only.

5. Run a task:

   ```
   /maltar:work fix the typo in the signup page heading
   /maltar:work add rate limiting to the login endpoint
   ```

## Try a local copy

To load a local checkout for one session, without installing anything, start Claude Code with `claude --plugin-dir <path-to-checkout>/plugins/maltar`.

## Contributing and security

Issues and pull requests are welcome, see [CONTRIBUTING.md](CONTRIBUTING.md). To report a vulnerability, see [SECURITY.md](SECURITY.md).

## Set up a whole team

Commit the `.claude/` files that `/maltar:init` writes, along with the `CLAUDE.md` section. Teammates who open the repository and accept the workspace trust prompt get the maltar-designs marketplace registered. They may need to run `/plugin install maltar@maltar-designs` once.

## Updating

The plugin has no fixed version number, so every change that lands in the repository you installed from counts as an update. Claude Code uses the git commit as the version.

Auto-update is off by default for third-party marketplaces. Turn it on once: open `/plugin`, go to Marketplaces, select `maltar-designs` and enable auto-update. Claude Code then pulls new changes in each session, a few minutes after your first message, and asks you to run `/reload-plugins` to apply them. To update by hand instead:

```
claude plugin update maltar@maltar-designs
```

Then run `/reload-plugins`, or restart Claude Code.

## Customize routing

Edit `.claude/maltar/routing.md` to send work to your own agents. The first matching row wins. Commit the file so the team shares it. When the file is absent, maltar uses its built-in default table, and the triage line names which file it loaded.

## Safety guard

MalTar ships a PreToolUse hook on Bash and PowerShell that blocks:

- `rm` with a recursive or force flag aimed at `/`, your home folder or, on Windows, the root of a drive
- force-push to `main`, `master` or your configured `base_branch`, including `--all`, `--mirror` and a bare force-push from one of those branches
- `git commit` while the current branch is `main`, `master` or your `base_branch`
- `chmod -R 777`
- fork bombs
- `dd` writing to a raw block device

It is a backstop, not a sandbox. Known limits:

- A `cd` inside a subshell is still carried forward to later commands.
- `cd "dir with spaces"` resolves wrongly, so a force-push after it is allowed.
- `$'...'` quoting is not decoded.
- In PowerShell, a target that arrives through a pipe (`Get-Item ~ | Remove-Item -Recurse`), an encoded command, and a command or folder kept in a variable are not seen. Neither is a `git commit` that runs through `Start-Process` or a quoted path with spaces, or one after `Pop-Location`.
- A branch switch inside `bash -c` is not followed, so `bash -c "git switch -c feat/x && git commit"` run from the base branch is blocked, even though it would be safe.
- `git switch -c feat/x && cd sub && git commit` is blocked, because branch tracking compares folders as text.

When `tests_on_stop` is on, a Stop hook also runs the project's test suite each time Claude finishes a turn.

Hooks run with your user's permissions.

### Outbound writes

A second hook makes Claude Code show its own permission prompt before a call that writes to something outside your machine. The approve-action gate shows you the content first. This prompt is the floor if a run skips that gate. It covers:

- `gh`: commenting, merging, closing, reopening and reviewing, creating or deleting issues, releases, repos and gists, `workflow run`, secrets and variables, and `gh api` with a write method or fields
- `curl` and `wget` with a write method or a body, unless the target is `localhost`
- In PowerShell, `Invoke-RestMethod` and `Invoke-WebRequest` with a write method, and `Send-MailMessage`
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

Run records are a local log in the plugin's data folder and never leave your machine. Set `run_records` to `false` to turn the log off. The plugin has no telemetry of its own. The [next-steps band](#next-steps-band) is off by default. When you turn it on, it sends the end of your request and of each reply to Anthropic's Haiku model through your account. The ticket and pull request steps write to GitHub through `gh`, which is their job, and Claude Code itself works as usual with your account.

## Running the evals

The three suites (triage, outcome and negative) are described in [plugins/maltar/evals/README.md](plugins/maltar/evals/README.md). From the repository root:

```bash
claude plugin eval plugins/maltar --trust-plugin --scaffold --allow-tools Write Edit \
  --ablation none --runs 3 --threshold 0.66 --model sonnet \
  --no-publish --max-cost-usd 15 --json results.json
```

Each run is a real model call billed to your account. `--scaffold` builds each outcome case's small test repository, and `--allow-tools Write Edit` lets the "no code written" checks mean something.

## Eval results

Every full eval run is recorded, so you can see whether each release does better or worse than the last. "Gain" is how much higher each case scores with the plugin installed than with plain Claude Code, averaged over the cases, on a 0 to 1 score. Most of the gain on the triage suite comes from plain Claude Code not knowing the triage output format, so "Gain, outcome cases" (gates hold, nothing is sent without approval) is the fairer measure. The per-run detail, including which cases regressed or were fixed, is in [plugins/maltar/evals/HISTORY.md](plugins/maltar/evals/HISTORY.md).

<!-- eval-history:begin -->
| Date | Run | Model | Cases passed | By suite | Pass rate | Gain, all cases | Gain, outcome cases | Cost |
|---|---|---|---|---|---|---|---|---|
| 2026-12-09 | v0.7.0 | sonnet | 83 of 84 | negative 6/6, outcome 9/11, stack 13/13, triage 54/54 | 98% | +0.67 | +0.23 | $11.54 |
| 2026-12-09 | v0.7.0-dev | sonnet | 84 of 84 | negative 6/6, outcome 11/11, stack 13/13, triage 53/54 | 99% | +0.68 | +0.30 | $11.56 |
| 2026-11-23 | v0.6.0-dev | sonnet | 67 of 67 | negative 6/6, outcome 10/10, triage 51/51 | 100% | +0.80 | +0.28 | $8.43 |
| 2026-11-09 | v0.3.0-dev | sonnet | 60 of 66 | negative 6/6, outcome 6/9, triage 48/51 | 91% | +0.77 | +0.18 | $7.51 |
| 2026-11-09 | v0.2.0 | sonnet | 40 of 44 | negative 6/6, outcome 3/6, triage 31/32 | 91% | +0.74 | +0.24 | $4.06 |
<!-- eval-history:end -->

To record a run, pass its results folder to the recorder. It exits 1 if any case that passed in the previous comparable run (same model and ablation) now fails:

```bash
python3 plugins/maltar/evals/record.py plugins/maltar/evals/results/<run-folder> --label <version>
```

## License

Apache-2.0. Copyright MalTar Designs. See [LICENSE](LICENSE).
