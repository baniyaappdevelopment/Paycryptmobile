import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import Link from 'next/link';
import { LayoutDashboard, Users, ListOrdered, Repeat, Wallet, Settings } from 'lucide-react';
import { ADMIN_SESSION_COOKIE } from '@/lib/admin-auth';
import { verifyAdminSessionCookieValue } from '@/lib/admin-session';

const nav = [
  { href: '/dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { href: '/users', label: 'Users', icon: Users },
  { href: '/transactions', label: 'Transactions', icon: Repeat },
  { href: '/queue', label: 'Queue', icon: ListOrdered },
  { href: '/wallet', label: 'Wallet', icon: Wallet },
  { href: '/settings', label: 'Settings', icon: Settings },
];

export default async function AdminLayout({ children }: { children: React.ReactNode }) {
  const token = (await cookies()).get(ADMIN_SESSION_COOKIE)?.value;
  if (!verifyAdminSessionCookieValue(token)) redirect('/login');

  return (
    <div className="min-h-screen bg-slate-950 text-white">
      <div className="mx-auto flex min-h-screen max-w-7xl gap-4 p-4">
        <aside className="glass w-64 rounded-2xl p-4">
          <h2 className="mb-5 text-xl font-semibold">PayCrypt Admin</h2>
          <nav className="space-y-2">
            {nav.map((item) => {
              const Icon = item.icon;
              return (
                <Link key={item.href} href={item.href} className="flex items-center gap-2 rounded-lg px-3 py-2 text-sm hover:bg-slate-800">
                  <Icon size={16} />
                  {item.label}
                </Link>
              );
            })}
          </nav>
          <form action="/api/admin/auth/logout" method="post" className="mt-6">
            <button className="w-full rounded-lg bg-rose-500 px-3 py-2 text-sm">Logout</button>
          </form>
        </aside>
        <main className="flex-1">{children}</main>
      </div>
    </div>
  );
}
