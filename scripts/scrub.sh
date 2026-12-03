#!/usr/bin/env bash
# Scan the repo for public (scrub/banned.txt) and private patterns.
# --commits <range> also scans commit messages; --history <range> also scans every line
# those commits added, so text deleted later is still caught before the history goes public.
# Exit 0 clean, 1 on any hit, 2 on a usage or config error.
# Private hits never print the matched text, only the pattern number.
set -euo pipefail

usage() {
  echo "usage: scripts/scrub.sh [--commits <range>] [--history <range>] [--private <file>] [--require-private]" >&2
  exit 2
}
die() { echo "scrub: $*" >&2; exit 2; }

range="" history="" private="" require_private=0
while (($#)); do
  case $1 in
    --commits) [[ $# -ge 2 ]] || usage; range=$2; shift 2 ;;
    --history) [[ $# -ge 2 ]] || usage; history=$2; shift 2 ;;
    --private) [[ $# -ge 2 ]] || usage; private=$2; shift 2 ;;
    --require-private) require_private=1; shift ;;
    *) usage ;;
  esac
done
[[ ${GITHUB_REF:-} == refs/heads/main ]] && require_private=1

root=$(git rev-parse --show-toplevel)
cd "$root"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Private list source order: --private, $MALTAR_SCRUB_PRIVATE (content), default file.
if [[ -n $private ]]; then
  [[ -r $private ]] || die "cannot read private list $private"
elif [[ -n ${MALTAR_SCRUB_PRIVATE:-} ]]; then
  printf '%s\n' "$MALTAR_SCRUB_PRIVATE" > "$tmp/private"
  private=$tmp/private
elif [[ -r $HOME/.config/maltar/scrub-private.txt ]]; then
  private=$HOME/.config/maltar/scrub-private.txt
fi

# load_patterns <file> <array-name>: entries are "<line number><TAB><ERE>".
load_patterns() {
  local -n out=$2
  local n=0 line
  out=()
  while IFS= read -r line || [[ -n $line ]]; do
    n=$((n + 1))
    line=${line%$'\r'}
    [[ -z $line || $line == \#* ]] && continue
    out+=("$n"$'\t'"$line")
  done < "$1"
}

public=() private_pats=()
load_patterns scrub/banned.txt public
[[ -n $private ]] && load_patterns "$private" private_pats
if ((${#private_pats[@]} == 0)); then
  ((require_private)) && die "private list missing or empty, failing closed"
  echo "scrub: warning: no private list, running public patterns only" >&2
fi

# Allowlist: <path-glob><TAB><ERE><TAB># reason
allow_globs=() allow_res=()
n=0
while IFS= read -r line || [[ -n $line ]]; do
  n=$((n + 1))
  line=${line%$'\r'}
  [[ -z $line || $line == \#* ]] && continue
  IFS=$'\t' read -r glob re reason <<< "$line"
  [[ -n ${glob:-} && -n ${re:-} && ${reason:-} =~ ^#\ *[^[:space:]] ]] \
    || die "scrub/allow.txt:$n: entry needs <path-glob><TAB><ERE><TAB># reason"
  allow_globs+=("$glob")
  allow_res+=("$re")
done < scrub/allow.txt

hits=0

# scan_list <label> <file> <public|private> <entries...>: print each hit.
# A private hit prints only its pattern number, never the pattern or the text.
# With $nolines set, print one line per pattern as "<label>: <pattern> in <path>".
nolines="" where=""
scan_list() {
  local label=$1 src=$2 kind=$3 entry num pat out rc lineno
  shift 3
  for entry in "$@"; do
    num=${entry%%$'\t'*}
    pat=${entry#*$'\t'}
    out=$(grep -nIEi -e "$pat" -- "$src") && rc=0 || rc=$?
    if ((rc == 2)); then
      [[ $kind == public ]] && die "invalid pattern in scrub/banned.txt:$num"
      die "invalid private pattern #$num"
    fi
    ((rc == 0)) || continue
    if [[ -n $nolines ]]; then
      hits=$((hits + 1))
      if [[ $kind == public ]]; then echo "$label: $pat in $where"
      else echo "$label: private pattern #$num in $where"; fi
      continue
    fi
    while IFS= read -r lineno; do
      hits=$((hits + 1))
      if [[ $kind == public ]]; then
        echo "$label:${lineno%%:*}: $pat"
      else
        echo "$label:${lineno%%:*}: private pattern #$num"
      fi
    done <<< "$out"
  done
}
scan() {
  scan_list "$1" "$2" public ${public[@]+"${public[@]}"}
  scan_list "$1" "$2" private ${private_pats[@]+"${private_pats[@]}"}
}

# Tracked plus untracked-not-ignored files, excluding scrub/.
mapfile -d '' files < <(git ls-files -z; git ls-files -z --others --exclude-standard)
# allowed <path> <file>: set src to <file>, or to a copy with allowlisted matches for <path> removed.
allowed() {
  local i
  src=$2
  for i in "${!allow_globs[@]}"; do
    # shellcheck disable=SC2053  # the glob is meant to match
    if [[ $1 == ${allow_globs[$i]} ]]; then
      [[ $src == "$2" ]] && cp -- "$2" "$tmp/allowed"
      sed -E -i "s"$'\x01'"${allow_res[$i]}"$'\x01\x01'"gI" "$tmp/allowed" \
        || die "invalid ERE in scrub/allow.txt for $1"
      src=$tmp/allowed
    fi
  done
}

for f in "${files[@]}"; do
  [[ $f == scrub/* || $f == .git/* || ! -f $f ]] && continue
  allowed "$f" "$f"
  scan "$f" "$src"
done

if [[ -n $range ]]; then
  shas=$(git rev-list "$range") || die "bad commit range $range"
  for sha in $shas; do
    git log -1 --format=%B "$sha" > "$tmp/msg"
    scan "commit ${sha:0:12}" "$tmp/msg"
  done
fi

# Added lines per commit, grouped by the file they were added to (scrub/ excluded, as above).
if [[ -n $history ]]; then
  shas=$(git rev-list --reverse "$history") || die "bad commit range $history"
  nolines=1
  for sha in $shas; do
    rm -rf "$tmp/added"; mkdir "$tmp/added"
    git log -p --no-color --format= -1 "$sha" | awk -v dir="$tmp/added" '
      # A "+++ " line is a file header only right after a "--- " line; git adds a tab after names with spaces.
      /^\+\+\+ / && prev ~ /^--- / { path = substr($0, 5); sub(/^b\//, "", path); sub(/\t$/, "", path)
                     if (out != "") close(out); n++; out = dir "/" n
                     print path > (out ".path"); close(out ".path"); prev = $0; next }
      /^\+/ && out != "" { print substr($0, 2) >> out }
      { prev = $0 }'
    for pf in "$tmp/added"/*.path; do
      [[ -e $pf ]] || continue
      where=$(cat "$pf")
      [[ $where == scrub/* || $where == /dev/null || ! -f ${pf%.path} ]] && continue
      allowed "$where" "${pf%.path}"
      scan "commit $(git rev-parse --short "$sha")" "$src"
    done
  done
  nolines=""
fi

if ((hits)); then
  echo "scrub: $hits hit(s)" >&2
  exit 1
fi
echo "scrub: clean" >&2
