#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
angular_app 22.3.0
cat > src/app/cart.ts <<'J'
export interface CartLine { id: number; name: string; price: number; quantity: number; }
J
finish
