import { useMemo, useState } from "react";
import { RefreshCw, CheckCircle2 } from "lucide-react";
type ReconciliationAccount = {
  id: string;
  name: string;
  currency: string;
  recent?: {
    id: string;
    amount: number;
    type: string;
    description: string;
    reference?: string | null;
    cleared: boolean;
    postedAt: string;
  }[];
};

type ReconciliationDialogProps = {
  accounts: ReconciliationAccount[];
  onClose: () => void;
  onMarkCleared: (ids: string[]) => Promise<void> | void;
  onRefresh: () => Promise<void> | void;
};

export function ReconciliationDialog({ accounts, onClose, onMarkCleared, onRefresh }: ReconciliationDialogProps) {
  const items = useMemo(() => {
    return accounts.flatMap((account) =>
      (account.recent ?? []).map((tx) => ({
        ...tx,
        accountId: account.id,
        accountName: account.name,
        currency: account.currency,
      })),
    );
  }, [accounts]);
  const [selected, setSelected] = useState<Set<string>>(new Set());

  const toggle = (id: string) => {
    setSelected((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  };
  const clearSelected = async () => {
    if (!selected.size) return;
    await onMarkCleared(Array.from(selected));
    setSelected(new Set());
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="w-full max-w-3xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">Reconcile</p>
            <p className="text-2xl font-semibold text-white">Mark transactions as cleared</p>
          </div>
          <div className="flex gap-2">
            <button
              type="button"
              onClick={async () => {
                await onRefresh();
                setSelected(new Set());
              }}
              className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-2 text-xs font-semibold text-white hover:border-white/40"
            >
              <RefreshCw className="h-4 w-4" /> Refresh
            </button>
            <button
              type="button"
              onClick={onClose}
              className="rounded-full border border-white/20 px-3 py-2 text-xs uppercase tracking-[0.3em] text-slate-200"
            >
              Close
            </button>
          </div>
        </div>
        <div className="mb-3 flex items-center justify-between text-xs">
          <span className="text-slate-300">Showing recent transactions across accounts</span>
          <button
            type="button"
            disabled={!selected.size}
            onClick={clearSelected}
            className="inline-flex items-center gap-2 rounded-full border border-emerald-300/60 bg-emerald-400/15 px-3 py-1.5 text-xs font-semibold text-emerald-100 disabled:cursor-not-allowed disabled:opacity-50"
          >
            <CheckCircle2 className="h-3.5 w-3.5" /> Mark {selected.size || ""} cleared
          </button>
        </div>
        <div className="max-h-[60vh] overflow-auto rounded-2xl border border-white/10 bg-white/5">
          <table className="min-w-full text-left text-sm text-slate-200">
            <thead className="sticky top-0 bg-white/10 text-xs uppercase tracking-[0.2em] text-slate-300">
              <tr>
                <th className="px-3 py-2 w-8">
                  <input
                    type="checkbox"
                    checked={selected.size > 0 && selected.size === items.length}
                    onChange={(event) => {
                      if (event.target.checked) {
                        setSelected(new Set(items.map((item) => item.id)));
                      } else {
                        setSelected(new Set());
                      }
                    }}
                  />
                </th>
                <th className="px-3 py-2">Account</th>
                <th className="px-3 py-2">Description</th>
                <th className="px-3 py-2 text-right">Amount</th>
                <th className="px-3 py-2">Date</th>
                <th className="px-3 py-2 text-center">Cleared</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-white/5">
              {items.map((tx) => (
                <tr key={tx.id}>
                  <td className="px-3 py-2">
                    <input
                      type="checkbox"
                      checked={selected.has(tx.id)}
                      onChange={() => toggle(tx.id)}
                    />
                  </td>
                  <td className="px-3 py-2">
                    <p className="font-semibold text-white">{tx.accountName}</p>
                    <p className="text-[11px] uppercase tracking-[0.2em] text-slate-400">{tx.currency}</p>
                  </td>
                  <td className="px-3 py-2">
                    <p className="font-semibold text-white">{tx.description}</p>
                    <p className="text-[11px] text-slate-400">{tx.reference ?? ""}</p>
                  </td>
                  <td className="px-3 py-2 text-right">
                    <span className={tx.amount >= 0 ? "text-emerald-200" : "text-rose-200"}>
                      {tx.amount.toLocaleString()} {tx.currency}
                    </span>
                  </td>
                  <td className="px-3 py-2 text-xs text-slate-300">{tx.postedAt.slice(0, 10)}</td>
                  <td className="px-3 py-2 text-center">
                    <span
                      className={`rounded-full px-2 py-1 text-[11px] font-semibold ${
                        tx.cleared
                          ? "border border-emerald-300/60 bg-emerald-400/10 text-emerald-100"
                          : "border border-white/20 bg-white/10 text-white"
                      }`}
                    >
                      {tx.cleared ? "Cleared" : "Pending"}
                    </span>
                  </td>
                </tr>
              ))}
              {!items.length && (
                <tr>
                  <td className="px-3 py-4 text-sm text-slate-200" colSpan={6}>
                    No recent transactions yet.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
