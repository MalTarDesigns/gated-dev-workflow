#!/usr/bin/env bash
# Set up maltar in a project.
#
#   init.sh plan  [project-dir]           one line per target: create|same|differs <path>,
#                                         plus a unified diff for each differs, after a
#                                         "note:" line when the file is a symlink.
#                                         A "stack:" line names each framework app found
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
for r in "${RULES[@]}"; do TARGETS+=(".claude/rules/$r.md"); done
TARGETS+=(.claude/maltar/routing.md .claude/settings.json .gitignore)

# AGENTS.md is a target only in a project that already has one, and only when it is
# a separate file: a CLAUDE.md linked to it already carries the maltar section.
add_agents_target() { # project
  [ -f "$1/AGENTS.md" ] && ! [ "$1/CLAUDE.md" -ef "$1/AGENTS.md" ] && TARGETS+=(AGENTS.md)
  return 0
}

die() { echo "init.sh: $*" >&2; exit 1; }

# Pick the JSON tool by running it, never by looking for its name. Why: on Windows,
# "python3" can be the Microsoft Store placeholder, which is on PATH but runs nothing.
# "py -3" is the launcher the python.org installer adds there.
JSON="" PY=""
if [ "$(printf '{}' | jq -c . 2>/dev/null | LC_ALL=C tr -d '\r')" = "{}" ]; then JSON=jq
else
  for p in python3 "py -3" python; do
    if $p -I -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then JSON=python PY=$p; break; fi
  done
fi
[ -n "$JSON" ] || die "needs jq or Python 3 for the settings merge, and found neither that runs (tried jq, python3, py -3, python)"

# Both tools end lines with \r\n on Windows, and the \r would end up inside the values.
# LC_ALL=C, because BSD tr stops at a byte that is not valid UTF-8.
# Python runs with -I throughout: without it, a json.py in the project would be run.
jq() { command jq "$@" | LC_ALL=C tr -d '\r'; }
python() { command $PY -I -X utf8 "$@" | LC_ALL=C tr -d '\r'; }

# Read a top-level string field from a JSON file.
json_field() { # file key
  if [ "$JSON" = jq ]; then jq -r --arg k "$2" '.[$k] // empty' "$1"
  else python -c 'import json,sys; print(json.load(open(sys.argv[1])).get(sys.argv[2],""))' "$1" "$2"; fi
}

# Stack rules: one file per framework in templates/stacks/, installed as
# .claude/rules/<name>.md when the project uses that framework. The
# template's frontmatter tells this script how to find the apps, so adding an npm
# framework means adding a file:
#   stack      name shown to the user
#   package    the npm package that marks the framework
#   files      extensions the rules cover, two or more, comma-separated
#   marker     file name (glob) that sits in an app's own folder
#   contains   optional regex the marker file must match
#   workspace  optional JSON file whose .projects[].root lists app folders
#   source     optional folders, comma-separated, that show a package is itself an
#              app and not only a copy of the dependency for the apps below it
# The installed file gets only "paths:", built from the folders found here.
stack_meta() { # template key
  sed -n "2,/^---\$/s/^$2: *//p" "$1" | sed "s/^[\"']//; s/[\"']\$//"
}

# Every project file, relative to the project: what git does not ignore, or a
# shallow search outside a repository (5 levels reaches apps/<group>/<app>/src).
list_files() { # project
  if git -C "$1" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git -C "$1" -c core.quotePath=false ls-files -co --exclude-standard
  else
    # An unreadable folder, such as a database volume, is skipped.
    (cd "$1" && { find . -maxdepth 5 \( -name node_modules -o -name .git -o -name .next -o -name .angular -o -name dist \) \
      -prune -o -type f -print 2>/dev/null || true; } | sed 's|^\./||')
  fi | { grep -vE '(^|/)node_modules/' || true; } | LC_ALL=C sort -u
}

# Read JSON values as lines. Prints nothing for a missing key or invalid JSON.
#   deps <package>   reads file names on stdin, prints "<file><TAB><version>" for each
#                    package.json that declares the package
#   lock <package> <file>   prints "<folder>/node_modules/<package><TAB><version>" per entry
#   roots <file>     prints each project folder of a workspace file
json_lines() {
  if [ "$JSON" = jq ]; then
    case "$1" in
      deps)
        local list f q='(.devDependencies // {}) + (.dependencies // {}) | .[$p] | strings | "\(input_filename)\t\(.)"'
        list=$(cat); [ -n "$list" ] || return 0
        # One jq for all files. It stops at the first broken file, so then go one by one.
        # shellcheck disable=SC2033  # xargs is meant to run jq itself, not the function
        tr '\n' '\0' <<<"$list" | xargs -0 jq -r --arg p "$2" "$q" 2>/dev/null >"$WORK/deps" ||
          while IFS= read -r f; do jq -r --arg p "$2" "$q" "$f" 2>/dev/null || true; done <<<"$list" >"$WORK/deps"
        LC_ALL=C tr -d '\r' <"$WORK/deps" ;;  # xargs runs jq itself, not the function above
      lock) jq -r --arg p "node_modules/$2" '.packages | to_entries[] | select(.key == $p or (.key | endswith("/" + $p))) |
        "\(.key)\t\(.value | objects | .version // "")"' "$3" 2>/dev/null || true ;;
      roots) jq -r '.projects[] | objects | .root // ""' "$2" 2>/dev/null || true ;;
    esac
  else
    python -c '
import json, sys
kind, args = sys.argv[1], sys.argv[2:]
def obj(v):
    return v if isinstance(v, dict) else {}
def load(f):
    try:
        return obj(json.load(open(f)))
    except (OSError, ValueError):
        return {}
if kind == "deps":
    for f in sys.stdin.read().splitlines():
        d = load(f)
        v = {**obj(d.get("devDependencies")), **obj(d.get("dependencies"))}.get(args[0])
        if isinstance(v, str):
            print(f + "\t" + v)
elif kind == "lock":
    n = "node_modules/" + args[0]
    for k, v in obj(load(args[1]).get("packages")).items():
        if k == n or k.endswith("/" + n):
            print(k + "\t" + str(obj(v).get("version") or ""))
else:
    for v in obj(load(args[0]).get("projects")).values():
        if isinstance(v, dict):
            print(str(v.get("root") or ""))' "$@" </dev/stdin
  fi
}

# Keep the files named on stdin that match. "./" keeps a leading dash out of the options.
files_matching() { # project grep-flag pattern
  (cd "$1" && sed 's|^|./|' | tr '\n' '\0' | { xargs -0 grep -ls "$2" -e "$3" /dev/null || true; })
}

# Turn file names into their folders. The project root is ".".
folder_of() { sed 's|^\./||; s|^[^/]*$|./&|; s|/[^/]*$||'; }

# Write the folders whose package.json declares the framework to <name>.packages as
# "<folder><TAB><version range>", and the folders its marker files name to <name>.markers.
scan_stack() { # project template name
  local package marker contains workspace f d
  package=$(stack_meta "$2" package); marker=$(stack_meta "$2" marker)
  contains=$(stack_meta "$2" contains); workspace=$(stack_meta "$2" workspace)
  grep -E '(^|/)package\.json$' "$FILES" | files_matching "$1" -F "\"$package\"" |
    (cd "$1" && json_lines deps "$package") | sed 's|^\./||; s|^package\.json	|./&|; s|/package\.json	|	|' >"$WORK/$3.packages" || true
  awk -F/ -v m="$marker" 'BEGIN { gsub(/\./, "[.]", m); gsub(/\*/, ".*", m); m = "^" m "$" } $NF ~ m' "$FILES" |
    if [ -n "$contains" ]; then files_matching "$1" -E "$contains"; else cat; fi | folder_of >"$WORK/$3.markers"
  [ -n "$workspace" ] || return 0
  while IFS= read -r f; do
    d=$(folder_of <<<"$f")
    json_lines roots "$1/$f" </dev/null | sed 's|^\./||; s|/$||; s|^$|.|' |
      while IFS= read -r f; do
        if [ "$f" = . ]; then echo "$d"; elif [ "$d" = . ]; then echo "$f"; else echo "$d/$f"; fi
      done >>"$WORK/$3.markers"
  done < <(awk -F/ -v w="$workspace" '$NF == w' "$FILES")
}

# Write <name>.apps, "<app folder><TAB><folder of the package.json it uses>", and
# <name>.paths, the patterns that cover those apps.
#
# A boundary is a folder that belongs to something else: it has its own package.json or
# project.json (Nx), or another framework's marker. Claude Code documents no way to
# exclude a path, so an app with boundaries below it lists its own folders around them.
place_stack() { # template name
  awk -v src="$(stack_meta "$1" source)" -v ext="$(stack_meta "$1" files)" -v apps="$WORK/$2.apps" '
    function parent(d) { if (d == ".") return ""; return sub(/\/[^\/]*$/, "", d) ? d : "." }
    function glob(d) { if (d == ".") return ""; gsub(/[][{}()*?!\\]/, "\\\\&", d); return d "/" }
    BEGIN { FS = "\t"; ns = split(src, s, ","); re = ext; gsub(/,/, "|", re); re = "\\.(" re ")$" }
    kind == "packages" { pkg[$1] = 1; next }
    kind == "markers" { mark[$1] = 1; next }
    kind == "bounds" { bound[$1] = 1; for (d = parent($1); d != "" && !(d in split_up); d = parent(d)) split_up[d] = 1; next }
    { file[++nf] = $0
      # A package with one of its source folders is an app, unless that folder is a package too.
      d = $0; if (!sub(/\/[^\/]*$/, "", d) || (d in looked)) next
      looked[d] = 1
      for (; d != "."; d = parent(d)) for (i = 1; i <= ns; i++) {
        if (d == s[i]) p = "."
        else if (length(d) > length(s[i]) && substr(d, length(d) - length(s[i])) == "/" s[i]) p = substr(d, 1, length(d) - length(s[i]) - 1)
        else continue
        if ((p in pkg) && !(d in bound)) own[p] = 1
      } }
    END {
      # Each marker uses the nearest package.json that declares the framework.
      for (m in mark) {
        for (p = m; p != "" && !(p in pkg); p = parent(p)) ;
        if (p == m) own[p] = 1
        else if (p != "") { app[m] = p; above[p] = 1 }
      }
      for (p in pkg) for (d = parent(p); d != ""; d = parent(d)) above[d] = 1
      for (p in pkg) if (!(p in above) || (p in own)) app[p] = p
      # Drop an app that another one already covers: no boundary between the two.
      for (a in app) {
        for (d = a; d != "" && !(d in bound); ) { d = parent(d); if (d in app) { covered[a] = 1; break } }
      }
      for (a in app) if (!(a in covered)) {
        print a "\t" app[a] >apps
        print glob(a) ((a in split_up) ? "*.{" : "**/*.{") ext "}"
      }
      for (i = 1; i <= nf; i++) if (file[i] ~ re) {
        # Climb from the file to its app. top ends as the highest folder free of boundaries.
        dir = file[i]; if (!sub(/\/[^\/]*$/, "", dir)) dir = "."
        if (dir in seen) continue
        seen[dir] = 1; top = ""
        for (d = dir; d != "" && !((d in app) && !(d in covered)); d = parent(d)) {
          if (d in bound) { d = ""; break }
          if (!(d in split_up)) top = d
        }
        if (d == "" || !(d in split_up) || d == dir) continue
        if (top != "") print glob(top) "**/*.{" ext "}"
        # Every split folder on the way also covers its own files, even ones added later.
        for (d = top == "" ? dir : parent(top); (d in split_up) && !((d in app) && !(d in covered)); d = parent(d)) print glob(d) "*.{" ext "}"
      }
    }' kind=packages "$WORK/$2.packages" kind=markers "$WORK/$2.markers" kind=bounds "$WORK/$2.bounds" kind=files "$FILES" |
    LC_ALL=C sort -u >"$WORK/$2.paths"
  LC_ALL=C sort -o "$WORK/$2.apps" "$WORK/$2.apps"
}

# Find the project's frameworks and add a rules target for each.
STACKS=()
add_stack_targets() { # project
  local f o name
  list_files "$1" >"$FILES"
  for f in "$TEMPLATES"/stacks/*.md; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .md); : >"$WORK/$name.apps"
    scan_stack "$1" "$f" "$name"
  done
  for f in "$TEMPLATES"/stacks/*.md; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .md)
    [ -s "$WORK/$name.packages" ] || continue
    {
      awk -F/ '$NF == "package.json" || $NF == "project.json"' "$FILES" | folder_of
      for o in "$WORK"/*.markers; do [ "$o" = "$WORK/$name.markers" ] || cat "$o"; done
    } >"$WORK/$name.bounds"
    place_stack "$f" "$name"
    STACKS+=("$f"); TARGETS+=(".claude/rules/$name.md")
  done
}

# Print the major version of <package> for the package.json in <folder>: installed,
# then the npm lockfile, then the range. Prints nothing when none is clear.
stack_major() { # project folder package name
  local d=$2 v="" lock key
  while :; do
    key="$1/$d/node_modules/$3/package.json"
    if [ -f "$key" ]; then v=$(json_field "$key" version 2>/dev/null || true); fi
    if [ -z "$v" ] && [ -f "$1/$d/package-lock.json" ]; then
      # A lockfile can be many megabytes, so read each one once.
      lock="$WORK/lock/$4/$d/versions"; mkdir -p "${lock%/*}"
      [ -f "$lock" ] || json_lines lock "$3" "$1/$d/package-lock.json" </dev/null >"$lock"
      # The nearest entry wins: the workspace's own copy, then each folder above it.
      v=$(awk -F'\t' -v at="$2" -v base="$d" -v p="node_modules/$3" '
        { ver[$1] = $2 }
        END {
          if (base != ".") at = at == base ? "." : substr(at, length(base) + 2)
          while (at != ".") {
            if ((at "/" p) in ver) { print ver[at "/" p]; exit }
            if (!sub(/\/[^\/]*$/, "", at)) at = "."
          }
          print ver[p]
        }' "$lock")
    fi
    if [ -n "$v" ] || [ "$d" = . ]; then break; fi
    case "$d" in */*) d=${d%/*} ;; *) d=. ;; esac
  done
  [ -n "$v" ] || v=$(awk -F'\t' -v d="$2" '$1 == d { print $2; exit }' "$WORK/$4.packages")
  sed -nE 's/^[~^=v]*([0-9]+)(\.[0-9x*]+)*([-+][0-9A-Za-z.+-]*)?$/\1/p' <<<"$v"
}

# Print a stack: line per app, a note when two frameworks use the same folder, and a
# note for a rules file whose framework is gone.
report_stacks() { # project
  local f d p v name label o other last
  for f in "$TEMPLATES"/stacks/*.md; do
    [ -f "$f" ] || continue
    name=$(basename "$f" .md); label=$(stack_meta "$f" stack); last=""
    if [ ! -s "$WORK/$name.apps" ]; then
      local old
      for old in "$name.md" "maltar-$name.md"; do
        [ ! -f "$1/.claude/rules/$old" ] ||
          echo "note: .claude/rules/$old is installed, but no $label app was found"
      done
      continue
    fi
    while IFS=$'\t' read -r d p; do
      # Apps that share a package.json share its version.
      if [ "$p" != "$last" ]; then v=$(stack_major "$1" "$p" "$(stack_meta "$f" package)" "$name"); last=$p; fi
      echo "stack: $label ${v:-(version unknown)} in $d"
    done <"$WORK/$name.apps"
    for o in "$TEMPLATES"/stacks/*.md; do
      [ "$o" != "$f" ] || break
      other=$(basename "$o" .md)
      cut -f1 "$WORK/$other.apps" | while IFS= read -r d; do
        if cut -f1 "$WORK/$name.apps" | grep -qxF -e "$d"; then
          echo "note: $(stack_meta "$o" stack) and $label share files in $d, so narrow paths: in their rules files to each app's folder"
        fi
      done
    done
  done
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
    python - "$cur" "$patch" <<'PY'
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
write_agents_section() { # project file
  {
    echo "$BEGIN"
    echo "## Team rules (maltar)"
    echo
    echo "The same rules as in \`.claude/rules/\`: \`security.md\`, \`testing.md\`, \`code-quality.md\` and \`git.md\`, here for tools that read AGENTS.md (Codex, Cursor, Copilot, Gemini)."
    local r
    for r in "${RULES[@]}"; do
      echo
      # Drop the frontmatter and the blank lines after it, then nest the headings.
      awk 'NR == 1 && /^---$/ { fm = 1; next } fm && /^---$/ { fm = 0; lead = 1; next } fm { next }
        lead && /^$/ { next } { lead = 0; print }' "$TEMPLATES/rules/$r.md" |
        sed 's/^# /### /' || return 1
    done
    # Stack rules are path-scoped and AGENTS.md is not, so point to them by folder.
    # Skip a file that is neither installed nor part of this run.
    local f name head=0
    for f in ${STACKS[@]+"${STACKS[@]}"}; do
      name=$(basename "$f" .md)
      [ -f "$1/.claude/rules/$name.md" ] || [ -f "$1/.claude/rules/maltar-$name.md" ] || [[ " $WRITING " == *" .claude/rules/$name.md "* ]] || continue
      [ $head = 1 ] || printf '\n### Framework rules\n'
      head=1
      echo "- $(stack_meta "$f" stack) code in $(cut -f1 "$WORK/$name.apps" |
        awk 'NR > 1 { printf ", " } { printf "%s", ($0 == "." ? "the project root" : "`" $0 "`") }'): read \`.claude/rules/$name.md\` before changing it."
    done
    echo
    echo "This section is managed by \`/maltar:init\`. Edits between the markers are shown as a diff on the next run."
    echo "$END"
  } >"$2"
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
      write_agents_section "$proj" "$SEC" || return 1
      merge_section "$f" "$SEC" ;;
    .claude/rules/*.md)
      local r=${t#.claude/rules/}
      if [ ! -f "$TEMPLATES/stacks/$r" ]; then cat "$TEMPLATES/rules/$r"; return; fi
      printf -- '---\npaths:\n'
      sed "s/'/''/g; s/.*/  - '&'/" "$WORK/${r%.md}.paths"
      # The template's own frontmatter is for this script, so print from its end.
      awk 'n >= 2 { print } /^---$/ && n < 2 { if (++n == 2) print }' "$TEMPLATES/stacks/$r" ;;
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

# The name an older init used for a rules target, before the maltar- prefix was dropped.
old_name() { # target
  case "$1" in .claude/rules/*.md) echo ".claude/rules/maltar-${1#.claude/rules/}" ;; esac
}

# Print create|rename|same|differs for <target>; leaves the desired content in $2.
# rename: the file exists only under its old name, and apply moves it, content kept.
status_of() { # project target outfile
  local f="$1/$2" old
  # || exit: without inherit_errexit (bash < 4.4) set -e is off in $(...), so check explicitly.
  desired "$1" "$2" >"$3" || exit 1
  old=$(old_name "$2")
  if [ ! -e "$f" ] && [ ! -L "$f" ] && [ -n "$old" ] && [ -f "$1/$old" ]; then echo rename
  elif [ ! -f "$f" ]; then echo create
  elif [ "$2" = .claude/settings.json ] && [ ! -s "$3" ]; then echo same
  # Git for Windows checks files out with \r\n by default, which is not an edit.
  elif cmp -s <(LC_ALL=C tr -d '\r' <"$f") <(LC_ALL=C tr -d '\r' <"$3"); then echo same
  else echo differs; fi
}

cmd_plan() {
  local proj=${1:-.} t s old
  [ -d "$proj" ] || die "no such directory: $proj"
  add_stack_targets "$proj"
  add_agents_target "$proj"
  git -C "$proj" rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
    echo "note: $proj is not a git repository, so these files cannot be committed and shared with the team"
  report_stacks "$proj"
  WRITING="${TARGETS[*]}"
  for t in "${TARGETS[@]}"; do
    s=$(status_of "$proj" "$t" "$TMP")
    echo "$s $t"
    old=$(old_name "$t")
    if [ "$s" = rename ]; then
      echo "note: $old moves to $t, with its content kept"
    elif [ -n "$old" ] && [ -f "$proj/$old" ]; then
      echo "note: $old is still there from an older init, so Claude loads both. Delete it once $t is right"
    fi
    if [ "$s" = differs ] && [ -L "$proj/$t" ]; then
      echo "note: $t is a link to $(readlink "$proj/$t"), overwriting writes into that file"
    fi
    if [ "$s" = differs ]; then
      diff -u --label "a/$t" --label "b/$t" <(LC_ALL=C tr -d '\r' <"$proj/$t") <(LC_ALL=C tr -d '\r' <"$TMP") || true
    fi
  done
}

cmd_apply() {
  local proj=${1:?usage: init.sh apply <project-dir> <target>...}; shift
  [ -d "$proj" ] || die "no such directory: $proj"
  [ $# -gt 0 ] || die "name at least one target"
  add_stack_targets "$proj"
  add_agents_target "$proj"
  WRITING="$*"
  local arg t dest s
  for arg in "$@"; do
    t=${arg%.maltar-new}; dest="$proj/$arg"
    [[ " ${TARGETS[*]} " == *" $t "* ]] || die "unknown target: $arg"
    s=$(status_of "$proj" "$t" "$TMP")
    if [ "$s" = same ]; then echo "same $arg"; continue; fi
    if [ "$s" = rename ] && [ "$arg" != "$t" ]; then die "$t is a rename, so name $t itself, not $arg"; fi
    if [ "$s" = rename ]; then
      mv "$proj/$(old_name "$t")" "$dest"
      echo "renamed $(old_name "$t") to $arg"; continue
    fi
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
WORK=$(mktemp -d "${TMPDIR:-/tmp}/maltar-init.XXXXXX")
FILES="$WORK/files"
WRITING=""  # the targets this run writes, or would write
trap 'rm -rf "$TMP" "$SEC" "$WORK"' EXIT

case "${1:-}" in
  plan) shift; cmd_plan "$@" ;;
  apply) shift; cmd_apply "$@" ;;
  *) die "usage: init.sh plan [project-dir] | init.sh apply <project-dir> <target>..." ;;
esac
