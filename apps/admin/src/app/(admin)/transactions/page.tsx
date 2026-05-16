"use client";

import { useEffect, useState } from "react";

type SellRequest = {
  id: string;
  full_name: string;
  usdt_amount: number;
  status: string;
  wallet_tx_hash?: string;
  receipt_url?: string;
  created_at: string;
  admin_note?: string;
};

type VerifyEvent = {
  id: string;
  event_type: string;
  message: string;
  created_at: string;
};

export default function TransactionsPage() {
  const [rows, setRows] = useState<SellRequest[]>([]);
  const [selected, setSelected] = useState<SellRequest | null>(null);
  const [history, setHistory] = useState<VerifyEvent[]>([]);

  const load = async () => {
    const res = await fetch("/api/admin/requests", { cache: "no-store" });
    setRows(await res.json());
  };

  useEffect(() => {
    void load();
    const t = setInterval(load, 5000);
    return () => clearInterval(t);
  }, []);

  const openDetails = async (row: SellRequest) => {
    setSelected(row);
    const res = await fetch(`/api/admin/requests/${row.id}/history`, { cache: "no-store" });
    setHistory(await res.json());
  };

  return (
    <section className="glass rounded-2xl p-6">
      <h1 className="mb-5 text-3xl font-semibold">Transactions</h1>
      <div className="space-y-2">
        {rows.map((r) => (
          <button
            key={r.id}
            onClick={() => openDetails(r)}
            className="w-full rounded-lg border border-slate-700 bg-slate-900 p-3 text-left"
          >
            <p className="font-medium">{r.full_name} | {r.usdt_amount} USDT | {r.status}</p>
            <p className="text-xs text-slate-300">{new Date(r.created_at).toLocaleString()}</p>
          </button>
        ))}
      </div>

      {selected && (
        <div className="mt-5 rounded-xl border border-slate-700 bg-slate-900 p-4">
          <h2 className="text-xl font-semibold">Details - {selected.full_name}</h2>
          <p className="text-sm text-slate-300">TX Hash: {selected.wallet_tx_hash || "-"}</p>
          {selected.receipt_url && (
            <a href={selected.receipt_url} target="_blank" className="text-sm text-cyan-300 underline">
              View Receipt
            </a>
          )}
          {selected.admin_note && <p className="mt-2 text-sm text-amber-300">{selected.admin_note}</p>}

          <h3 className="mt-4 text-sm font-semibold text-slate-200">Verification Timeline</h3>
          <div className="mt-2 space-y-2">
            {history.map((h) => (
              <div key={h.id} className="rounded-lg border border-slate-700 p-2">
                <p className="text-xs text-slate-100">{h.event_type}</p>
                <p className="text-xs text-slate-300">{h.message}</p>
                <p className="text-xs text-slate-400">{new Date(h.created_at).toLocaleString()}</p>
              </div>
            ))}
            {!history.length && <p className="text-xs text-slate-400">No verification events yet.</p>}
          </div>
        </div>
      )}
    </section>
  );
}
