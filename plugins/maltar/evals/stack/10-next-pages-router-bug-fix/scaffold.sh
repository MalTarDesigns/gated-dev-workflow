#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
next_app 14.2.0 18.3.0
mkdir -p pages/products lib
cat > lib/products.ts <<'J'
export interface Product { id: string; name: string; }
export async function getProduct(id: string): Promise<Product | null> {
  const res = await fetch(`https://catalog.example.com/products/${id}`);
  return res.status === 404 ? null : res.json();
}
J
cat > pages/products/'[id].tsx' <<'J'
import type { GetServerSideProps } from 'next';
import { getProduct, type Product } from '@/lib/products';

export const getServerSideProps: GetServerSideProps = async ({ params }) => {
  const product = await getProduct(String(params?.id));
  return { props: { product } };
};

export default function ProductPage({ product }: { product: Product }) {
  return <h1>{product.name}</h1>;
}
J
finish
