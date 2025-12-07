import React from "react";

type MetricsCardProps = {
  label: string;
  value: string;
  accent: string;
  icon: React.ComponentType<{ className?: string }>;
  caption?: string;
};

export function MetricsCard({ label, value, accent, icon: Icon, caption }: MetricsCardProps) {
  return (
    <div className="flex items-center justify-between rounded-3xl border border-white/10 bg-white/5 px-4 py-3 text-white">
      <div>
        <p className="text-xs uppercase tracking-[0.3em] text-slate-300">{label}</p>
        <p className="text-xl font-semibold">{value}</p>
        {caption && <p className="text-[11px] text-slate-300">{caption}</p>}
      </div>
      <div className={`flex h-10 w-10 items-center justify-center rounded-2xl ${accent}`}>
        <Icon className="h-5 w-5" />
      </div>
    </div>
  );
}
