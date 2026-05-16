"use client";

import { useEffect, useState } from 'react';

type WalletCfg = { walletAddress?: string; walletSendLink?: string; qrImageUrl?: string };

export default function WalletPage() {
  const [cfg, setCfg] = useState<WalletCfg>({});

  const load = async () => {
    const res = await fetch('/api/admin/wallet-config', { cache: 'no-store' });
    setCfg(await res.json());
  };
  useEffect(() => { void load(); }, []);

  const save = async () => {
    await fetch('/api/admin/wallet-config', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(cfg),
    });
    await load();
  };

  return (
    <section className="glass rounded-2xl p-6">
      <h1 className="mb-5 text-3xl font-semibold">Wallet Management</h1>
      <div className="space-y-3">
        <input className="w-full rounded-lg border border-slate-700 bg-slate-900 p-3" placeholder="Wallet address" value={cfg.walletAddress ?? ''} onChange={(e) => setCfg((v) => ({ ...v, walletAddress: e.target.value }))} />
        <input className="w-full rounded-lg border border-slate-700 bg-slate-900 p-3" placeholder="Trust wallet send link" value={cfg.walletSendLink ?? ''} onChange={(e) => setCfg((v) => ({ ...v, walletSendLink: e.target.value }))} />
        <input className="w-full rounded-lg border border-slate-700 bg-slate-900 p-3" placeholder="QR image URL" value={cfg.qrImageUrl ?? ''} onChange={(e) => setCfg((v) => ({ ...v, qrImageUrl: e.target.value }))} />
        <button className="rounded-lg bg-blue-500 px-4 py-3" onClick={save}>Save Wallet Config</button>
      </div>
    </section>
  );
}
