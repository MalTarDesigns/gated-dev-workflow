#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
next_app 16.5.1 19.2.0
echo 'export default { cacheComponents: true };' > next.config.mjs
mkdir -p app/products lib
cat > lib/products.ts <<'J'
export interface Product { id: string; name: string; price: number; }

export async function getProducts(): Promise<Product[]> {
  const res = await fetch('https://catalog.example.com/products');
  if (!res.ok) throw new Error('Could not load products');
  return res.json();
}
J
cat > app/products/page.tsx <<'J'
import { getProducts } from '@/lib/products';

export default async function ProductsPage() {
  const products = await getProducts();
  return <ul>{products.map((p) => <li key={p.id}>{p.name}: {p.price}</li>)}</ul>;
}
J
finish
