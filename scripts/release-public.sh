#!/usr/bin/env bash
# Export a tagged release to the public repository as one commit on its main branch.
#
#   scripts/release-public.sh <tag> <public-repo> [--push]
#
# <public-repo> is a git URL or path. The export is `git archive <tag>`, so every
# path marked export-ignore in .gitattributes (specs/) stays private. The exported
# tree is scrubbed with the private list required before it is committed.
# Without --push the commit is built in a temp clone and its path is printed;
# nothing leaves the machine. With --push, the commit and the tag go to the
# public repository's main branch in one atomic push.
# Needs bash 4.4 or later, because scripts/scrub.sh does.
set -euo pipefail

die() { echo "release-public: $*" >&2; exit 1; }
[ $# -ge 2 ] || die "usage: scripts/release-public.sh <tag> <public-repo> [--push]"
tag=$1 public=$2 push=0
[ "${3:-}" = --push ] && push=1
{ [ "${BASH_VERSINFO[0]}" -gt 4 ] || { [ "${BASH_VERSINFO[0]}" -eq 4 ] && [ "${BASH_VERSINFO[1]}" -ge 4 ]; }; } ||
  die "needs bash 4.4 or later for scripts/scrub.sh (this is $BASH_VERSION; on macOS: brew install bash)"

root=$(git rev-parse --show-toplevel)
cd "$root"
git rev-parse -q --verify "refs/tags/$tag^{commit}" >/dev/null || die "no tag $tag"

work=$(mktemp -d "${TMPDIR:-/tmp}/maltar-release.XXXXXX")
keep=0
trap '[ "$keep" = 1 ] || rm -rf "$work"' EXIT
out=$(git clone -q "$public" "$work" 2>&1) || die "cannot clone $public: $out"
git -C "$work" ls-remote --exit-code origin "refs/tags/$tag" >/dev/null 2>&1 &&
  die "the public repository already has $tag"

# Build on the public main branch, whatever the clone checked out. An empty
# repository starts main fresh; one with branches but no main is refused.
if git -C "$work" ls-remote --exit-code --heads origin main >/dev/null 2>&1; then
  git -C "$work" fetch -q origin main
  git -C "$work" checkout -q -B main FETCH_HEAD
elif [ -n "$(git -C "$work" ls-remote --heads origin)" ]; then
  die "the public repository has branches but no main"
else
  git -C "$work" checkout -q --orphan main
fi

# Replace the public tree with the tagged one, keeping only its .git.
git -C "$work" rm -rq --ignore-unmatch . >/dev/null
git archive --format=tar "$tag" | tar -x -C "$work"
[ ! -e "$work/specs" ] || die "specs/ was exported; check .gitattributes"

# Add every exported file, whatever ignore rules this machine has, then check the
# commit holds exactly what the archive held.
git -C "$work" -c core.excludesFile=/dev/null add -A --force
diff <(git archive --format=tar "$tag" | tar -t | grep -v '/$' | sort) \
     <(git -C "$work" ls-files | sort) >/dev/null ||
  die "the staged files differ from the archive of $tag"

( cd "$work" && bash scripts/scrub.sh --require-private ) || die "scrub failed on the export, nothing committed"
if git -C "$work" diff --cached --quiet && git -C "$work" rev-parse -q --verify HEAD >/dev/null; then
  die "$tag has the same files as the public main (only private paths changed), so there is nothing to publish"
fi
git -C "$work" commit -q -m "Release $tag"

# Keep an annotated tag's message.
if [ "$(git cat-file -t "$tag")" = tag ]; then
  git -C "$work" tag -a "$tag" -m "$(git tag -l --format='%(contents)' "$tag")"
else
  git -C "$work" tag "$tag"
fi

if [ "$push" = 1 ]; then
  git -C "$work" push --atomic -q origin HEAD:refs/heads/main "refs/tags/$tag"
  echo "pushed   $tag to $public"
else
  keep=1
  echo "built    $tag in $work (not pushed; add --push to publish)"
fi
