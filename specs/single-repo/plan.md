# Develop in this repository, retire the private mirror

## Status

**State:** in progress
**Updated:** 2026-12-09
**Now:** Waiting for the maintainer to merge #11, then #12.
**Done:** PR 1 is #11 and PR 2 is #12, both green in CI. `main` is protected with `check` required, admins included. Private issue 39 is now #13, and private PR 40 is closed. Compared the two repositories. Public `main` has the same files as the private `main`, except 13 planning files in `specs/` and `doc/`. Checked those 13 against the private list: none matches.
**Next:** After both merge: archive the private repository (its own approval), then close #6.
**Blockers:** None.
**Notes:** Nothing is pushed yet. A review of PR 1 found that the planning files name private repositories, pages and machines, that the CI scrub runs only after a push has already made text public, and that a private issue cannot be moved to a public repository. Public `main` has no branch protection. CI already has the `MALTAR_SCRUB_PRIVATE` secret.

Issue: #6.

## Changes after review (12/09/2026)

1. **Clean the planning files before they are published.** Replace the private repository's names and URLs, private PR numbers and commit hashes, a private page ID, machine names and the maintainer's private agent names with neutral wording. The old private PR numbers in `CHANGELOG.md` and `plugins/maltar/evals/HISTORY.md` become "private PR 27" and so on, because this repository will soon have its own #27.
2. **Scrub before anything is public.** A push to a public repository publishes it, even if CI fails later. Before every push, the maintainer runs `scripts/scrub.sh --require-private --history origin/main..HEAD`, and CONTRIBUTING says so. In CI, the PR scrub also checks each commit's added lines (`--history`), and requires the private list on PRs from this repository.
3. **Protect `main` before PR 1 merges**, not after, because the docs in PR 1 say `main` is protected.
4. **Recreate private issue 39 here** with a link back. GitHub cannot move an issue from a private repository to a public one.
5. **PR 2 builds on PR 1.** It is rebased onto PR 1's branch, and its new init tests move into `scripts/test-init.sh`. It opens against PR 1's branch, then moves to `main` once PR 1 is merged.
6. **Smaller:** drop the three `allow.txt` entries, which the scrub does not need, and commit the test file rename on its own so its history follows.

## Approach

Two PRs on this repository, then three changes to GitHub settings, each approved on its own.

### PR 1: one repository

- **Planning files.** Bring over the version plans and reviews: `specs/v0.2`, `specs/v0.3`, `specs/v0.4`, `specs/tollgate-v1` and `specs/prelaunch-review`, except `sources/market.md`.
- **Left out:** the launch drafts (`specs/launch/`), the private work log (`doc/tracker.md`) and the competitor review (`specs/prelaunch-review/sources/market.md`), which is sales positioning rather than design. Issue #6 asks for launch drafts and personal notes to stay out of every repository.
- **Export removed.** Delete `.gitattributes` (it only holds the two export-ignore lines) and `scripts/release-public.sh`. Remove the release tests and rename `scripts/test-init-release.sh` to `scripts/test-init.sh`, updating CI, CONTRIBUTING and the authoring checklist.
- **Docs.** CONTRIBUTING describes pull requests merged here. The changelog notes the change under `[Unreleased]`. Drop the `scrub/allow.txt` entries that named the private repository.

### PR 2: stack rules

The six commits of private PR 40 are brought over by cherry-pick, so their history and messages show here. The proof is posted again on the new PR. Its plan file, `specs/stack-rules/plan.md`, comes along.

### GitHub changes, each with its own approval

1. **Protect `main`:** pull requests required, and the CI job `check` (which runs the scrub) must pass. No required reviewers, because there is one maintainer.
2. **Recreate private issue 39 here**, with a link back, because GitHub cannot move an issue from a private repository to a public one. Close private PR 40 with a link to PR 2.
3. **Archive the private repository**, only after both PRs are merged and `main` is protected. Archiving makes it read-only and can be undone in its settings.

### Local

Work moves to a clone of this repository. Local clones of the private repository are left alone.

## Not in this run

- Releasing v0.7.0, a separate approval. The triage case `07-subscription-billing` still needs its fix first. The private log from 12/03/2026 says the grader accepts only Full, while the plugin answers Full or Project.
- Rewriting the old changelog entries that mention the export. They describe what each release did at the time.

## Tasks

1. [x] PR 1: files, export removal, test rename, docs
2. [x] Verify: tests, scrub with the private list, plugin validate
3. [x] Review by `maltar:code-reviewer`, then open PR 1 with proof
4. [x] PR 2: cherry-pick, verify, open with proof
5. [x] Protect `main` (approve-action)
6. [x] Recreate private issue 39 here, close private PR 40 (approve-action)
7. [ ] After you merge both PRs: archive the private repository (approve-action)
