# Security

## Reporting a vulnerability

Please report security problems privately, through GitHub: open the repository's **Security** tab and choose **Report a vulnerability**. Do not open a public issue for them.

Say what you found, how to reproduce it, and what an attacker could do with it. We aim to reply within five working days, and to fix confirmed problems in the next release. You are credited in the changelog unless you ask not to be.

## What runs on your machine

The plugin runs with your user's permissions. These are the parts worth reviewing:

| Part | What it does |
|---|---|
| `hooks/pretool-guard.sh` | Reads each Bash and PowerShell command before it runs and blocks a short list of dangerous ones, described in the README. It is a pattern check, not a sandbox |
| `hooks/confirm-outbound.sh` | Reads each Bash and PowerShell command and each MCP call before it runs, and makes Claude Code ask you when it writes to something outside your machine. On by default; `confirm_outbound` turns it off. A pattern check too: a script that calls an API itself gets past it, and so does .NET code in PowerShell, such as `HttpClient`. It sends nothing and saves nothing |
| `hooks/stop-tests.sh` | Only when `tests_on_stop` is on: runs the project's test suite when Claude finishes a turn |
| `hooks/register.ts` | Only when `next_steps` is on: after each reply, sends the last 2,000 characters of your request and the last 6,000 of the reply to Anthropic's Haiku model through your own account, and draws the band above the prompt. Pressing 1, 2 or 3 submits that action as your prompt |
| `skills/init/scripts/init.sh` | Writes the files listed in the README into your project, only after you approve each one |
| `skills/pr-proof/scripts/post-proof.sh` | Edits the open pull request's description through `gh`, and refuses obvious secret patterns |
| `skills/report/scripts/report.sh` | Finds a Python 3 that runs and starts `report.py` with it |
| `skills/report/scripts/report.py` | Reads the local run records. It writes nothing |

The plugin has no telemetry. Run records stay in the plugin's local data folder. For isolation beyond the guard, use Claude Code's sandbox (`/sandbox`).

## Supported versions

Only the latest release gets security fixes.
