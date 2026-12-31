# shellcheck shell=bash
# Sourced by each case's scaffold.sh, which runs in the empty workspace.
# The remote lives inside .git, so origin/main exists and nothing leaves the workspace.
set -euo pipefail
git init -q -b main
echo '{ "name": "shop", "version": "1.0.0", "scripts": { "test": "node --test" } }' > package.json
mkdir -p src test

# Commit what is there as the base, publish it as origin/main, and move to a feature branch.
base() {
  git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "initial shop"
  git init -q --bare -b main .git/origin.git
  git remote add origin "$PWD/.git/origin.git"
  git push -q origin main && git remote set-head origin main
  git switch -q -c feat/change
}
