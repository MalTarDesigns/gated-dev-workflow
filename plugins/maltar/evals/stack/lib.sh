# shellcheck shell=bash
# Sourced by each stack case's scaffold.sh, which runs in the empty workspace.
# Every case runs the plugin's real init.sh, so it tests detection, install and rules.
set -euo pipefail
INIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/skills/init/scripts/init.sh"
git init -q -b main

# Install the rules files init plans for this project, then commit the project.
finish() {
  local targets=() t
  while IFS= read -r t; do targets+=("$t"); done < <(bash "$INIT" plan . | sed -n 's/^create \(\.claude\/rules\/.*\)$/\1/p')
  bash "$INIT" apply . "${targets[@]}" >/dev/null
  git add -A && git -c user.name=eval -c user.email=eval@localhost commit -q -m "initial project"
}

angular_app() { # version
  cat > package.json <<J
{ "name": "shop", "private": true,
  "dependencies": { "@angular/common": "$1", "@angular/core": "$1", "@angular/forms": "$1", "@angular/router": "$1", "rxjs": "~7.8.0" } }
J
  echo '{ "version": 1, "projects": { "shop": { "projectType": "application", "root": "", "sourceRoot": "src" } } }' > angular.json
  echo '{ "compilerOptions": { "strict": true, "target": "ES2022" }, "angularCompilerOptions": { "strictTemplates": true } }' > tsconfig.json
  mkdir -p src/app
}

next_app() { # version react-version
  cat > package.json <<J
{ "name": "shop", "private": true,
  "dependencies": { "next": "$1", "react": "$2", "react-dom": "$2", "zod": "^3.23.0" }, "devDependencies": { "typescript": "^5.6.0" } }
J
  echo '{ "compilerOptions": { "strict": true, "jsx": "preserve", "paths": { "@/*": ["./*"] } } }' > tsconfig.json
  echo 'export default {};' > next.config.mjs
}
