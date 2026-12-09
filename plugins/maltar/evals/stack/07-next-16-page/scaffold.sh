#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
next_app 16.5.1 19.2.0
mkdir -p app lib
cat > app/layout.tsx <<'J'
export default function RootLayout({ children }: { children: React.ReactNode }) {
  return <html lang="en"><body>{children}</body></html>;
}
J
cat > lib/data.ts <<'J'
export interface Order { id: string; customer: string; total: number; }
export interface Store { name: string; photoUrl: string; updatedAt: string; }
const api = process.env.SHOP_API_URL;
const headers = { Authorization: `Bearer ${process.env.SHOP_API_KEY}` };
export async function getStore(): Promise<Store> {
  return (await fetch(`${api}/store`, { headers, cache: 'no-store' })).json();
}
export async function getOrders(): Promise<Order[]> {
  return (await fetch(`${api}/orders`, { headers, cache: 'no-store' })).json();
}
J
finish
