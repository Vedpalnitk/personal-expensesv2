export default function NotFound() {
  return (
    <main className="flex min-h-screen items-center justify-center bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 text-white">
      <div className="text-center space-y-2">
        <p className="text-sm uppercase tracking-[0.4em] text-slate-400">Page not found</p>
        <p className="text-lg font-semibold text-white">The requested route does not exist.</p>
      </div>
    </main>
  );
}
export const dynamic = "force-dynamic";
