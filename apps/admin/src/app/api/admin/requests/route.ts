import { NextResponse } from 'next/server';
import { requireAdminSessionFromCookie } from '@/lib/admin-session';

const apiUrl = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4500';
const token = process.env.ADMIN_API_TOKEN || 'change-me-admin-token';

export async function GET(req: Request) {
  if (!requireAdminSessionFromCookie(req.headers.get('cookie'))) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  try {
    const res = await fetch(`${apiUrl}/api/admin/requests`, {
      headers: { Authorization: `Bearer ${token}` },
      cache: 'no-store',
    });

    const body = await res.json().catch(() => ({ error: 'Invalid backend response' }));
    return NextResponse.json(body, { status: res.status });
  } catch (e) {
    return NextResponse.json({ error: `Backend unreachable: ${(e as Error).message}` }, { status: 502 });
  }
}
