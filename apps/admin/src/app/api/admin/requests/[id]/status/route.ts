import { NextRequest, NextResponse } from 'next/server';
import { requireAdminSessionFromCookie } from '@/lib/admin-session';

const apiUrl = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4500';
const token = process.env.ADMIN_API_TOKEN || 'change-me-admin-token';

export async function POST(
  req: NextRequest,
  { params }: { params: Promise<{ id: string }> },
) {
  if (!requireAdminSessionFromCookie(req.headers.get('cookie'))) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }
  try {
    const body = await req.json();
    const { id } = await params;

    const res = await fetch(`${apiUrl}/api/admin/requests/${id}/status`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify(body),
    });

    const out = await res.json().catch(() => ({ error: 'Invalid backend response' }));
    return NextResponse.json(out, { status: res.status });
  } catch (e) {
    return NextResponse.json({ error: `Backend unreachable: ${(e as Error).message}` }, { status: 502 });
  }
}
