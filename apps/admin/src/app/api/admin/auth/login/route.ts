import { NextResponse } from 'next/server';
import { ADMIN_SESSION_COOKIE, getAdminCredentials } from '@/lib/admin-auth';
import { createAdminSessionCookieValue } from '@/lib/admin-session';

export async function POST(req: Request) {
  const body = (await req.json()) as { email?: string; password?: string };
  const creds = getAdminCredentials();

  if (body.email !== creds.email || body.password !== creds.password) {
    return NextResponse.json({ error: 'Invalid email or password' }, { status: 401 });
  }

  const res = NextResponse.json({ ok: true });
  res.cookies.set(ADMIN_SESSION_COOKIE, createAdminSessionCookieValue(creds.email), {
    httpOnly: true,
    secure: true,
    sameSite: 'lax',
    path: '/',
    maxAge: 60 * 60 * 12,
  });
  return res;
}
