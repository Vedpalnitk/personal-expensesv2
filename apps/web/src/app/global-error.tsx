"use client";

type GlobalErrorProps = {
  error: Error & { digest?: string };
  reset: () => void;
};

export default function GlobalError({ error, reset }: GlobalErrorProps) {
  return (
    <html lang="en">
      <body className="min-h-screen bg-slate-950 text-white">
        <div className="flex min-h-screen items-center justify-center px-6">
          <div className="max-w-md space-y-4 text-center">
            <p className="text-sm uppercase tracking-[0.3em] text-slate-400">Something went wrong</p>
            <p className="text-lg font-semibold text-white">{error?.message || "Unexpected error"}</p>
            <p className="text-xs text-slate-400">Digest: {error?.digest ?? "n/a"}</p>
            <button
              type="button"
              onClick={() => {
                if (typeof reset === "function") {
                  reset();
                } else if (typeof window !== "undefined") {
                  window.location.reload();
                }
              }}
              className="rounded-full border border-white/30 bg-white/10 px-4 py-2 text-xs font-semibold uppercase tracking-wide text-white transition hover:border-white/60"
            >
              Try again
            </button>
          </div>
        </div>
      </body>
    </html>
  );
}
