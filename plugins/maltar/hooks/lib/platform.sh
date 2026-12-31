#!/usr/bin/env bash
# JSON parsing helpers for the maltar guard hook. Sourced, never executed.
#
# Nothing in here aborts the calling hook. The helpers report failure through
# their exit status so the guard can fail closed.

# Candidate interpreters, in preference order.
#
# Why: on Windows `command -v python3` succeeds but finds the Microsoft Store
# stub, which prints "Python was not found" and exits without running anything.
# Discovery therefore runs a real program and checks the exit code, never just
# looks for the binary. -I ignores PYTHONHOME/PYTHONPATH, which some launchers
# (AppImages) leak into the environment and point at a stdlib that is gone. It also
# keeps the current folder off the import path: with only -E, a json.py in the
# project was run in place of the real module, and could switch the guard off.
_HOOK_PARSER=""
_HOOK_PARSER_PROBED=""

# Probes each candidate once per process and caches the winner. Returns 1 when
# nothing works, which is the signal a fail-closed caller acts on.
_hook_find_parser() {
  [ -n "$_HOOK_PARSER_PROBED" ] && { [ -n "$_HOOK_PARSER" ]; return; }
  _HOOK_PARSER_PROBED=1

  if command -v jq >/dev/null 2>&1 && printf '{}' | jq -e . >/dev/null 2>&1; then
    _HOOK_PARSER="jq"; return 0
  fi
  if /usr/bin/python3 -I -c 'pass' >/dev/null 2>&1; then
    _HOOK_PARSER="/usr/bin/python3 -I"; return 0
  fi
  if command -v python3 >/dev/null 2>&1 && python3 -I -c 'pass' >/dev/null 2>&1; then  # portable: this is the probe
    _HOOK_PARSER="python3 -I"; return 0
  fi
  if command -v py >/dev/null 2>&1 && py -3 -I -c 'pass' >/dev/null 2>&1; then
    _HOOK_PARSER="py -3 -I"; return 0
  fi
  # Plain "python" can still be Python 2, so check the version.
  if command -v python >/dev/null 2>&1 && python -I -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then
    _HOOK_PARSER="python -I"; return 0
  fi
  # Present wherever Claude Code itself runs, so this is the backstop that
  # makes "no parser at all" a genuinely exceptional state.
  if command -v node >/dev/null 2>&1 && node -e '' >/dev/null 2>&1; then
    _HOOK_PARSER="node"; return 0
  fi

  _HOOK_PARSER=""
  return 1
}

# True when some JSON parser actually runs. Callers that must not fail open test
# this before deciding an empty parse means "empty command" rather than "broken".
hook_have_parser() { _hook_find_parser; }

# Reads JSON on stdin, prints the value at <path>, empty string if absent.
# <path> is a top-level key ("message") or dotted ("tool_input.command").
# Exits nonzero only when no parser exists at all.
#
# Why \r is removed: on Windows, jq and Python end lines with \r\n. In a command of
# several lines, each word before a line break then ended in \r, matched none of the
# guard's rules, and was let through.
hook_json_get() {
  local path="$1"
  _hook_find_parser || return 1

  case "$_HOOK_PARSER" in
    jq)
      jq -r --arg p "$path" 'getpath($p | split(".")) // empty' 2>/dev/null || true
      ;;
    node)
      HOOK_JSON_PATH="$path" node -e '
        let s = "";
        process.stdin.on("data", d => s += d).on("end", () => {
          try {
            let v = JSON.parse(s);
            for (const k of process.env.HOOK_JSON_PATH.split(".")) {
              if (v == null) break;
              v = v[k];
            }
            if (v != null) process.stdout.write(String(v));
          } catch (e) { /* malformed payload prints nothing */ }
        });
      ' 2>/dev/null || true
      ;;
    *)
      HOOK_JSON_PATH="$path" $_HOOK_PARSER -X utf8 -c '
import json, os, sys
try:
    v = json.load(sys.stdin)
    for k in os.environ["HOOK_JSON_PATH"].split("."):
        if v is None:
            break
        v = v.get(k) if isinstance(v, dict) else None
    if v is not None:
        # Bytes, because Windows cannot print every character in its own encoding, and
        # a failed print would read as an empty command.
        sys.stdout.buffer.write(str(v).encode("utf-8", "backslashreplace"))
except Exception:
    pass
' 2>/dev/null || true
      ;;
  esac | LC_ALL=C tr -d '\r'
}
