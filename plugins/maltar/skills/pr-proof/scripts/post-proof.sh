#!/usr/bin/env bash
# Post a "## Proof" section to the current branch's GitHub PR, replacing any earlier one,
# then read the body back from GitHub to confirm it landed. When the repo is not on GitHub,
# gh is not signed in, or no PR exists yet, save the proof to <project-root>/tmp/pr-proof/ instead.
#   post-proof.sh <proof.md> [--pr <number>]
#   post-proof.sh <proof.md> --check <pr-title> <changed-files-list>   (type check only, offline)
# <proof.md> must start with the line "## Proof".
# Before posting, the proof is checked against the PR itself: its title and its changed files decide
# which kinds of evidence are owed, and a proof that neither shows one nor admits the gap is refused.
# Needs only gh, git and standard POSIX tools (sed, awk, grep, diff). No sed -i, so BSD sed works too.
# Runs on bash 3.2 (macOS): empty arrays expand as ${a[@]+"${a[@]}"} under set -u.
set -euo pipefail

die()  { printf 'FAIL  %s\n' "$*" >&2; exit 1; }
ok()   { printf 'ok    %s\n' "$*"; }

proof="${1:-}"
[[ -n "$proof" && -f "$proof" ]] || die "usage: post-proof.sh <proof.md> [--pr <number>]"
pr=""
if [[ "${2:-}" == "--pr" ]]; then pr="${3:?--pr needs a number}"; fi
[[ "$(head -1 "$proof")" == "## Proof" ]] || die "$proof must start with the line '## Proof'"

# The evidence must match the change. What is owed comes from the PR, not from the author's choice:
#   a "fix" title        owes a Before and an After run (red, then green)
#   a changed UI file    owes a before and an after image (screenshots from a running browser or device)
# Either is also settled by saying so under **Not verified:**, because a stated gap is honest and a
# missing one is not. Every problem is listed at once, so one re-run can fix them all.
UI_FILES='\.(tsx|jsx|vue|svelte|astro|html|css|scss|sass|less)$'
NOT_UI='(\.|/)(test|spec|stories)\.|(^|/)(__tests__|__mocks__|fixtures)/'
check_types() {  # check_types <pr-title> <changed-files-list>
  local title="$1" files="$2" nv ui imgs problems=""
  if ! grep -q '^\*\*Not verified:\*\*' "$proof"; then
    die "$proof has no '**Not verified:**' line. Add it, with 'Nothing' when every claim was checked"
  fi
  nv="$(awk '/^\*\*Not verified:\*\*/ {on=1} on' "$proof")"

  if grep -qiE '^fix(\(|:|!)' <<<"$title"; then
    if ! { grep -q '<summary>Before' "$proof" && grep -q '<summary>After' "$proof"; } \
      && ! grep -qiE 'red run|failing (check|test|run)|before run|reproduc' <<<"$nv"; then
      problems+="
      bug fix (title '$title'): needs red then green, a '<summary>Before ...' and a '<summary>After ...' block with real output. If the failing run could not be captured, say so under Not verified (name the 'failing check')."
    fi
  fi

  ui="$(grep -E "$UI_FILES" "$files" | grep -vE "$NOT_UI" || true)"
  if [[ -n "$ui" ]]; then
    # A lone "after" shows a screen, not a change, so the pair is owed: one image named before, one after.
    imgs="$(grep -oE '!\[[^]]*\]\([^)[:space:]]+\)' "$proof" || true)"
    if ! { grep -qi 'before' <<<"$imgs" && grep -qi 'after' <<<"$imgs"; } \
      && ! grep -qiE 'screenshot|browser|rendered|on a device|emulator' <<<"$nv"; then
      problems+="
      visual ($(wc -l <<<"$ui" | tr -d ' ') UI file(s), first: $(head -1 <<<"$ui")): needs a before and an after screenshot from the running app (Playwright for web, the emulator or device for mobile), added as two images named before and after, per visual.md. If the change shows nothing on screen or could not be captured, say so under Not verified (name the 'screenshot')."
    fi
  fi

  [[ -z "$problems" ]] || die "the proof does not match the change:$problems"
}

if [[ "${2:-}" == "--check" ]]; then
  [[ -n "${3:-}" && -f "${4:-}" ]] || die "usage: post-proof.sh <proof.md> --check <pr-title> <changed-files-list>"
  check_types "$3" "$4"
  ok "proof matches the change"
  exit 0
fi

# Proof bodies carry pasted command output, the likeliest place for a secret to leak into a PR.
# Print line numbers only, so the check itself never echoes the secret into a log.
hits="$(grep -nE 'sk_live_|rk_live_|ghp_|github_pat_|xox[bp]-|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY|(password|passwd|secret|token)=[^[:space:]]+' "$proof" | cut -d: -f1 | paste -sd, - || true)"
[[ -z "$hits" ]] || die "possible secret in $proof at line(s) $hits. Redact it, then re-run"

root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
branch="$(git branch --show-current 2>/dev/null || true)"

save_local() {  # save_local <reason>
  local dir="$root/tmp/pr-proof" name
  name="${branch:-no-branch}"
  mkdir -p "$dir"
  local out="$dir/${name//\//-}-proof.md"
  cp "$proof" "$out"
  printf 'saved %s  (not posted: %s)\n' "$out" "$1"
  exit 0
}

git rev-parse --git-dir >/dev/null 2>&1 || save_local "not a git repo"
remote="$(git remote get-url origin 2>/dev/null)" || save_local "no origin remote"
[[ "$remote" =~ github\.com[:/] ]] || save_local "origin is not GitHub ($remote)"
command -v gh >/dev/null || save_local "gh is not installed"
gh auth status >/dev/null 2>&1 || save_local "gh is not signed in"

if [[ -z "$pr" ]]; then
  pr="$(gh pr view --json number --jq .number 2>/dev/null)" || save_local "no PR open for branch '$branch'"
fi
repo="$(gh pr view "$pr" --json url --jq .url | sed -E 's#https://github.com/([^/]+/[^/]+)/pull/.*#\1#')"
url="https://github.com/$repo/pull/$pr"

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
tr -d '\r' <"$proof" >"$tmp/proof.md"

# Local images referenced as ![alt](path), path relative to the project root or absolute.
images=()
while IFS= read -r img; do
  [[ "$img" =~ ^https?:// ]] && continue
  [[ -f "$root/$img" || -f "$img" ]] || die "image referenced in $proof not found: $img"
  images+=("$img")
done < <(grep -oE '!\[[^]]*\]\([^)[:space:]]+\)' "$tmp/proof.md" | sed -E 's/.*\(([^)]+)\)$/\1/' | sort -u)

# gh uploads images to GitHub's own hosting from 2.99.0 (gh pr edit --attach), with no commit.
gh_ver="$(gh --version | head -1 | awk '{print $3}')"
can_attach=0
# Numeric compare in awk, not sort -V, which not every BSD sort has.
awk -v v="$gh_ver" 'BEGIN { split(v, a, "."); exit !((a[1] * 1e6 + a[2] * 1e3 + a[3]) >= 2099000) }' && can_attach=1
if (( ${#images[@]} && ! can_attach )); then
  # Too old to upload: post the text, turn each image into its path so nothing renders broken.
  sed -E 's#!\[([^]]*)\]\(([^)[:space:]]+)\)#`\2` (\1, attach by hand: gh '"$gh_ver"' cannot upload)#g' "$tmp/proof.md" >"$tmp/proof.sed"
  mv "$tmp/proof.sed" "$tmp/proof.md"
fi

gh api "repos/$repo/pulls/$pr/files" --paginate --jq '.[].filename' >"$tmp/files.txt"
check_types "$(gh api "repos/$repo/pulls/$pr" --jq .title)" "$tmp/files.txt"

gh api "repos/$repo/pulls/$pr" --jq '.body // ""' | tr -d '\r' >"$tmp/old.md"

# Drop any earlier "## Proof" section (up to the next "## " heading), then append the new one.
# Everything else in the body, including images dragged in by hand, stays as it was.
awk '/^## Proof[[:space:]]*$/ {skip=1; next} skip && /^## / {skip=0} !skip' "$tmp/old.md" >"$tmp/new.md"
sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' "$tmp/new.md" >"$tmp/new.sed"   # trim trailing blank lines
mv "$tmp/new.sed" "$tmp/new.md"
{ [[ -s "$tmp/new.md" ]] && printf '\n'; cat "$tmp/proof.md"; } >>"$tmp/new.md"

if (( ${#images[@]} && can_attach )); then
  # --attach rewrites each local path in the body to its uploaded URL. gh resolves the paths from
  # the project root, the same base the body uses. The read-back below catches the silent failure
  # gh pr edit has on repos that emit the Projects-classic warning.
  args=(); for img in ${images[@]+"${images[@]}"}; do args+=(--attach "$img"); done
  ( cd "$root" && gh pr edit "$pr" --repo "$repo" --body-file "$tmp/new.md" ${args[@]+"${args[@]}"} >/dev/null ) \
    || printf 'WARN  gh pr edit exited non-zero, checking the live body\n' >&2
else
  # gh pr edit --body-file fails silently on repos that emit the Projects-classic warning, so use the API.
  gh api -X PATCH "repos/$repo/pulls/$pr" -F "body=@$tmp/new.md" --jq .html_url >/dev/null
fi

# Confirm from GitHub itself, not from an exit code. Image URLs are masked before comparing,
# because gh swaps the local paths for uploaded URLs.
gh api "repos/$repo/pulls/$pr" --jq '.body // ""' | tr -d '\r' >"$tmp/live.md"
awk '/^## Proof[[:space:]]*$/ {on=1} on && /^## / && !/^## Proof/ {on=0} on' "$tmp/live.md" >"$tmp/live-proof.md"
count="$(grep -c '^## Proof[[:space:]]*$' "$tmp/live.md" || true)"
[[ "$count" == 1 ]] || die "live body has $count '## Proof' sections, expected 1: $url"
norm() { sed -E 's#(!\[[^]]*\]\()[^)]*\)#\1IMG)#g' "$1" | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}'; }
diff -q <(norm "$tmp/live-proof.md") <(norm "$tmp/proof.md") >/dev/null \
  || die "live Proof section does not match $proof: $url"
for img in ${images[@]+"${images[@]}"}; do
  if (( can_attach )) && grep -qF "]($img)" "$tmp/live-proof.md"; then
    die "image not uploaded, the body still points at the local path $img: $url"
  fi
done

if (( ${#images[@]} && ! can_attach )); then
  ok "proof posted without images (gh $gh_ver, --attach needs 2.99.0+): $url"
  printf 'todo  drag into the PR by hand: %s\n' ${images[@]+"${images[@]}"}
else
  if (( ${#images[@]} )); then ok "proof posted with ${#images[@]} image(s): $url"; else ok "proof posted: $url"; fi
fi
