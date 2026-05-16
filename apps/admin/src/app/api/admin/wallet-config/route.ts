import { NextResponse } from 'next/server';
import { requireAdminSessionFromCookie } from '@/lib/admin-session';

const apiUrl = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4500';
const token = process.env.ADMIN_API_TOKEN || 'change-me-admin-token';

export async function GET(req: Request) {
  if (!requireAdminSessionFromCookie(req.headers.get('cookie'))) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  const res = await fetch(`${apiUrl}/api/admin/wallet-config`, {
    headers: { Authorization: `Bearer ${token}` },
    cache: 'no-store',
  });
  const body = await res.json().catch(() => ({ error: 'Invalid backend response' }));
  return NextResponse.json(body, { status: res.status });
}

export async function POST(req: Request) {
  if (!requireAdminSessionFromCookie(req.headers.get('cookie'))) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  const payload = await req.json();
  const res = await fetch(`${apiUrl}/api/admin/wallet-config`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify(payload),
  });
  const body = await res.json().catch(() => ({ error: 'Invalid backend response' }));
  return NextResponse.json(body, { status: res.status });
}
