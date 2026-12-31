#!/usr/bin/env bash
# Find a Python 3 that runs, then run report.py with the same arguments.
#
# Why each candidate is run instead of looked up: on Windows, "python3" can be the
# Microsoft Store placeholder, which is on PATH but runs nothing. "py -3" is the
# launcher the python.org installer adds there.
set -euo pipefail

dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
for py in python3 "py -3" python; do
  # shellcheck disable=SC2086  # "py -3" is two words on purpose
  if $py -I -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then
    exec $py -I -X utf8 "$dir/report.py" "$@"
  fi
done
echo "report.sh: needs Python 3, and none was found that runs (tried python3, py -3, python)" >&2
exit 1
