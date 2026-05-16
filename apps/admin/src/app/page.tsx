import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import { ADMIN_SESSION_COOKIE } from '@/lib/admin-auth';
import { verifyAdminSessionCookieValue } from '@/lib/admin-session';

export default async function Home() {
  const token = (await cookies()).get(ADMIN_SESSION_COOKIE)?.value;
  if (verifyAdminSessionCookieValue(token)) {
    redirect('/dashboard');
  }
  redirect('/login');
}
