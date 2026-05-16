import { NextResponse } from 'next/server';
import { requireAdminSessionFromCookie } from '@/lib/admin-session';

const apiUrl = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4500';
const token = process.env.ADMIN_API_TOKEN || 'change-me-admin-token';

export async function PATCH(req: Request, { params }: { params: Promise<{ id: string }> }) {
  if (!requireAdminSessionFromCookie(req.headers.get('cookie'))) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  const payload = await req.json();
  const { id } = await params;
  const res = await fetch(`${apiUrl}/api/admin/users/${id}`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify(payload),
  });
  const body = await res.json().catch(() => ({ error: 'Invalid backend response' }));
  return NextResponse.json(body, { status: res.status });
}

export async function DELETE(_req: Request, { params }: { params: Promise<{ id: string }> }) {
  if (!requireAdminSessionFromCookie(_req.headers.get('cookie'))) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  const { id } = await params;
  const res = await fetch(`${apiUrl}/api/admin/users/${id}`, {
    method: 'DELETE',
    headers: { Authorization: `Bearer ${token}` },
  });
  const body = await res.json().catch(() => ({ error: 'Invalid backend response' }));
  return NextResponse.json(body, { status: res.status });
}
