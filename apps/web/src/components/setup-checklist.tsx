import { ReactNode } from "react";
import { CheckCircle2, Circle } from "lucide-react";
import { GlassPanel } from "@/components/glass-panel";

export type SetupStep = {
  id: string;
  title: string;
  description: string;
  done: boolean;
  optional?: boolean;
  action?: ReactNode;
};

type SetupChecklistProps = {
  steps: SetupStep[];
  completedCount: number;
  onDismiss: () => void;
};

export function SetupChecklist({ steps, completedCount, onDismiss }: SetupChecklistProps) {
  return (
    <GlassPanel
      variant="graphite"
      title="Setup checklist"
      subtitle={`Complete ${completedCount}/${steps.length} steps to finish setup`}
      actions={
        <button
          type="button"
          onClick={onDismiss}
          className="rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs font-semibold text-white hover:border-white/40"
        >
          Dismiss
        </button>
      }
    >
      <div className="space-y-3">
        {steps.map((step) => (
          <div
            key={step.id}
            className="flex flex-col gap-3 rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-white md:flex-row md:items-center md:justify-between"
          >
            <div className="flex items-start gap-3">
              {step.done ? (
                <CheckCircle2 className="mt-0.5 h-5 w-5 text-emerald-300" />
              ) : (
                <Circle className="mt-0.5 h-5 w-5 text-slate-500" />
              )}
              <div>
                <p className="text-sm font-semibold text-white">
                  {step.title}
                  {step.optional && (
                    <span className="ml-2 rounded-full border border-white/20 bg-white/10 px-2 py-0.5 text-[9px] uppercase tracking-[0.3em] text-slate-300">
                      Optional
                    </span>
                  )}
                </p>
                <p className="text-xs text-slate-300">{step.description}</p>
              </div>
            </div>
            <div className="flex items-center gap-2">
              {step.done ? (
                <span className="rounded-full border border-emerald-300/40 bg-emerald-400/10 px-3 py-1 text-[10px] uppercase tracking-[0.3em] text-emerald-100">
                  Done
                </span>
              ) : (
                step.action
              )}
            </div>
          </div>
        ))}
      </div>
    </GlassPanel>
  );
}
