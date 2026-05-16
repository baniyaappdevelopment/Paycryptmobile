import { NextResponse } from 'next/server';
import { requireAdminSessionFromCookie } from '@/lib/admin-session';

const apiUrl = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4500';
const token = process.env.ADMIN_API_TOKEN || 'change-me-admin-token';

export async function GET(req: Request, { params }: { params: Promise<{ id: string }> }) {
  if (!requireAdminSessionFromCookie(req.headers.get('cookie'))) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  const { id } = await params;
  const res = await fetch(`${apiUrl}/api/admin/requests/${id}/history`, {
    headers: { Authorization: `Bearer ${token}` },
    cache: 'no-store',
  });
  const out = await res.json().catch(() => ({ error: 'Invalid backend response' }));
  return NextResponse.json(out, { status: res.status });
}
