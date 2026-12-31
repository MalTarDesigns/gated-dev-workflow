#!/usr/bin/env bash
# Block dangerous shell commands. PreToolUse hook on Bash and PowerShell.
# Exit 2 blocks the call and sends stderr to the model. Any other non-zero exit
# is a non-blocking error that lets the call through, so every refusal, including
# "this guard is broken", must exit 2 explicitly.

set -euo pipefail

block() {
  echo "BLOCKED by pretool-guard: $1" >&2
  exit 2
}

# Why: Claude Code lets the call through on any exit code except 2. So when this
# script stops for a reason it did not plan, such as a program that cannot start, block.
trap 'rc=$?; case $rc in 0|2) ;; *) echo "BLOCKED by pretool-guard: it failed with exit code $rc, refusing to fail open" >&2; exit 2 ;; esac' EXIT

# Resolve the helper relative to this script, so the plugin works from wherever
# it is installed. CLAUDE_PLUGIN_ROOT is preferred when the harness sets it.
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)" || script_dir=""
if [[ -n "${CLAUDE_PLUGIN_ROOT:-}" && -f "${CLAUDE_PLUGIN_ROOT}/hooks/lib/platform.sh" ]]; then
  lib="${CLAUDE_PLUGIN_ROOT}/hooks/lib/platform.sh"
else
  lib="${script_dir}/lib/platform.sh"
fi

# Why: aborting on a missing helper exits non-zero but not 2, which is a silent
# pass. The file test (bash 3.2 exits on sourcing a missing file even with
# `|| true`) and `|| true` keep the shell alive so the fail-closed check runs.
# shellcheck source=lib/platform.sh
if [[ -f "$lib" ]]; then . "$lib" 2>/dev/null || true; fi

if ! declare -F hook_json_get >/dev/null 2>&1; then
  block "pretool-guard cannot load lib/platform.sh, refusing to fail open"
fi

# stdin can be read once, so keep the payload for every field we need.
input=$(cat)
cmd=$(printf '%s' "$input" | hook_json_get tool_input.command 2>/dev/null || true)

# Why: an empty parse means either an empty command or a broken interpreter, and
# assuming the benign case lets a dead hook wave every command through.
if [[ -z "$cmd" ]]; then
  if ! hook_have_parser; then
    block "pretool-guard has no working JSON parser, refusing to fail open"
  fi
  # The payload has a command, so the parser ran and failed on it.
  has_cmd='"command"[[:space:]]*:[[:space:]]*"[^"]'
  if [[ "$input" =~ $has_cmd ]]; then
    block "pretool-guard could not read the command, refusing to fail open"
  fi
  exit 0
fi

hook_cwd=$(printf '%s' "$input" | hook_json_get cwd 2>/dev/null || true)

# The PowerShell tool sends its command in the same field. PowerShell escapes with
# a backtick and puts "\" between folders, so swap them: "\" is then the escape
# and "/" the folder separator, as the rules below expect.
powershell=""
ps_tool='"tool_name"[[:space:]]*:[[:space:]]*"PowerShell"'
if [[ "$input" =~ $ps_tool ]]; then
  powershell=1
  cmd=$(printf '%s\n' "$cmd" | tr '`\\' '\\/')
fi

# Rewrite the parts of a PowerShell command that the rules cannot read: escapes,
# variables that hold the home folder or system drive, "-Path:x", "{ }" blocks, and
# "$x = " before a command. "@{" and stash@{0} are not blocks.
from_powershell() {
  printf '%s\n' "$1" | sed -E \
    -e 's/\\//g' \
    -e 's/\$\{([A-Za-z_:]+)\}/$\1/g' \
    -e 's/\$[eE][nN][vV]:([sS][yY][sS][tT][eE][mM]|[hH][oO][mM][eE])[dD][rR][iI][vV][eE]/C:/g' \
    -e 's/\$([eE][nN][vV]:)?([uU][sS][eE][rR][pP][rR][oO][fF][iI][lL][eE]|[hH][oO][mM][eE])/$HOME/g' \
    -e 's/([[:space:]]-[A-Za-z]+):([^[:space:]])/\1 \2/g' \
    -e 's/^\{/;/; s/([^@$])\{/\1;/g' \
    -e 's/\}([[:space:];)}|]|$)/;\1/g' \
    -e 's/(^|[];([:space:]])\$[A-Za-z_][A-Za-z0-9_:]*[[:space:]]*[+]?=[[:space:]]*/\1;/g'
}

# Join the lines of $cmd that end in a backslash, and set $joined. With "strict",
# join only where bash itself does: not after an escaped backslash (an even number
# of them), and not on a line that may end in a comment.
join_lines() {
  local line bs nl=$'\n' comment='(^|[[:space:];&|()])#'
  joined=""
  while IFS= read -r line || [[ -n "$line" ]]; do
    bs="${line##*[!\\]}"
    if [[ -z "$bs" ]] || { [[ "$1" == strict ]] && { (( ${#bs} % 2 == 0 )) || [[ "$line" =~ $comment ]]; }; }; then
      joined+="$line$nl"
    else
      joined+="${line%"$bs"} "
    fi
  done <<< "$cmd"
}

# Why: a continuation splits one command across lines, and each line would then
# be checked without the other half. Joining too much hides the line after a
# comment. Joining too little misses a nested shell, such as bash -c "...", which
# reads an escaped backslash as a plain one. So when the two differ, check both.
join_lines strict
strict="$joined"
join_lines loose
cmd="$joined"
if [[ -n "$powershell" ]]; then
  strict=$(from_powershell "$strict")
  cmd=$(from_powershell "$cmd")
fi

# run_dir: directory later segments run in. A "cd" segment moves it, and
# run_dir_bad is set when the cd target cannot be worked out ("cd -", a variable,
# and so on).
# sw_branch, sw_dir: branch an earlier "git switch" or "git checkout" segment
# moved to, and the directory it ran in. sw_bad is set when that branch cannot be
# worked out.
reset_state() {
  run_dir="$hook_cwd"
  run_dir_bad=""
  sw_dir=""
  sw_branch=""
  sw_bad=""
}

# Guarded branches: main, master, and the configured base branch.
guarded=(main master)
if [[ -n "${CLAUDE_PLUGIN_OPTION_BASE_BRANCH:-}" ]]; then
  guarded+=("$CLAUDE_PLUGIN_OPTION_BASE_BRANCH")
fi

is_guarded() {
  local b="${1#refs/heads/}" g
  [[ -n "$b" ]] || return 1
  for g in "${guarded[@]}"; do
    [[ "$b" == "$g" ]] && return 0
  done
  return 1
}

# Git Bash on Windows, where C:/x, C:\x and /c/x are all the same folder.
on_windows=""
case "${OSTYPE:-}" in msys*|cygwin*) on_windows=1 ;; esac

# True for a path that does not depend on the current directory.
is_absolute() {
  [[ "$1" == /* ]] || [[ -n "$on_windows" && "$1" == [A-Za-z]:* ]]
}

# One spelling for a Windows path: /c/work/app, lower case because Windows
# ignores case in file names, with repeated slashes and "/./" collapsed.
# Sets $wp and starts no process: starting one is slow on Windows, and an rm can
# name hundreds of files. Called only on Windows, so bash 4 syntax is safe here.
win_path() {
  local p="$1" rest s=/ b='\' ss=// dot=/./
  p="${p//"$b"/$s}"
  p="${p,,}"  # portable: runs only on Windows
  case "$p" in [a-z]:*) rest="${p#*:}"; p="/${p%%:*}/${rest#/}" ;; esac
  while [[ "$p" == *//* ]]; do p="${p//"$ss"/$s}"; done
  while [[ "$p" == */./* ]]; do p="${p//"$dot"/$s}"; done
  wp="$p"
}

# True when two typed paths name the same folder, compared as text. A slash at
# the end makes no difference.
same_dir() {
  [[ "${1%/}" == "${2%/}" ]] && return 0
  [[ -n "$on_windows" ]] || return 1
  local first
  win_path "$1"; first="${wp%/}"
  win_path "$2"
  [[ "$first" == "${wp%/}" ]]
}

# Sets $word to a program name as the rules below spell it. Windows ignores case
# in file names and runs git.exe as git, and PowerShell ignores case everywhere and
# has its own names for cd, rm and eval. Starts no process on Windows, like win_path.
command_word() {
  word="${1%.exe}"  # on every system, because WSL runs .exe programs too
  [[ -n "$on_windows$powershell" ]] || return 0
  local b='\'
  word="${word//"$b"//}"
  if [[ -n "$on_windows" ]]; then word="${word,,}"  # portable: runs only on Windows
  else word=$(printf '%s' "$word" | tr '[:upper:]' '[:lower:]'); fi
  word="${word%.exe}"
  [[ -n "$powershell" ]] || return 0
  case "$word" in
    remove-item|*/remove-item|ri|del|erase|rd|rmdir) word="rm" ;;
    set-location|*/set-location|push-location|*/push-location|sl|chdir) word="cd" ;;
    invoke-expression|*/invoke-expression|iex) word="eval" ;;
  esac
}

# Expand a leading ~ or $HOME in a typed path.
# shellcheck disable=SC2088  # literal "~" in the command text is matched on purpose, not expanded
expand_home() {
  case "$1" in
    "~"|"~/"*) printf '%s' "${HOME:-}${1#\~}" ;;
    '$HOME'|'$HOME/'*) printf '%s' "${HOME:-}${1#\$HOME}" ;;
    '${HOME}'|'${HOME}/'*) printf '%s' "${HOME:-}${1#\$\{HOME\}}" ;;
    *) printf '%s' "$1" ;;
  esac
}

# Directory a git call runs in, honouring an earlier cd and git -C.
# Prints nothing when there is no directory to go on. Returns 1 when an earlier
# cd made the directory unknowable.
git_dir() {
  local dir="$run_dir" c="$1"
  if [[ -n "$c" ]]; then
    c=$(expand_home "$c")
    if is_absolute "$c"; then
      dir="$c"
    elif [[ -n "$run_dir_bad" ]]; then
      return 1
    elif [[ -z "$dir" ]]; then
      dir="$c"
    else
      dir="$dir/$c"
    fi
  elif [[ -n "$run_dir_bad" ]]; then
    return 1
  fi
  printf '%s' "$dir"
}

# Current branch of the repo a push or commit runs in, after any earlier switch
# in the same directory. Prints nothing when the repo has no branch to report,
# which never blocks on its own. Returns 1 when an earlier cd or switch made the
# directory or branch unknowable.
current_branch() {
  local dir
  dir=$(git_dir "$1") || return 1
  if [[ -n "$sw_dir" ]] && same_dir "$dir" "$sw_dir"; then
    [[ -z "$sw_bad" ]] || return 1
    printf '%s' "$sw_branch"
    return 0
  fi
  [[ -n "$dir" ]] || return 0
  local rc=0
  git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null || rc=$?
  # 1 means no branch is checked out, and 128 is git's own error, such as "not a
  # repository". Any other means git did not run.
  (( rc == 0 || rc == 1 || rc == 128 )) || block "git could not run to read the branch (exit $rc), refusing to fail open"
}

# Follow "cd <target>" for later segments, reading tokens from index $1.
track_cd() {
  local t="${toks[$1]:-}"
  if [[ -n "$powershell" && "$t" == -[A-Za-z]* ]]; then t="${toks[$(($1 + 1))]:-}"; fi
  if [[ "$t" == "-L" || "$t" == "-P" || "$t" == "--" ]]; then t="${toks[$(($1 + 1))]:-}"; fi
  [[ -n "$t" ]] || t="~"
  t=$(expand_home "$t")
  if is_absolute "$t" && [[ "$t" != *'$'* ]]; then run_dir="$t"; run_dir_bad=""; return 0; fi
  case "$t" in
    -|*'$'*) run_dir_bad=1 ;;
    *) if [[ -z "$run_dir" ]]; then run_dir_bad=1; else run_dir="$run_dir/$t"; fi ;;
  esac
}

# A dangerous rm target: filesystem root or the home directory, as typed.
# shellcheck disable=SC2088  # literal "~" in the command text is matched on purpose, not expanded
is_root_or_home() {
  case "$1" in
    '/'|'//'|'/.'|'/*'|'~'|'~/'|'~/.'|'~/*'|'$HOME'|'$HOME/'|'$HOME/.'|'$HOME/*'|'${HOME}'|'${HOME}/'|'${HOME}/.'|'${HOME}/*'|'~/.*'|'$HOME/.*'|'${HOME}/.*')
      return 0 ;;
  esac
  if [[ -n "${HOME:-}" && ( "$1" == "$HOME" || "$1" == "$HOME/" || "$1" == "$HOME/*" || "$1" == "$HOME/.*" ) ]]; then
    return 0
  fi
  [[ -n "$on_windows" ]] || return 1
  # The same two targets in their Windows spellings, plus the root of a drive.
  # HOME can point elsewhere, so the Windows user folder is checked as well.
  local p h u
  win_path "$1"; p="$wp"
  win_path "${HOME:-}"; h="${wp%/}"
  win_path "${USERPROFILE:-${HOME:-}}"; u="${wp%/}"
  case "$p" in
    '$userprofile'*) p="$u${p#\$userprofile}" ;;
    '${userprofile}'*) p="$u${p#\$\{userprofile\}}" ;;
  esac
  case "$p" in */'*'|*/'.*'|*/.) p="${p%/*}" ;; esac
  p="${p%/}"
  [[ "$p" == /[a-z] || ( -n "$h" && "$p" == "$h" ) || ( -n "$u" && "$p" == "$u" ) ]]
}

# rm with a recursive or force flag, reading tokens from index $1.
check_rm() {
  local i=$1 n=${#toks[@]} t forced="" opts_done="" targets=() names
  while (( i < n )); do
    t="${toks[$i]}"
    if [[ -z "$opts_done" && "$t" == "--" ]]; then
      opts_done=1
    elif [[ -z "$opts_done" && "$t" == --* ]]; then
      case "$t" in --recursive|--force) forced=1 ;; esac
    elif [[ -z "$opts_done" && "$t" == -?* ]]; then
      case "$t" in *[rRf]*) forced=1 ;; esac
    elif [[ -n "$powershell" && "$t" == /[sSqQfFaApP] ]]; then
      forced=1  # switches of cmd's rd and del, not folders
    elif [[ -n "$powershell" && "$t" == *,* ]]; then
      IFS=, read -r -a names <<< "$t"
      targets+=(${names[@]+"${names[@]}"})
    else
      targets+=("$t")
    fi
    i=$((i + 1))
  done
  [[ -n "$forced" && ${#targets[@]} -gt 0 ]] || return 0
  for t in "${targets[@]}"; do
    if is_root_or_home "$t"; then block "rm -rf targeting / or \$HOME"; fi
  done
  return 0
}

# Record "git switch|checkout <branch>" for later segments. $1 is the token
# after the subcommand, $2 the -C directory.
track_switch() {
  local i=$1 sub="${toks[$(($1 - 1))]}" n=${#toks[@]} t b="" d
  d=$(git_dir "$2") || return 0
  while (( i < n )); do
    t="${toks[$i]}"
    case "$t" in
      -c|-C|--create|--force-create|-b|-B|--orphan) b="${toks[$((i + 1))]:-}"; break ;;
      --detach|-d|--) return 0 ;;
      -) b="-"; break ;;
      -*) ;;
      *)
        # Why: "git checkout <x>" may restore a file instead, so only a known
        # branch or a guarded name counts as switching, and "git checkout <x>
        # -- <path>" or "git checkout <x> <path>" is always a file restore.
        if [[ "$sub" == "checkout" && -n "${toks[$((i + 1))]:-}" ]]; then return 0; fi
        if [[ "$sub" == "switch" ]] || is_guarded "$t" \
          || git -C "${d:-.}" show-ref -q --verify "refs/heads/$t" 2>/dev/null \
          || [[ -n "$(git -C "${d:-.}" for-each-ref --count=1 "refs/remotes/*/$t" 2>/dev/null)" ]]; then
          b="$t"
        fi
        break ;;
    esac
    i=$((i + 1))
  done
  [[ -n "$b" ]] || return 0
  sw_dir="$d"
  sw_branch="$b"
  sw_bad=""
  case "$b" in -|*'$'*|@*) sw_bad=1 ;; esac
  return 0
}

# git [global options] push|commit|switch|checkout ..., reading tokens from the
# one after "git". $2 is set when git is the segment's command rather than a
# word inside it; only then are commit, switch and checkout acted on, so text
# such as grep "git commit" is left alone. $2 = commit checks commit only.
# Push is checked in any position.
check_git() {
  local i=$1 is_cmd="${2:-}" n=${#toks[@]} t cdir="" force="" all="" remote="" ref dst refs=()
  # Global options. These take a separate argument when written without "=".
  while (( i < n )); do
    t="${toks[$i]}"
    case "$t" in
      -C) cdir="${toks[$((i + 1))]:-}"; i=$((i + 2)) ;;
      -c|--git-dir|--work-tree|--namespace|--config-env|--super-prefix) i=$((i + 2)) ;;
      -*) i=$((i + 1)) ;;
      *) break ;;
    esac
  done
  (( i < n )) || return 0
  if [[ "$is_cmd" == 1 ]]; then
    case "${toks[$i]}" in
      switch|checkout) track_switch $((i + 1)) "$cdir"; return 0 ;;
    esac
  fi
  if [[ -n "$is_cmd" && "${toks[$i]}" == "commit" ]]; then
    # Why: work lands on the base branch only through a reviewed PR. A branch
    # that cannot be worked out is allowed, since guessing would block real work.
    # The first commit of a new repo has to land on its initial branch, so a
    # repo with no HEAD yet is allowed.
    local b d
    # Status 2 is block() in the subshell, which has already printed the reason.
    b=$(current_branch "$cdir") || { [[ $? != 2 ]] || exit 2; return 0; }
    d=$(git_dir "$cdir") || return 0
    if is_guarded "$b" && git -C "${d:-.}" rev-parse --verify -q HEAD >/dev/null 2>&1; then
      block "git commit on guarded branch $b. Create a feature branch first (git switch -c feat/<name>)"
    fi
    return 0
  fi
  [[ "${toks[$i]}" == "push" ]] || return 0
  i=$((i + 1))
  while (( i < n )); do
    t="${toks[$i]}"
    case "$t" in
      --force|--force-with-lease|--force-with-lease=*|--force-if-includes) force=1 ;;
      --all|--mirror|--branches) all=1 ;;
      -o|--push-option|--repo|--receive-pack|--exec) i=$((i + 1)) ;;
      --*) ;;
      -*f*) force=1 ;;
      -*) ;;
      *) if [[ -z "$remote" ]]; then remote="$t"; else refs+=("$t"); fi ;;
    esac
    i=$((i + 1))
  done

  if (( ${#refs[@]} > 0 )); then
    for ref in "${refs[@]}"; do
      # The destination is after the colon, or the whole ref when there is none.
      dst="${ref#+}"
      dst="${dst##*:}"
      if [[ "$dst" == "HEAD" || "$dst" == "@" ]]; then
        if ! dst=$(current_branch "$cdir"); then
          [[ "$ref" == +* || -n "$force" ]] && block "force-push of HEAD after a cd or switch that cannot be resolved"
          dst=""
        fi
      fi
      if [[ "$ref" == +* || -n "$force" ]] && is_guarded "$dst"; then
        block "force-push to a guarded branch (${guarded[*]})"
      fi
    done
    return 0
  fi

  [[ -n "$force" ]] || return 0
  # Why: --all and --mirror push every branch, the guarded ones included.
  if [[ -n "$all" ]]; then
    block "force-push of all branches includes a guarded branch (${guarded[*]})"
  fi
  # No refspec: git pushes the current branch, so that is the one guarded.
  local cur
  if ! cur=$(current_branch "$cdir"); then
    block "force-push with no branch named after a cd or switch that cannot be resolved"
  fi
  if is_guarded "$cur"; then
    block "force-push from a guarded branch (${guarded[*]}) with no branch named"
  fi
  return 0
}

# Check each command segment on its own, so "git push -f origin feat/x && git
# checkout main" is not mistaken for a force-push to main. Quotes are stripped
# so "main" and 'main' match, and every word is scanned, so prefixes such as
# sudo, env or command do not hide the call. A command quoted inside echo is
# therefore blocked too, which errs on the safe side.
check_segments() {
  local seg t ci pre anywhere j word segments
  # Kept in a variable, not read from the pipe: a failure in "< <(...)" goes unseen.
  segments=$(printf '%s\n' "$1" | tr -d "\"'" | tr ';&|()`' '\n\n\n\n\n\n')
  reset_state
  while IFS= read -r seg; do
    toks=()
    read -r -a toks <<< "$seg" || true
    (( ${#toks[@]} > 0 )) || continue
    word="${toks[0]}"
    if [[ -n "$powershell" ]]; then command_word "$word"; fi
    case "$word" in cd|pushd) track_cd 1 ;; esac
    # Index of the segment's command word, past VAR=x assignments, shell
    # keywords, and prefix commands with their options. A prefix option that
    # takes a separate argument skips that argument too.
    ci=0
    pre=""
    while (( ci < ${#toks[@]} )); do
      t="${toks[$ci]}"
      if [[ -n "$pre" && "$t" == -* ]]; then
        case "$pre:$t" in
          sudo:-u|sudo:-g|sudo:-h|sudo:-p|sudo:-C|sudo:-D|sudo:-r|sudo:-t|sudo:-U|\
          env:-u|env:-C|env:-S|nice:-n|timeout:-s|timeout:-k|\
          xargs:-I|xargs:-n|xargs:-L|xargs:-P|xargs:-d|xargs:-a|xargs:-E|xargs:-s) ci=$((ci + 2)) ;;
          *) ci=$((ci + 1)) ;;
        esac
        continue
      fi
      command_word "$t"
      case "$word" in
        [0-9]*) [[ "$pre" == "timeout" ]] || break; ci=$((ci + 1)) ;;
        sudo|env|command|time|exec|nohup|nice|xargs|timeout) pre="$word"; ci=$((ci + 1)) ;;
        if|then|elif|else|do|while|until|'!'|'{') pre=""; ci=$((ci + 1)) ;;
        -*) break ;;
        [A-Za-z_]*=*) ci=$((ci + 1)) ;;
        *) break ;;
      esac
    done
    # Why: "bash -c", eval and "powershell -Command" run a quoted command the word scan cannot place,
    # so every git in such a segment gets the commit check (but no switch
    # tracking, which only ever loosens it).
    anywhere=""
    command_word "${toks[$ci]:-}"
    case "$word" in
      eval|bash|sh|zsh|*/bash|*/sh|*/zsh|powershell|*/powershell|pwsh|*/pwsh|cmd|*/cmd) anywhere=1 ;;
    esac
    # rm and push are still matched in any position, which errs on the safe side.
    j=0
    while (( j < ${#toks[@]} )); do
      command_word "${toks[$j]}"
      case "$word" in
        rm|*/rm) check_rm $((j + 1)) ;;
        git|*/git)
          if (( j == ci )); then check_git $((j + 1)) 1
          elif [[ -n "$anywhere" ]]; then check_git $((j + 1)) commit
          else check_git $((j + 1)); fi ;;
      esac
      j=$((j + 1))
    done
  done <<< "$segments"
}
check_segments "$cmd"
if [[ "$strict" != "$cmd" ]]; then check_segments "$strict"; fi

# chmod -R 777 anywhere
if echo "$cmd" | grep -qE 'chmod[[:space:]]+(-[a-zA-Z]*R[a-zA-Z]*[[:space:]]+)+777'; then
  block "chmod -R 777 (overly permissive)"
fi

# Fork bomb pattern :(){ :|:& };:
if echo "$cmd" | grep -qE ':\(\)\s*\{.*:\|:&.*\}\s*;\s*:'; then
  block "fork bomb pattern"
fi

# dd to a block device
if echo "$cmd" | grep -qE 'dd[[:space:]].*of=/dev/(sd|nvme|hd|mmcblk)'; then
  block "dd writing to a raw block device"
fi

exit 0
