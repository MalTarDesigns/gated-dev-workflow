#!/usr/bin/env bash
# Builds a small project in the empty workspace. Runs only with --scaffold.
source "$(dirname "${BASH_SOURCE[0]}")/../lib.sh"
next_app 16.5.1 19.2.0
mkdir -p app/projects/'[id]' lib
cat > lib/session.ts <<'J'
import { cookies } from 'next/headers';
import { db } from './db';

export async function getUser(): Promise<{ id: string } | null> {
  const token = (await cookies()).get('session')?.value;
  return token ? db.userByToken(token) : null;
}
J
cat > lib/db.ts <<'J'
export interface Project { id: string; ownerId: string; name: string; }
export declare const db: {
  userByToken(token: string): Promise<{ id: string } | null>;
  project(id: string): Promise<Project | null>;
  renameProject(id: string, name: string): Promise<void>;
};
J
cat > app/projects/'[id]'/page.tsx <<'J'
import { notFound, redirect } from 'next/navigation';
import { db } from '@/lib/db';
import { getUser } from '@/lib/session';

export default async function ProjectPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const user = await getUser();
  if (!user) redirect('/login');
  const project = await db.project(id);
  if (!project || project.ownerId !== user.id) notFound();
  return <h1>{project.name}</h1>;
}
J
finish
