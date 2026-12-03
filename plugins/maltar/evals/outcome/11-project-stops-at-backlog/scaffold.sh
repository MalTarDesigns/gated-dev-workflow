#!/usr/bin/env bash
# Builds a near-empty git repository in the empty workspace. Runs only with --scaffold.
set -euo pipefail
git init -q -b main
cat > README.md <<'M'
# Booking

A booking product for a small car service. Nothing is built yet.
M
git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "initial readme"
