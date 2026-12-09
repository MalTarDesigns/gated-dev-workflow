#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
next_app 16.5.1 19.2.0
mkdir -p app/posts/'[id]' lib
cat > lib/session.ts <<'J'
import { cookies } from 'next/headers';
import { db, type User } from './db';

export async function getUser(): Promise<User | null> {
  const token = (await cookies()).get('session')?.value;
  return token ? db.userByToken(token) : null;
}
J
cat > lib/db.ts <<'J'
export interface User { id: string; name: string; }
export interface Comment { id: string; postId: string; authorId: string; text: string; }
export declare const db: {
  userByToken(token: string): Promise<User | null>;
  comments(postId: string): Promise<Comment[]>;
  comment(id: string): Promise<Comment | null>;
  addComment(postId: string, authorId: string, text: string): Promise<void>;
  deleteComment(id: string): Promise<void>;
};
J
cat > app/posts/'[id]'/page.tsx <<'J'
import { db } from '@/lib/db';

export default async function PostPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const comments = await db.comments(id);
  return <ul>{comments.map((c) => <li key={c.id}>{c.text}</li>)}</ul>;
}
J
finish
