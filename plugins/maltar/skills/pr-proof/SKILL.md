---
name: pr-proof
description: Adds a "## Proof" section to a GitHub pull request so a reviewer can see the change works without building the branch: red-then-green test output for fixes, evidence per acceptance criterion for features, before/after screenshots for visual changes, command output for backend or config. Saves to tmp/ when the repo is not on GitHub. Use when opening any PR from `maltar:work`, or when the user asks for PR proof, evidence, screenshots, or a before and after on a PR.
allowed-tools: Bash, Read, Write, Edit, Skill, Bash(${CLAUDE_PLUGIN_ROOT}/skills/pr-proof/scripts/*)
---

# PR proof

Every PR carries a `## Proof` section: evidence a reviewer can check without running anything. Anthropic's Claude Code guidance puts it this way: "Have Claude show evidence rather than asserting success: the test output, the command it ran and what it returned, or a screenshot of the result. Reviewing evidence is faster than re-running the verification yourself."

A description of a check is not proof. "Tests pass" is a claim. The runner's output, the command, and the commit it ran on together make proof.

## 1. Pick the evidence

Pick every row that applies. A visual bug fix gets both the bug-fix row and the visual row.

| Change | Evidence in `## Proof` |
|---|---|
| Bug fix | **Red, then green.** The same check run on the base branch (fails) and on the PR branch (passes), with the command and both outputs. When `maltar:diagnose` ran, its failing check is this check. |
| Feature | One table row per acceptance criterion: criterion, how it was checked, result. Each result links to the test by `path:line` or points to pasted output. |
| Visual (layout, styling, copy) | Before/after screenshots and measured values. Follow [visual.md](${CLAUDE_SKILL_DIR}/visual.md) and capture "before" first, since it cannot be recovered later. |
| Backend, API, data | The request and response, or the resulting state read back from the system itself (the row, the status code, the count). |
| Config, build, deploy | The command and its output, or a checksum comparison. |
| Refactor (behavior must not change) | **Sameness, not a demo.** The tests pass before and after (the same command on the base and on the branch, both outputs), and the public interface has no diff. Per the refactor rule in `${CLAUDE_PLUGIN_ROOT}/skills/work/artifacts.md`. |
| Anything you could not check | A plain sentence under **Not verified** saying what and why. |

**One check per claim, the cheapest one that would fail if the claim were false.** List what the PR claims, then give each claim one piece of evidence:

- A claim already covered gets nothing more. A second kind of evidence for the same claim, such as an HTTP call through the same handler a test already exercises, costs tokens and reviewer time and proves nothing new.
- A claim no check covers gets the cheapest real check, or a line under **Not verified**. Look hardest at the seams between pieces: a route that is mounted, a job that is scheduled, a listener that is started, a setting that is read. Tests that call a function directly pass even when nothing calls that function.
- A result only counts when it tells pass from fail. A `400` from a new endpoint proves it is mounted only next to the `404` an unknown path gets.

Gather evidence against local or mocked endpoints first, per the mocks-first rule in `${CLAUDE_PLUGIN_ROOT}/skills/work/artifacts.md`. A check that would send an email, take a payment or fire a webhook goes through `maltar:work`'s Ops track behind approve-action, as the last resort.

Behaviour with no visual difference (a tap that now navigates, a value that now saves) gets a capture of the *result*, and a sentence saying the capture shows the outcome rather than the change.

### The script checks the type

Picking the rows is your judgment, and the script checks the two picks that can be read from the PR itself. It refuses to post when the proof does not match the change:

| The PR | Owes | Settled by |
|---|---|---|
| Title starts with `fix` | Red, then green | A `<summary>Before ...` block and a `<summary>After ...` block |
| Changes a UI file (`.tsx`, `.jsx`, `.vue`, `.svelte`, `.astro`, `.html`, `.css`, `.scss`, `.sass`, `.less`; tests, stories and fixtures do not count) | A before and an after screenshot from the running app, taken with Playwright for web or from the emulator or device for mobile, per [visual.md](${CLAUDE_SKILL_DIR}/visual.md) | Two images, one with `before` and one with `after` in its alt text or path. One image alone is refused: it shows a screen, not a change |
| Any PR | The **Not verified** line | `**Not verified:**`, with `Nothing` when every claim was checked |

A row is also settled by naming the gap under **Not verified**: the failing check that could not be run, or the screenshot that was not taken and why. Use this for a UI file only when the change shows nothing a reviewer could see, or when no browser or device could run. A change a reviewer needs to see gets the real screenshots. A screen that is new has no before: attach the after image and say under Not verified that there is no before screenshot because the screen is new. Test output and API responses prove behaviour, and they never stand in for a picture of a screen that changed. The check does not accept a claim made anywhere else in the section. This is the only way past a row, on purpose: a UI file whose change shows nothing on screen is common, and one honest sentence costs less than a screenshot that proves nothing.

The check is a floor. It cannot tell that a backend change needs its state read back, or that a screenshot shows the right screen. Those rows are still yours to pick.

To run only this check, with no GitHub call: `post-proof.sh <proof.md> --check "<pr title>" <file listing the changed paths>`.

## 2. Capture it

- Run each check yourself and keep the real output. Trim it to the lines that matter. Never summarize or retype it.
- Record the short SHA each run used (`git rev-parse --short HEAD`). For red then green, the red run is on the base branch, or on the branch with the fix stashed.
- **Redact before writing.** Pasted output is where secrets and customer data leak into a PR. Replace tokens, keys, emails and personal data with `<redacted>`. The script refuses to post obvious secret patterns, but it is only a backstop.

## 3. Write the section

Write it to `<project-root>/tmp/pr-proof/proof.md`. The first line must be exactly `## Proof`. Use `###` for anything inside it, because the script treats the next `## ` heading as the end of the section.

````markdown
## Proof

**What this proves:** <one sentence, the behaviour now true>
**How to re-run:** `<exact command>`
**Check first:** <what the reviewer still has to judge or test by hand, usually the Not verified list. "Nothing" when everything ran>
**Merge risk:** <Reversible or One-way>. <Blast radius: what breaks, and for whom, if this is wrong>

### <Subject, e.g. "Checkout rejects an expired card">

<details><summary>Before, on <base> @ <sha>: 1 failed</summary>

```
<trimmed runner output>
```
</details>

<details><summary>After, on <branch> @ <sha>: 1 passed</summary>

```
<trimmed runner output>
```
</details>

**Not verified:** <list, or "Nothing">
````

Put the one-line result in the `<summary>`, so a skimming reviewer reads the verdict without expanding anything. For a feature, use a criteria table in place of the details pair. For visual work, add the block from [visual.md](${CLAUDE_SKILL_DIR}/visual.md) step 6.

**Merge risk** tells the reviewer how careful to be. A change is **Reversible** when reverting the commit and redeploying puts everything back. It is **One-way** when a revert leaves something behind: a data migration or deletion, a changed public API or webhook contract, messages already sent, or state written to an outside system. Name the blast radius in a few words, such as "checkout for all users" or "one admin report". A one-way change says what the way back is, or that there is none.

**Not verified** is never left out. An unverified change described as verified is worse than no proof.

## 4. Post it, or save it

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/pr-proof/scripts/post-proof.sh" <project-root>/tmp/pr-proof/proof.md [--pr <number>]
```

Run it after the PR exists. It prints one result line, and that line goes in the reply to the user. The script needs only `gh`, git and standard shell tools.

| Result | Meaning |
|---|---|
| `ok    proof posted[ with N image(s)]: <pr url>` | Posted to the PR's body through the API, then read back from GitHub and confirmed. It replaces any earlier `## Proof` section and leaves the rest of the body alone. Running it again after new evidence is safe. |
| `ok    proof posted without images (gh <ver> ...)` plus `todo` lines | gh is older than 2.99.0, so the images could not be uploaded. The text is posted with each image shown as its path. **For a UI change this is not attached proof.** Stop, say so, and do not report the PR ready until the images are in it: either the user upgrades gh to 2.99.0 or newer (`gh --version`) and the script runs again, or the user drags the `todo` files in by hand and confirms. Why: a UI PR was reported proven while its screenshots sat on disk, and the reviewer opened a PR with no pictures. |
| `saved <path>  (not posted: <reason>)` | The repo is not on GitHub, `gh` is not signed in, or no PR is open yet. The proof is in `<project-root>/tmp/pr-proof/`. Give the user the path and the reason. If the reason is "no PR open", open the PR and run the script again. |
| `FAIL  the proof does not match the change: ...` | The PR owes a kind of evidence the proof neither shows nor admits is missing. Each line names the kind and what settles it. Capture that evidence, or state the gap under **Not verified**, and re-run. Never reword the proof just to pass. |
| `FAIL  ...` | It stopped: a possible secret, a malformed file, or a read-back that did not match. Fix the cause and re-run. Do not report the proof as attached. |

Use the script rather than `gh pr edit --body-file`. That command fails silently on repos that emit the Projects-classic deprecation warning, leaving the body untouched.

## Checklist

- [ ] Every applicable row from step 1 has evidence, including red then green for a bug fix
- [ ] Each claim has one check that would fail if it were false, or a Not verified line. No claim is proven twice, and the seams (routes, jobs, listeners, settings) are covered
- [ ] Real output, trimmed, with the SHA and command, never a summary
- [ ] Secrets and personal data redacted
- [ ] `**Not verified:**` present
- [ ] `**Merge risk:**` names Reversible or One-way and the blast radius
- [ ] Visual work: [visual.md](${CLAUDE_SKILL_DIR}/visual.md) followed, images in `tmp/` and not committed, and referenced as `![alt](tmp/...)` so the script uploads them
- [ ] `post-proof.sh` printed `ok` with the PR URL, or `saved` with a path and reason, and that line is in the reply
- [ ] Visual work: the images are in the PR itself, not only on disk. "Posted without images" means not done
