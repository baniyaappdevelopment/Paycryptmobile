"use client";

import { useEffect, useState } from 'react';

type AdminUser = { id: string; full_name?: string; phone?: string; telegram_id?: string; role: string; created_at: string };

export default function UsersPage() {
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [name, setName] = useState('');
  const [phone, setPhone] = useState('');

  const load = async () => {
    const res = await fetch('/api/admin/users', { cache: 'no-store' });
    setUsers(await res.json());
  };

  useEffect(() => { void load(); }, []);

  const create = async () => {
    await fetch('/api/admin/users', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, full_name: name, phone, role: 'customer' }),
    });
    setEmail('');
    setPassword('');
    setName('');
    setPhone('');
    await load();
  };

  const remove = async (id: string) => {
    await fetch(`/api/admin/users/${id}`, { method: 'DELETE' });
    await load();
  };

  const promote = async (id: string) => {
    await fetch(`/api/admin/users/${id}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ role: 'admin' }),
    });
    await load();
  };

  return (
    <section className="glass rounded-2xl p-6">
      <h1 className="mb-5 text-3xl font-semibold">User Management</h1>
      <div className="mb-4 grid gap-2 md:grid-cols-5">
        <input className="rounded-lg border border-slate-700 bg-slate-900 p-3" placeholder="Email" value={email} onChange={(e) => setEmail(e.target.value)} />
        <input className="rounded-lg border border-slate-700 bg-slate-900 p-3" placeholder="Password" value={password} onChange={(e) => setPassword(e.target.value)} />
        <input className="rounded-lg border border-slate-700 bg-slate-900 p-3" placeholder="Full name" value={name} onChange={(e) => setName(e.target.value)} />
        <input className="rounded-lg border border-slate-700 bg-slate-900 p-3" placeholder="Phone" value={phone} onChange={(e) => setPhone(e.target.value)} />
        <button className="rounded-lg bg-blue-500 px-4 py-3" onClick={create}>Add User</button>
      </div>
      <div className="space-y-2">
        {users.map((u) => (
          <div key={u.id} className="flex items-center justify-between rounded-lg border border-slate-700 bg-slate-900 p-3">
            <div>
              <p className="font-medium">{u.full_name || 'Unnamed User'}</p>
              <p className="text-xs text-slate-300">{u.phone || '-'} | {u.role}</p>
            </div>
            <div className="flex gap-2">
              <button className="rounded bg-indigo-500 px-3 py-1 text-sm" onClick={() => promote(u.id)}>Make Admin</button>
              <button className="rounded bg-rose-500 px-3 py-1 text-sm" onClick={() => remove(u.id)}>Delete</button>
            </div>
          </div>
        ))}
      </div>
    </section>
  );
}
