#!/usr/bin/env bash
# Set up maltar in a project.
#
#   init.sh plan  [project-dir]           one line per target: create|same|differs <path>,
#                                         plus a unified diff for each differs, after a
#                                         "note:" line when the file is a symlink
#   init.sh apply <project-dir> <target>...
#                                         write only the named targets. A target named
#                                         <path>.maltar-new writes the new content beside
#                                         the file instead of over it
#
# MALTAR_SPECS=local adds specs/ to .gitignore, for a team that keeps maltar's
# specs and plans out of git.
#
# Nothing is written by plan, and apply skips any target whose content is already current.
set -euo pipefail
shopt -s inherit_errexit 2>/dev/null || true  # bash 4.4+, absent on macOS bash 3.2

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# scripts/ is inside init/, inside skills/, inside the plugin root.
PLUGIN_ROOT=${CLAUDE_PLUGIN_ROOT:-$(cd "$SCRIPT_DIR/../../.." && pwd)}
ROUTING_DEFAULT="$PLUGIN_ROOT/skills/work/routing.default.md"
TEMPLATES="$SCRIPT_DIR/../templates"
[ -f "$ROUTING_DEFAULT" ] || { echo "init.sh: routing default not found at $ROUTING_DEFAULT" >&2; exit 1; }
MARKETPLACE=maltar-designs
BEGIN='<!-- maltar:begin -->'
END='<!-- maltar:end -->'
RULES=(security testing code-quality git)

TARGETS=(CLAUDE.md)
for r in "${RULES[@]}"; do TARGETS+=(".claude/rules/maltar-$r.md"); done
TARGETS+=(.claude/maltar/routing.md .claude/settings.json .gitignore)

# AGENTS.md is a target only in a project that already has one, and only when it is
# a separate file: a CLAUDE.md linked to it already carries the maltar section.
add_agents_target() { # project
  [ -f "$1/AGENTS.md" ] && ! [ "$1/CLAUDE.md" -ef "$1/AGENTS.md" ] && TARGETS+=(AGENTS.md)
  return 0
}

die() { echo "init.sh: $*" >&2; exit 1; }

if command -v jq >/dev/null 2>&1; then JSON=jq
elif command -v python3 >/dev/null 2>&1; then JSON=python3
else die "needs jq or python3 for the settings merge"; fi

# Read a top-level string field from a JSON file.
json_field() { # file key
  if [ "$JSON" = jq ]; then jq -r --arg k "$2" '.[$k] // empty' "$1"
  else python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2],""))' "$1" "$2"; fi
}

# Settings patch from the plugin manifest: marketplace source repo and plugin key.
settings_patch() {
  local manifest="$PLUGIN_ROOT/.claude-plugin/plugin.json" name repo
  [ -f "$manifest" ] || die "plugin manifest not found at $manifest"
  name=$(json_field "$manifest" name)
  repo=$(json_field "$manifest" repository)
  repo=${repo#https://github.com/}; repo=${repo%.git}; repo=${repo%/}
  [ -n "$name" ] && [[ "$repo" == */* ]] || die "plugin.json needs name and a github.com repository"
  printf '{"extraKnownMarketplaces":{"%s":{"source":{"source":"github","repo":"%s"}}},"enabledPlugins":{"%s@%s":true}}\n' \
    "$MARKETPLACE" "$repo" "$name" "$MARKETPLACE"
}

# Print the deep merge of the patch into the current settings file (or {}).
# Prints nothing when the merge leaves the current file's content unchanged.
settings_desired() { # current-file-or-empty patch
  local cur=$1 patch=$2
  if [ "$JSON" = jq ]; then
    local base='{}'
    if [ -n "$cur" ]; then base=$(jq -c . "$cur") || die "$cur is not valid JSON"; fi
    if [ "$(jq -cS --argjson p "$patch" '. * $p' <<<"$base")" = "$(jq -cS . <<<"$base")" ] && [ -n "$cur" ]; then
      return 0
    fi
    jq --argjson p "$patch" '. * $p' <<<"$base"
  else
    python3 - "$cur" "$patch" <<'PY'
import json, sys
cur, patch = sys.argv[1], json.loads(sys.argv[2])
try:
    base = json.load(open(cur)) if cur else {}
except ValueError:
    sys.exit("init.sh: %s is not valid JSON" % cur)
def merge(a, b):
    out = dict(a)
    for k, v in b.items():
        out[k] = merge(out[k], v) if isinstance(v, dict) and isinstance(out.get(k), dict) else v
    return out
merged = merge(base, patch)
if cur and merged == base:
    sys.exit(0)
print(json.dumps(merged, indent=2))
PY
  fi
}

# True when the project has an AGENTS.md that CLAUDE.md does not import outside the
# maltar section. With both files present, Claude reads only CLAUDE.md unless it
# imports AGENTS.md, so the import keeps the team's AGENTS.md loaded.
needs_agents_import() { # project
  [ -f "$1/AGENTS.md" ] || return 1
  [ -f "$1/CLAUDE.md" ] || return 0
  # CLAUDE.md linked to AGENTS.md already loads it; an import would be a self-import.
  [ "$1/CLAUDE.md" -ef "$1/AGENTS.md" ] && return 1
  ! awk -v b="$BEGIN" -v e="$END" '
    index($0, b) == 1 { skip = 1; next }
    skip && index($0, e) == 1 { skip = 0; next }
    !skip && /^@(\.\/)?AGENTS\.md[[:space:]]*$/ { found = 1 }
    END { exit !found }' "$1/CLAUDE.md"
}

# Write the maltar section for <project> to <file>: the template, plus an
# @AGENTS.md import after the begin marker when an existing CLAUDE.md needs one.
write_section() { # project file
  if [ -f "$1/CLAUDE.md" ] && needs_agents_import "$1"; then
    awk -v b="$BEGIN" '{ print } index($0, b) == 1 { print "@AGENTS.md"; print "" }' \
      "$TEMPLATES/claude-md-section.md" >"$2"
  else
    cat "$TEMPLATES/claude-md-section.md" >"$2"
  fi
}

# Print <file> with the maltar section replaced by <section-file>, or appended when
# the file has no section yet, or the section alone when the file does not exist.
merge_section() { # file section-file
  local f=$1 sec=$2
  if [ ! -f "$f" ]; then cat "$sec"
  elif grep -qF "$BEGIN" "$f" && grep -qF "$END" "$f"; then
    awk -v b="$BEGIN" -v e="$END" -v sec="$sec" '
      index($0, b) == 1 && !done { while ((getline l < sec) > 0) print l; skip = 1; next }
      skip && index($0, e) == 1 { skip = 0; done = 1; next }
      !skip { print }' "$f"
  else
    cat "$f"
    [ -s "$f" ] && [ -n "$(tail -c1 "$f")" ] && echo
    [ -s "$f" ] && echo
    cat "$sec"
  fi
}

# Write the AGENTS.md section to <file>: the team rules inline, without their
# frontmatter, for tools that read AGENTS.md rather than .claude/rules/.
write_agents_section() { # file
  {
    echo "$BEGIN"
    echo "## Team rules (maltar)"
    echo
    echo "The same rules as \`.claude/rules/maltar-*.md\`, here for tools that read AGENTS.md (Codex, Cursor, Copilot, Gemini)."
    local r
    for r in "${RULES[@]}"; do
      echo
      # Drop the frontmatter and the blank lines after it, then nest the headings.
      awk 'NR == 1 && /^---$/ { fm = 1; next } fm && /^---$/ { fm = 0; lead = 1; next } fm { next }
        lead && /^$/ { next } { lead = 0; print }' "$TEMPLATES/rules/$r.md" |
        sed 's/^# /### /' || return 1
    done
    echo
    echo "This section is managed by \`/maltar:init\`. Edits between the markers are shown as a diff on the next run."
    echo "$END"
  } >"$1"
}

# Write the desired content of <target> to stdout. For settings.json, empty output
# means the file is already current.
desired() { # project target
  local proj=$1 t=$2 f="$1/$2"
  case "$t" in
    CLAUDE.md)
      write_section "$proj" "$SEC"
      # A new CLAUDE.md would stop Claude reading AGENTS.md, so import it first.
      if [ ! -f "$f" ] && needs_agents_import "$proj"; then printf '@AGENTS.md\n\n'; fi
      merge_section "$f" "$SEC" ;;
    AGENTS.md)
      write_agents_section "$SEC" || return 1
      merge_section "$f" "$SEC" ;;
    .claude/rules/maltar-*.md)
      local r=${t#.claude/rules/maltar-}; cat "$TEMPLATES/rules/$r" ;;
    .claude/maltar/routing.md) cat "$ROUTING_DEFAULT" ;;
    .claude/settings.json)
      local cur=""; [ -f "$f" ] && cur=$f
      settings_desired "$cur" "$(settings_patch)" ;;
    .gitignore)
      # tmp/ always. specs/ too when the team keeps maltar's specs out of git
      # (MALTAR_SPECS=local). A line already there is never removed.
      local miss="" w
      for w in tmp $([ "${MALTAR_SPECS:-}" = local ] && echo /specs); do
        { [ -f "$f" ] && grep -qxE "/?${w#/}/?" "$f"; } || miss="$miss$w/
"
      done
      if [ -f "$f" ]; then cat "$f" || return 1; fi
      if [ -n "$miss" ]; then
        [ -s "$f" ] && [ -n "$(tail -c1 "$f")" ] && echo
        printf '%s' "$miss"
      fi
      return 0 ;;
    *) die "unknown target: $t" ;;
  esac
}

# Print create|same|differs for <target>; leaves the desired content in $2.
status_of() { # project target outfile
  local f="$1/$2"
  # || exit: without inherit_errexit (bash < 4.4) set -e is off in $(...), so check explicitly.
  desired "$1" "$2" >"$3" || exit 1
  if [ ! -f "$f" ]; then echo create
  elif [ "$2" = .claude/settings.json ] && [ ! -s "$3" ]; then echo same
  elif cmp -s "$f" "$3"; then echo same
  else echo differs; fi
}

cmd_plan() {
  local proj=${1:-.} t s
  [ -d "$proj" ] || die "no such directory: $proj"
  add_agents_target "$proj"
  git -C "$proj" rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
    echo "note: $proj is not a git repository, so these files cannot be committed and shared with the team"
  for t in "${TARGETS[@]}"; do
    s=$(status_of "$proj" "$t" "$TMP")
    echo "$s $t"
    if [ "$s" = differs ] && [ -L "$proj/$t" ]; then
      echo "note: $t is a link to $(readlink "$proj/$t"), overwriting writes into that file"
    fi
    if [ "$s" = differs ]; then
      diff -u --label "a/$t" --label "b/$t" "$proj/$t" "$TMP" || true
    fi
  done
}

cmd_apply() {
  local proj=${1:?usage: init.sh apply <project-dir> <target>...}; shift
  [ -d "$proj" ] || die "no such directory: $proj"
  [ $# -gt 0 ] || die "name at least one target"
  add_agents_target "$proj"
  local arg t dest s
  for arg in "$@"; do
    t=${arg%.maltar-new}; dest="$proj/$arg"
    [[ " ${TARGETS[*]} " == *" $t "* ]] || die "unknown target: $arg"
    s=$(status_of "$proj" "$t" "$TMP")
    if [ "$s" = same ]; then echo "same $arg"; continue; fi
    mkdir -p "$(dirname "$dest")"
    # Redirecting into the file keeps an existing file's mode; a new file gets
    # the umask default (0644 under umask 022), not mktemp's 0600.
    cat "$TMP" >"$dest"
    if [ -L "$dest" ]; then echo "wrote $arg (through link to $(readlink "$dest"))"
    else echo "wrote $arg"; fi
  done
}

TMP=$(mktemp "${TMPDIR:-/tmp}/maltar-init.XXXXXX")
SEC=$(mktemp "${TMPDIR:-/tmp}/maltar-init.XXXXXX")
trap 'rm -f "$TMP" "$SEC"' EXIT

case "${1:-}" in
  plan) shift; cmd_plan "$@" ;;
  apply) shift; cmd_apply "$@" ;;
  *) die "usage: init.sh plan [project-dir] | init.sh apply <project-dir> <target>..." ;;
esac
