"use client";

import { FormEvent, useState } from "react";
import { AppWindow, ArrowRight, Copyright, Crown, Gauge, Globe2, Sparkles, Smartphone, Tablet, Target, Wand2 } from "lucide-react";
import { GlassPanel } from "@/components/glass-panel";

export default function LoginPage() {
  const [authSubmitting, setAuthSubmitting] = useState(false);
  const [authError, setAuthError] = useState<string | null>(null);
  const [signupSubmitting, setSignupSubmitting] = useState(false);
  const [otpSubmitting, setOtpSubmitting] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);
  const [formNotice, setFormNotice] = useState<string | null>(null);
  const [view, setView] = useState<"login" | "signup" | "signupVerify" | "forgot" | "forgotVerify">("login");
  const [authForm, setAuthForm] = useState({ email: "", password: "" });
  const [registerForm, setRegisterForm] = useState({ name: "", email: "", password: "" });
  const [signupCode, setSignupCode] = useState("");
  const [resetEmail, setResetEmail] = useState("");
  const [resetCode, setResetCode] = useState("");
  const [resetPassword, setResetPassword] = useState("");

  const handleAuthChange = (event: React.ChangeEvent<HTMLInputElement>) => {
    const { name, value } = event.target;
    setAuthForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleRegisterChange = (event: React.ChangeEvent<HTMLInputElement>) => {
    const { name, value } = event.target;
    setRegisterForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleLogin = async (event: FormEvent) => {
    event.preventDefault();
    setAuthSubmitting(true);
    setAuthError(null);
    setFormNotice(null);
    try {
      const response = await fetch("/api/auth/login", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        credentials: "include",
        body: JSON.stringify(authForm),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        const message = (payload && payload.error) || "Unable to continue.";
        throw new Error(message);
      }
      window.location.href = "/";
    } catch (err) {
      setAuthError(err instanceof Error ? err.message : "Unable to continue.");
    } finally {
      setAuthSubmitting(false);
    }
  };

  const handleSignupRequest = async (event: FormEvent) => {
    event.preventDefault();
    setSignupSubmitting(true);
    setFormError(null);
    setFormNotice(null);
    try {
      const response = await fetch("/api/auth/signup/request-otp", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        credentials: "include",
        body: JSON.stringify(registerForm),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        const message = (payload && payload.error) || "Unable to continue.";
        throw new Error(message);
      }
      setView("signupVerify");
      if (payload?.devCode) {
        setFormNotice(`Dev mode: Your code is ${payload.devCode}`);
      } else {
        setFormNotice("We emailed your one-time code. Enter it below to finish setup.");
      }
    } catch (err) {
      setFormError(err instanceof Error ? err.message : "Unable to continue.");
    } finally {
      setSignupSubmitting(false);
    }
  };

  const handleSignupVerify = async (event: FormEvent) => {
    event.preventDefault();
    setOtpSubmitting(true);
    setFormError(null);
    setFormNotice(null);
    try {
      const response = await fetch("/api/auth/signup/verify-otp", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        credentials: "include",
        body: JSON.stringify({ email: registerForm.email, code: signupCode }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        const message = (payload && payload.error) || "Unable to verify code.";
        throw new Error(message);
      }
      window.location.href = "/";
    } catch (err) {
      setFormError(err instanceof Error ? err.message : "Unable to verify code.");
    } finally {
      setOtpSubmitting(false);
    }
  };

  const handleResetRequest = async (event: FormEvent) => {
    event.preventDefault();
    setOtpSubmitting(true);
    setFormError(null);
    setFormNotice(null);
    try {
      const response = await fetch("/api/auth/password/request-reset", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email: resetEmail }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        const message = (payload && payload.error) || "Unable to send reset code.";
        throw new Error(message);
      }
      setView("forgotVerify");
      if (payload?.devCode) {
        setFormNotice(`Dev mode: Your code is ${payload.devCode}`);
      } else {
        setFormNotice("If the email exists, a reset code is on the way.");
      }
    } catch (err) {
      setFormError(err instanceof Error ? err.message : "Unable to send reset code.");
    } finally {
      setOtpSubmitting(false);
    }
  };

  const handleResetVerify = async (event: FormEvent) => {
    event.preventDefault();
    setOtpSubmitting(true);
    setFormError(null);
    setFormNotice(null);
    try {
      const response = await fetch("/api/auth/password/verify-otp", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email: resetEmail, code: resetCode, password: resetPassword }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        const message = (payload && payload.error) || "Unable to reset password.";
        throw new Error(message);
      }
      setView("login");
      setAuthForm((prev) => ({ ...prev, email: resetEmail }));
      setFormNotice("Password updated. Sign in with your new password.");
    } catch (err) {
      setFormError(err instanceof Error ? err.message : "Unable to reset password.");
    } finally {
      setOtpSubmitting(false);
    }
  };

  const goTo = (next: "login" | "signup" | "signupVerify" | "forgot" | "forgotVerify") => {
    setView(next);
    setFormError(null);
    setFormNotice(null);
    setAuthError(null);
  };

  const panelTitle =
    view === "login"
      ? "Sign in"
      : view === "signup"
        ? "Create user"
        : view === "signupVerify"
          ? "Verify email"
          : view === "forgot"
            ? "Reset password"
            : "Enter reset code";
  const panelSubtitle =
    view === "login"
      ? "Access your Sparrow workspace."
      : view === "signup"
        ? "Create an owner account to start a new workspace."
        : view === "signupVerify"
          ? "Enter the code we sent to your inbox."
          : view === "forgot"
            ? "We will email a one-time code."
            : "Set a new password for your account.";

  return (
    <main className="relative flex min-h-screen flex-col overflow-hidden bg-slate-950 text-white [@keyframes:pulse-draw]{from{stroke-dashoffset:320}to{stroke-dashoffset:0}} [@keyframes:pulse-fill]{from{opacity:0}to{opacity:1}} [@keyframes:feature-fade]{from{opacity:0;transform:translateY(12px)}to{opacity:1;transform:translateY(0)}}">
      <div className="pointer-events-none absolute -left-40 top-20 h-96 w-96 rounded-full bg-cyan-500/20 blur-[140px]" />
      <div className="pointer-events-none absolute right-0 top-0 h-[32rem] w-[32rem] rounded-full bg-indigo-500/30 blur-[170px]" />
      <div className="pointer-events-none absolute bottom-0 right-1/3 h-[26rem] w-[26rem] rounded-full bg-fuchsia-500/20 blur-[160px]" />

      <div className="relative mx-auto flex w-full max-w-6xl flex-1 flex-col items-stretch gap-10 px-6 py-10 lg:flex-row lg:items-center lg:py-12">
        <section className="flex-1 space-y-8">
          <div className="inline-flex items-center gap-3 rounded-full border border-white/20 bg-white/10 px-5 py-2.5 text-sm font-semibold uppercase tracking-[0.5em] text-white shadow-[0_10px_30px_rgba(56,189,248,0.18)]">
            <Sparkles className="h-4 w-4 text-cyan-200" />
            Sparrow Expenses
          </div>
          <div className="space-y-5">
            <h1 className="text-4xl font-semibold leading-tight text-white sm:text-5xl">
              Your money story,
              <br />
              organized and intentional.
            </h1>
            <p className="max-w-xl text-base text-slate-300">
              Upload your statements and Sparrow will understand, categorize, and populate your ledger.
              No account linking required, so your data stays in your control.
            </p>
          </div>
          <div className="max-w-xl rounded-3xl border border-white/10 bg-gradient-to-br from-white/10 via-white/5 to-transparent p-5">
            <div className="flex items-center justify-between text-xs uppercase tracking-[0.3em] text-slate-200">
              <span>Money pulse</span>
            </div>
            <div className="mt-5 rounded-2xl border border-white/10 bg-slate-950/40 p-3">
              <svg viewBox="0 0 320 120" className="h-24 w-full">
                <defs>
                  <linearGradient id="pulseLine" x1="0" y1="0" x2="1" y2="0">
                    <stop offset="0%" stopColor="#f472b6" stopOpacity="0.9" />
                    <stop offset="55%" stopColor="#a855f7" stopOpacity="0.85" />
                    <stop offset="100%" stopColor="#22d3ee" stopOpacity="0.9" />
                  </linearGradient>
                  <linearGradient id="pulseFill" x1="0" y1="0" x2="0" y2="1">
                    <stop offset="0%" stopColor="#67e8f9" stopOpacity="0.35" />
                    <stop offset="100%" stopColor="#0f172a" stopOpacity="0" />
                  </linearGradient>
                </defs>
                <path
                  d="M 10 88 C 32 40, 64 28, 96 52 C 118 70, 142 62, 164 40 C 186 18, 214 24, 236 44 C 258 64, 284 60, 310 30 L 310 110 L 10 110 Z"
                  fill="url(#pulseFill)"
                  className="opacity-70"
                />
                <path
                  d="M 10 88 C 32 40, 64 28, 96 52 C 118 70, 142 62, 164 40 C 186 18, 214 24, 236 44 C 258 64, 284 60, 310 30"
                  fill="none"
                  stroke="url(#pulseLine)"
                  strokeWidth="5"
                  strokeLinecap="round"
                  className="drop-shadow-[0_0_10px_rgba(244,114,182,0.35)] drop-shadow-[0_0_12px_rgba(34,211,238,0.45)]"
                />
              </svg>
              <div className="mt-2 flex justify-between text-[0.65rem] uppercase tracking-[0.2em] text-slate-400">
                <span>Week 1</span>
                <span>Week 4</span>
              </div>
            </div>
          </div>
          <div className="grid max-w-xl gap-4 sm:grid-cols-2">
            {[
              {
                title: "Unified ledger",
                detail: "Upload statements and unify transactions in one timeline.",
                icon: Gauge,
              },
              {
                title: "Goal-focused",
                detail: "Progress tracking with clear milestones and priorities.",
                icon: Target,
              },
              {
                title: "Secure by design",
                detail: "No bank connections required. Import files only.",
                icon: Wand2,
              },
              {
                title: "Multi-currency view",
                detail: "Monitor holdings across primary and secondary currencies.",
                icon: Globe2,
              },
            ].map((item) => (
              <div
                key={item.title}
                className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-slate-200"
              >
                <div className="flex items-center gap-2 text-sm font-semibold text-white">
                  <item.icon className="h-4 w-4 text-cyan-200" />
                  {item.title}
                </div>
                <p className="text-xs text-slate-400">{item.detail}</p>
              </div>
            ))}
          </div>
        </section>

        <section className="flex w-full flex-col gap-6 lg:w-[24rem]">
          <GlassPanel variant="midnight" title={panelTitle} subtitle={panelSubtitle}>
            {formNotice && (
              <div className="rounded-2xl border border-cyan-200/30 bg-cyan-200/10 px-3 py-2 text-xs text-cyan-100">
                {formNotice}
              </div>
            )}
            {view === "login" && (
              <form className="space-y-4 text-sm" onSubmit={handleLogin}>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Email</span>
                  <input
                    type="email"
                    name="email"
                    value={authForm.email}
                    onChange={handleAuthChange}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="you@domain.com"
                    required
                  />
                </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Password</span>
                  <input
                    type="password"
                    name="password"
                    value={authForm.password}
                    onChange={handleAuthChange}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="••••••••"
                    required
                  />
                </label>
                {authError && (
                  <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 px-3 py-2 text-xs text-rose-100">
                    {authError}
                  </div>
                )}
                <button
                  type="submit"
                  disabled={authSubmitting}
                  className="w-full rounded-full border border-white/20 bg-white/10 px-4 py-2 text-sm font-semibold text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-60"
                >
                  <span className="inline-flex items-center justify-center gap-2">
                    {authSubmitting ? "Working…" : "Enter Sparrow"}
                    {!authSubmitting && <ArrowRight className="h-4 w-4" />}
                  </span>
                </button>
                <button
                  type="button"
                  onClick={() => goTo("forgot")}
                  className="w-full text-xs font-semibold uppercase tracking-[0.3em] text-slate-300 transition hover:text-white"
                >
                  Forgot password
                </button>
                <p className="text-center text-xs text-slate-400">
                  Sessions are encrypted and stored securely.
                </p>
              </form>
            )}
            {view === "signup" && (
              <form className="space-y-4 text-sm" onSubmit={handleSignupRequest}>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Name</span>
                    <input
                      type="text"
                      name="name"
                      value={registerForm.name}
                      onChange={handleRegisterChange}
                      className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                      placeholder="User name"
                      required
                    />
                  </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Email</span>
                  <input
                    type="email"
                    name="email"
                    value={registerForm.email}
                    onChange={handleRegisterChange}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="user@domain.com"
                    required
                  />
                </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Password</span>
                  <input
                    type="password"
                    name="password"
                    value={registerForm.password}
                    onChange={handleRegisterChange}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="Create a password"
                    required
                  />
                </label>
                {formError && (
                  <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 px-3 py-2 text-xs text-rose-100">
                    {formError}
                  </div>
                )}
                <button
                  type="submit"
                  disabled={signupSubmitting}
                  className="w-full rounded-full border border-white/20 bg-white/10 px-4 py-2 text-sm font-semibold text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-60"
                >
                  <span className="inline-flex items-center justify-center gap-2">
                    {signupSubmitting ? "Sending…" : "Send verification code"}
                    {!signupSubmitting && <Crown className="h-4 w-4" />}
                  </span>
                </button>
              </form>
            )}
            {view === "signupVerify" && (
              <form className="space-y-4 text-sm" onSubmit={handleSignupVerify}>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Email</span>
                  <input
                    type="email"
                    value={registerForm.email}
                    onChange={(event) => setRegisterForm((prev) => ({ ...prev, email: event.target.value }))}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="user@domain.com"
                    required
                  />
                </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Code</span>
                  <input
                    type="text"
                    value={signupCode}
                    onChange={(event) => setSignupCode(event.target.value)}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="6-digit code"
                    required
                  />
                </label>
                {formError && (
                  <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 px-3 py-2 text-xs text-rose-100">
                    {formError}
                  </div>
                )}
                <button
                  type="submit"
                  disabled={otpSubmitting}
                  className="w-full rounded-full border border-white/20 bg-white/10 px-4 py-2 text-sm font-semibold text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-60"
                >
                  <span className="inline-flex items-center justify-center gap-2">
                    {otpSubmitting ? "Verifying…" : "Verify & enter"}
                    {!otpSubmitting && <ArrowRight className="h-4 w-4" />}
                  </span>
                </button>
              </form>
            )}
            {view === "forgot" && (
              <form className="space-y-4 text-sm" onSubmit={handleResetRequest}>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Email</span>
                  <input
                    type="email"
                    value={resetEmail}
                    onChange={(event) => setResetEmail(event.target.value)}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="you@domain.com"
                    required
                  />
                </label>
                {formError && (
                  <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 px-3 py-2 text-xs text-rose-100">
                    {formError}
                  </div>
                )}
                <button
                  type="submit"
                  disabled={otpSubmitting}
                  className="w-full rounded-full border border-white/20 bg-white/10 px-4 py-2 text-sm font-semibold text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-60"
                >
                  <span className="inline-flex items-center justify-center gap-2">
                    {otpSubmitting ? "Sending…" : "Send reset code"}
                    {!otpSubmitting && <ArrowRight className="h-4 w-4" />}
                  </span>
                </button>
              </form>
            )}
            {view === "forgotVerify" && (
              <form className="space-y-4 text-sm" onSubmit={handleResetVerify}>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Email</span>
                  <input
                    type="email"
                    value={resetEmail}
                    onChange={(event) => setResetEmail(event.target.value)}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="you@domain.com"
                    required
                  />
                </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Code</span>
                  <input
                    type="text"
                    value={resetCode}
                    onChange={(event) => setResetCode(event.target.value)}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="6-digit code"
                    required
                  />
                </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">New password</span>
                  <input
                    type="password"
                    value={resetPassword}
                    onChange={(event) => setResetPassword(event.target.value)}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="Create a new password"
                    required
                  />
                </label>
                {formError && (
                  <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 px-3 py-2 text-xs text-rose-100">
                    {formError}
                  </div>
                )}
                <button
                  type="submit"
                  disabled={otpSubmitting}
                  className="w-full rounded-full border border-white/20 bg-white/10 px-4 py-2 text-sm font-semibold text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-60"
                >
                  <span className="inline-flex items-center justify-center gap-2">
                    {otpSubmitting ? "Updating…" : "Reset password"}
                    {!otpSubmitting && <ArrowRight className="h-4 w-4" />}
                  </span>
                </button>
              </form>
            )}

            <div className="mt-4 flex flex-col gap-2 text-xs font-semibold uppercase tracking-[0.3em] text-slate-300">
              {view === "login" && (
                <button type="button" onClick={() => goTo("signup")} className="transition hover:text-white">
                  Create user
                </button>
              )}
              {view !== "login" && (
                <button type="button" onClick={() => goTo("login")} className="transition hover:text-white">
                  Back to sign in
                </button>
              )}
              {view === "signupVerify" && (
                <button type="button" onClick={() => goTo("signup")} className="transition hover:text-white">
                  Edit details
                </button>
              )}
              {view === "forgotVerify" && (
                <button type="button" onClick={() => goTo("forgot")} className="transition hover:text-white">
                  Resend reset code
                </button>
              )}
            </div>
          </GlassPanel>
        </section>
      </div>
      <div className="relative mx-auto mt-auto w-full max-w-6xl px-6 pb-6">
        <div className="flex flex-col gap-3 border-t border-white/8 pt-4 text-[0.62rem] uppercase tracking-[0.24em] text-slate-500 sm:flex-row sm:items-center sm:justify-between">
          <div className="flex flex-wrap items-center gap-2">
            {[
              { icon: Smartphone, label: "iOS app coming soon" },
              { icon: Tablet, label: "iPad app coming soon" },
              { icon: AppWindow, label: "Android app coming soon" },
            ].map((item) => (
              <div
                key={item.label}
                className="inline-flex items-center gap-2 rounded-full border border-white/6 bg-white/[0.02] px-3 py-1"
              >
                <item.icon className="h-3 w-3 text-slate-400" />
                <span>{item.label}</span>
              </div>
            ))}
          </div>
          <div className="flex flex-col gap-1.5 sm:items-end">
            <p className="inline-flex items-center gap-2">
              <Copyright className="h-3 w-3 text-slate-400" />
              <span>Sparrow-Invest</span>
            </p>
            <p className="inline-flex items-center gap-2">
              <Copyright className="h-3 w-3 text-slate-400" />
              <span>Auv AI Labs Pvt Limited</span>
            </p>
          </div>
        </div>
      </div>
    </main>
  );
}
