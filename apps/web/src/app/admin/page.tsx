"use client";

import { useEffect, useMemo, useState } from "react";
import {
  AlertTriangle,
  Database,
  HardDrive,
  LogOut,
  ShieldCheck,
  Sparkles,
  Users,
} from "lucide-react";
import { GlassPanel } from "@/components/glass-panel";

type UserRole = "OWNER" | "ADMIN" | "MEMBER";
type UserItem = {
  id: string;
  email: string;
  name: string | null;
  role: UserRole;
  isActive: boolean;
  createdAt: string;
};

type AdminSection = {
  title: string;
  subtitle: string;
  items: { title: string; description: string }[];
};
type IngestionRun = {
  id: string;
  createdAt: string;
  sourceType: string;
  currency: string | null;
  dryRun: boolean;
  createdCount: number;
  modelUsed: string | null;
  usedLlm: boolean;
  warnings: unknown;
  accountName: string | null;
};
type AuditLogItem = {
  id: string;
  createdAt: string;
  action: string;
  entityType: string | null;
  entityId: string | null;
  metadata: unknown;
};

const adminSections: AdminSection[] = [
  {
    title: "User management",
    subtitle: "Control who can access Sparrow.",
    items: [
      { title: "Create admins", description: "Provision support accounts and send credentials." },
      { title: "Roles & access", description: "Maintain admin access with audit trails." },
      { title: "Disable accounts", description: "Freeze access without deleting data." },
    ],
  },
  {
    title: "Access & security",
    subtitle: "Monitor access hygiene.",
    items: [
      { title: "Session revokes", description: "Sign out users across devices instantly." },
      { title: "Failed logins", description: "Track recent failed authentication attempts." },
      { title: "Audit log", description: "Review sensitive admin actions." },
    ],
  },
  {
    title: "Data governance",
    subtitle: "Maintain data quality and retention.",
    items: [{ title: "Purge data", description: "Soft- or hard-delete user history." }],
  },
  {
    title: "Ingestion oversight",
    subtitle: "Keep ingestion healthy.",
    items: [
      { title: "Statement queue", description: "Monitor recent uploads and retries." },
      { title: "Rollbacks", description: "Revert failed imports safely." },
      { title: "Classifier status", description: "Track AI classification health." },
    ],
  },
];


type AdminTab = "overview" | "users" | "access" | "data" | "ingestion" | "audit" | "health";

export default function AdminPage() {
  const [authLoading, setAuthLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [users, setUsers] = useState<UserItem[]>([]);
  const [userLoading, setUserLoading] = useState(false);
  const [userError, setUserError] = useState<string | null>(null);
  const [showCreate, setShowCreate] = useState(false);
  const [createForm, setCreateForm] = useState({
    name: "",
    email: "",
    role: "ADMIN",
    password: "",
  });
  const [createSubmitting, setCreateSubmitting] = useState(false);
  const adminStats = useMemo(() => ({ accounts: 0, categories: 0 }), []);
  const [passwordResetTarget, setPasswordResetTarget] = useState<UserItem | null>(null);
  const [resetPassword, setResetPassword] = useState("");
  const [resetSubmitting, setResetSubmitting] = useState(false);
  const [activeTab, setActiveTab] = useState<AdminTab>("overview");
  const [roleFilter, setRoleFilter] = useState<"ALL" | UserRole>("ALL");
  const [statusFilter, setStatusFilter] = useState<"ALL" | "ACTIVE" | "INACTIVE">("ALL");
  const [searchFilter, setSearchFilter] = useState("");
  const [pageIndex, setPageIndex] = useState(1);
  const [sortKey, setSortKey] = useState<"name" | "email" | "role" | "status" | "createdAt">("createdAt");
  const [sortDirection, setSortDirection] = useState<"asc" | "desc">("desc");
  const pageSize = 8;
  const [notice, setNotice] = useState<string | null>(null);
  const [revokeTarget, setRevokeTarget] = useState<string>("all");
  const [revoking, setRevoking] = useState(false);
  const [ingestionRuns, setIngestionRuns] = useState<IngestionRun[]>([]);
  const [ingestionLoading, setIngestionLoading] = useState(false);
  const [ingestionError, setIngestionError] = useState<string | null>(null);
  const [auditLogs, setAuditLogs] = useState<AuditLogItem[]>([]);
  const [auditLoading, setAuditLoading] = useState(false);
  const [auditError, setAuditError] = useState<string | null>(null);

  const handleLogout = async () => {
    try {
      await fetch("/api/auth/logout", { method: "POST" });
    } finally {
      window.location.href = "/login";
    }
  };

  const handleRevokeSessions = async () => {
    setRevoking(true);
    setUserError(null);
    try {
      const response = await fetch("/api/admin/sessions/revoke", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(revokeTarget === "all" ? {} : { userId: revokeTarget }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        throw new Error(payload?.error || "Unable to revoke sessions.");
      }
      setNotice("Sessions revoked successfully.");
    } catch (err) {
      setUserError(err instanceof Error ? err.message : "Unable to revoke sessions.");
    } finally {
      setRevoking(false);
    }
  };

  useEffect(() => {
    let ignore = false;
    const load = async () => {
      try {
        setAuthLoading(true);
        const authResponse = await fetch("/api/auth/me", { cache: "no-store" });
        if (!authResponse.ok) {
          window.location.href = "/login";
          return;
        }
        const payload = await authResponse.json().catch(() => null);
        const isAdmin = Boolean(payload?.user?.isAdmin);
        if (!isAdmin) {
          window.location.href = "/login";
          return;
        }
        if (!ignore) {
          setError(null);
          setUserLoading(true);
          const usersResponse = await fetch("/api/users", { cache: "no-store" });
          if (usersResponse.ok) {
            const payload = await usersResponse.json().catch(() => null);
            if (!ignore) {
              setUsers(Array.isArray(payload?.users) ? payload.users : []);
            }
          } else {
            if (!ignore) {
              setUserError("Unable to load users.");
            }
          }
        }
      } finally {
        if (!ignore) setAuthLoading(false);
        if (!ignore) setUserLoading(false);
      }
    };
    load();
    return () => {
      ignore = true;
    };
  }, []);

  useEffect(() => {
    let ignore = false;
    const loadIngestion = async () => {
      if (activeTab !== "ingestion") return;
      setIngestionLoading(true);
      setIngestionError(null);
      try {
        const response = await fetch("/api/ingestion-runs?limit=20", { cache: "no-store" });
        const payload = await response.json().catch(() => null);
        if (!response.ok) {
          throw new Error(payload?.error || "Unable to load ingestion runs.");
        }
        if (!ignore) {
          setIngestionRuns(Array.isArray(payload?.runs) ? payload.runs : []);
        }
      } catch (err) {
        if (!ignore) {
          setIngestionError(err instanceof Error ? err.message : "Unable to load ingestion runs.");
        }
      } finally {
        if (!ignore) {
          setIngestionLoading(false);
        }
      }
    };
    void loadIngestion();
    return () => {
      ignore = true;
    };
  }, [activeTab]);

  useEffect(() => {
    let ignore = false;
    const loadAudit = async () => {
      if (activeTab !== "audit") return;
      setAuditLoading(true);
      setAuditError(null);
      try {
        const response = await fetch("/api/audit-logs?limit=20", { cache: "no-store" });
        const payload = await response.json().catch(() => null);
        if (!response.ok) {
          throw new Error(payload?.error || "Unable to load audit logs.");
        }
        if (!ignore) {
          setAuditLogs(Array.isArray(payload?.logs) ? payload.logs : []);
        }
      } catch (err) {
        if (!ignore) {
          setAuditError(err instanceof Error ? err.message : "Unable to load audit logs.");
        }
      } finally {
        if (!ignore) {
          setAuditLoading(false);
        }
      }
    };
    void loadAudit();
    return () => {
      ignore = true;
    };
  }, [activeTab]);

  const statusCards = useMemo(
    () => [
      { label: "Active users", value: String(users.filter((user) => user.isActive).length), icon: Users },
      { label: "Accounts tracked", value: String(adminStats.accounts), icon: ShieldCheck },
      { label: "Categories active", value: String(adminStats.categories), icon: HardDrive },
      { label: "DB latency", value: "—", icon: Database },
    ],
    [users, adminStats],
  );

  const filteredUsers = useMemo(() => {
    const needle = searchFilter.trim().toLowerCase();
    return users.filter((user) => {
      if (roleFilter !== "ALL" && user.role !== roleFilter) return false;
      if (statusFilter === "ACTIVE" && !user.isActive) return false;
      if (statusFilter === "INACTIVE" && user.isActive) return false;
      if (!needle) return true;
      return (
        user.email.toLowerCase().includes(needle) ||
        (user.name ?? "").toLowerCase().includes(needle)
      );
    });
  }, [users, roleFilter, statusFilter, searchFilter]);

  const sortedUsers = useMemo(() => {
    const sorted = [...filteredUsers];
    sorted.sort((a, b) => {
      let left = "";
      let right = "";
      switch (sortKey) {
        case "name":
          left = (a.name ?? a.email).toLowerCase();
          right = (b.name ?? b.email).toLowerCase();
          break;
        case "email":
          left = a.email.toLowerCase();
          right = b.email.toLowerCase();
          break;
        case "role":
          left = a.role;
          right = b.role;
          break;
        case "status":
          left = a.isActive ? "active" : "inactive";
          right = b.isActive ? "active" : "inactive";
          break;
        case "createdAt":
          left = a.createdAt;
          right = b.createdAt;
          break;
        default:
          left = a.email.toLowerCase();
          right = b.email.toLowerCase();
      }
      if (left < right) return sortDirection === "asc" ? -1 : 1;
      if (left > right) return sortDirection === "asc" ? 1 : -1;
      return 0;
    });
    return sorted;
  }, [filteredUsers, sortKey, sortDirection]);

  const totalPages = Math.max(1, Math.ceil(sortedUsers.length / pageSize));
  const pagedUsers = sortedUsers.slice((pageIndex - 1) * pageSize, pageIndex * pageSize);

  useEffect(() => {
    setPageIndex(1);
  }, [roleFilter, statusFilter, searchFilter, sortKey, sortDirection]);

  if (authLoading) {
    return (
      <main className="flex min-h-screen items-center justify-center bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 text-white">
        <p className="text-sm uppercase tracking-[0.4em] text-slate-400">Loading admin…</p>
      </main>
    );
  }

  if (error) {
    return (
      <main className="flex min-h-screen items-center justify-center bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 text-white">
        <div className="rounded-3xl border border-white/10 bg-white/5 p-6 text-center">
          <p className="text-sm uppercase tracking-[0.3em] text-rose-200">Restricted</p>
          <p className="mt-2 text-lg font-semibold text-white">{error}</p>
        </div>
      </main>
    );
  }

  return (
    <main className="min-h-screen bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 px-6 py-10 text-white">
      <div className="mx-auto flex w-full max-w-6xl flex-col gap-8">
        <header className="flex flex-col gap-6 rounded-3xl border border-white/10 bg-white/5 p-6">
          <div className="flex items-start justify-between gap-4">
            <div>
              <div className="inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/10 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200">
                <Sparkles className="h-3 w-3 text-cyan-200" />
                Admin portal
              </div>
              <h1 className="mt-4 text-3xl font-semibold text-white">Control center</h1>
              <p className="mt-2 max-w-2xl text-sm text-slate-300">
                Manage users, review access, and monitor data operations for Sparrow Expenses.
              </p>
            </div>
            <button
              type="button"
              onClick={handleLogout}
              className="inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/10 px-4 py-2 text-xs uppercase tracking-[0.3em] text-slate-100 hover:border-white/40"
            >
              <LogOut className="h-4 w-4" />
              Log out
            </button>
          </div>
          <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-4">
            {statusCards.map((card) => (
              <div key={card.label} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                <div className="flex items-center justify-between text-xs uppercase tracking-[0.3em] text-slate-400">
                  <span>{card.label}</span>
                  <card.icon className="h-4 w-4 text-cyan-200" />
                </div>
                <p className="mt-3 text-xl font-semibold text-white">{card.value}</p>
              </div>
            ))}
          </div>
        </header>

        {notice && (
          <div className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-slate-200">
            <span>{notice}</span>
            <button
              type="button"
              onClick={() => setNotice(null)}
              className="rounded-full border border-white/20 px-3 py-1 text-[10px] uppercase tracking-[0.3em] text-slate-300 hover:border-white/40"
            >
              Dismiss
            </button>
          </div>
        )}

        <div className="flex flex-wrap gap-2">
          {[
            { key: "overview", label: "Overview" },
            { key: "users", label: "User management" },
            { key: "access", label: "Access & security" },
            { key: "data", label: "Data governance" },
            { key: "ingestion", label: "Ingestion" },
            { key: "audit", label: "Audit trail" },
            { key: "health", label: "System health" },
          ].map((tab) => (
            <button
              key={tab.key}
              type="button"
              onClick={() => setActiveTab(tab.key as AdminTab)}
              className={`rounded-full border px-4 py-2 text-xs uppercase tracking-[0.3em] ${
                activeTab === tab.key
                  ? "border-white/40 bg-white/15 text-white"
                  : "border-white/10 bg-white/5 text-slate-300 hover:border-white/30 hover:text-white"
              }`}
            >
              {tab.label}
            </button>
          ))}
        </div>

        {activeTab === "overview" && (
          <div className="grid gap-6 lg:grid-cols-2">
            {adminSections.map((section) => (
              <GlassPanel
                key={section.title}
                variant="midnight"
                title={section.title}
                subtitle={section.subtitle}
              >
                <div className="space-y-4">
                  {section.items.map((item) => (
                    <div
                      key={item.title}
                      className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3"
                    >
                      <p className="text-sm font-semibold text-white">{item.title}</p>
                      <p className="text-xs text-slate-300">{item.description}</p>
                    </div>
                  ))}
                </div>
              </GlassPanel>
            ))}
            <GlassPanel
              variant="midnight"
              title="System health"
              subtitle="Signals requiring attention."
              actions={
                <button className="inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/10 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-100 hover:border-white/40">
                  <AlertTriangle className="h-4 w-4 text-amber-200" />
                  Review alerts
                </button>
              }
            >
              <div className="grid gap-4 md:grid-cols-3">
                {[
                  { label: "Ingestion backlog", value: "2 pending", tone: "text-amber-200" },
                  { label: "Failed logins", value: "0 today", tone: "text-emerald-200" },
                  { label: "Last backup", value: "2 hours ago", tone: "text-cyan-200" },
                ].map((item) => (
                  <div key={item.label} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                    <p className="text-xs uppercase tracking-[0.3em] text-slate-400">{item.label}</p>
                    <p className={`mt-2 text-lg font-semibold ${item.tone}`}>{item.value}</p>
                  </div>
                ))}
              </div>
            </GlassPanel>
          </div>
        )}

        {activeTab === "users" && (
          <GlassPanel
            variant="midnight"
            title="Admin users"
            subtitle="Review admin access and status."
            actions={
              <button
                type="button"
                onClick={() => setShowCreate((prev) => !prev)}
                className="inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/10 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-100 hover:border-white/40"
              >
                <Users className="h-4 w-4" />
                Create admin
              </button>
            }
          >
            {showCreate && (
              <form
                className="mb-6 grid gap-4 rounded-2xl border border-white/10 bg-white/5 p-4 text-sm"
                onSubmit={async (event) => {
                  event.preventDefault();
                  setCreateSubmitting(true);
                  setUserError(null);
                  try {
                    const response = await fetch("/api/users", {
                      method: "POST",
                      headers: { "Content-Type": "application/json" },
                      body: JSON.stringify(createForm),
                    });
                    const payload = await response.json().catch(() => null);
                    if (!response.ok) {
                      throw new Error(payload?.error || "Unable to create user.");
                    }
                    if (payload?.user) {
                      setUsers((prev) => [payload.user, ...prev]);
                    }
                    setCreateForm({ name: "", email: "", role: "ADMIN", password: "" });
                    setShowCreate(false);
                  } catch (err) {
                    setUserError(err instanceof Error ? err.message : "Unable to create user.");
                  } finally {
                    setCreateSubmitting(false);
                  }
                }}
              >
                <div className="grid gap-4 md:grid-cols-2">
                  <label className="flex flex-col gap-1">
                    <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Name</span>
                    <input
                      type="text"
                      value={createForm.name}
                      onChange={(event) => setCreateForm((prev) => ({ ...prev, name: event.target.value }))}
                      className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                      placeholder="Full name"
                      required
                    />
                  </label>
                  <label className="flex flex-col gap-1">
                    <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Email</span>
                    <input
                      type="email"
                      value={createForm.email}
                      onChange={(event) => setCreateForm((prev) => ({ ...prev, email: event.target.value }))}
                      className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                      placeholder="name@domain.com"
                      required
                    />
                  </label>
                </div>
                <div className="grid gap-4 md:grid-cols-2">
                  <label className="flex flex-col gap-1">
                    <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Role</span>
                    <select
                      value={createForm.role}
                      onChange={(event) => setCreateForm((prev) => ({ ...prev, role: event.target.value }))}
                      className="rounded-2xl border border-white/20 bg-slate-950/40 px-3 py-2 text-white"
                      disabled
                    >
                      <option value="ADMIN">Admin</option>
                    </select>
                  </label>
                  <label className="flex flex-col gap-1">
                    <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Password</span>
                    <input
                      type="password"
                      value={createForm.password}
                      onChange={(event) => setCreateForm((prev) => ({ ...prev, password: event.target.value }))}
                      className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                      placeholder="Temporary password"
                      required
                    />
                  </label>
                </div>
                {userError && (
                  <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 px-3 py-2 text-xs text-rose-100">
                    {userError}
                  </div>
                )}
                <div className="flex flex-wrap items-center gap-3">
                  <button
                    type="submit"
                    disabled={createSubmitting}
                    className="rounded-full border border-white/20 bg-white/10 px-4 py-2 text-xs uppercase tracking-[0.3em] text-white hover:border-white/40 disabled:opacity-60"
                  >
                    {createSubmitting ? "Creating…" : "Create admin"}
                  </button>
                  <button
                    type="button"
                    onClick={() => setShowCreate(false)}
                    className="text-xs uppercase tracking-[0.3em] text-slate-300 hover:text-white"
                  >
                    Cancel
                  </button>
                </div>
              </form>
            )}

            <div className="mb-4 grid gap-3 text-xs uppercase tracking-[0.3em] text-slate-300 md:grid-cols-4">
              <label className="flex flex-col gap-1 text-xs uppercase tracking-[0.3em] text-slate-300">
                <span>Search</span>
                <input
                  value={searchFilter}
                  onChange={(event) => setSearchFilter(event.target.value)}
                  className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-sm text-white normal-case tracking-normal"
                  placeholder="Email or name"
                />
              </label>
              <label className="flex flex-col gap-1 text-xs uppercase tracking-[0.3em] text-slate-300">
                <span>Role</span>
                <select
                  value={roleFilter}
                  onChange={(event) => setRoleFilter(event.target.value as "ALL" | UserRole)}
                  className="rounded-2xl border border-white/20 bg-slate-950/40 px-3 py-2 text-sm text-white normal-case tracking-normal"
                >
                  <option value="ALL">All roles</option>
                  <option value="OWNER">Owner</option>
                  <option value="ADMIN">Admin</option>
                  <option value="MEMBER">Member</option>
                </select>
              </label>
              <label className="flex flex-col gap-1 text-xs uppercase tracking-[0.3em] text-slate-300">
                <span>Status</span>
                <select
                  value={statusFilter}
                  onChange={(event) => setStatusFilter(event.target.value as "ALL" | "ACTIVE" | "INACTIVE")}
                  className="rounded-2xl border border-white/20 bg-slate-950/40 px-3 py-2 text-sm text-white normal-case tracking-normal"
                >
                  <option value="ALL">All status</option>
                  <option value="ACTIVE">Active</option>
                  <option value="INACTIVE">Inactive</option>
                </select>
              </label>
              <div className="flex items-end text-xs uppercase tracking-[0.3em] text-slate-300">
                <span className="rounded-full border border-white/15 bg-white/10 px-3 py-2 text-[10px]">
                  {filteredUsers.length} users
                </span>
              </div>
            </div>

            {userLoading ? (
              <p className="text-sm text-slate-300">Loading users…</p>
            ) : (
              <div className="overflow-hidden rounded-2xl border border-white/10 bg-white/5">
                <div className="grid grid-cols-[2fr_2fr_1fr_1fr_2fr] gap-3 border-b border-white/10 px-4 py-3 text-xs uppercase tracking-[0.3em] text-slate-400">
                  {[
                    { key: "name", label: "Name" },
                    { key: "email", label: "Email" },
                    { key: "role", label: "Role" },
                    { key: "status", label: "Status" },
                  ].map((column) => (
                    <button
                      key={column.key}
                      type="button"
                      onClick={() => {
                        if (sortKey === column.key) {
                          setSortDirection((prev) => (prev === "asc" ? "desc" : "asc"));
                        } else {
                          setSortKey(column.key as typeof sortKey);
                          setSortDirection("asc");
                        }
                      }}
                      className="flex items-center gap-2 text-left text-xs uppercase tracking-[0.3em] text-slate-400"
                    >
                      <span>{column.label}</span>
                      <span className="text-[10px] text-slate-500">
                        {sortKey === column.key ? (sortDirection === "asc" ? "↑" : "↓") : "·"}
                      </span>
                    </button>
                  ))}
                  <span className="text-right">Actions</span>
                </div>
                {pagedUsers.map((user) => (
                  <div
                    key={user.id}
                    className="grid grid-cols-[2fr_2fr_1fr_1fr_2fr] items-center gap-3 border-b border-white/10 px-4 py-3 text-sm text-slate-200 last:border-b-0"
                  >
                    <span className="font-semibold text-white">{user.name ?? user.email}</span>
                    <span className="text-xs text-slate-400">{user.email}</span>
                    <span className="text-xs uppercase tracking-[0.3em]">{user.role}</span>
                    <span className={user.isActive ? "text-emerald-200" : "text-rose-200"}>
                      {user.isActive ? "Active" : "Inactive"}
                    </span>
                    <div className="flex flex-wrap justify-end gap-2 text-[10px] uppercase tracking-[0.3em]">
                      <button
                        type="button"
                        onClick={async () => {
                          try {
                            const response = await fetch(`/api/users/${user.id}`, {
                              method: "PATCH",
                              headers: { "Content-Type": "application/json" },
                              body: JSON.stringify({ isActive: !user.isActive }),
                            });
                            const payload = await response.json().catch(() => null);
                            if (!response.ok) {
                              throw new Error(payload?.error || "Unable to update user.");
                            }
                            setUsers((prev) =>
                              prev.map((item) => (item.id === user.id ? payload.user : item)),
                            );
                          } catch (err) {
                            setUserError(err instanceof Error ? err.message : "Unable to update user.");
                          }
                        }}
                        className="rounded-full border border-white/15 bg-white/10 px-3 py-1 text-slate-200 hover:border-white/40"
                      >
                        {user.isActive ? "Disable" : "Enable"}
                      </button>
                      <button
                        type="button"
                        onClick={() => {
                          setPasswordResetTarget(user);
                          setResetPassword("");
                        }}
                        className="rounded-full border border-white/15 bg-white/10 px-3 py-1 text-slate-200 hover:border-white/40"
                      >
                        Reset
                      </button>
                    </div>
                  </div>
                ))}
                {!pagedUsers.length && (
                  <p className="px-4 py-6 text-sm text-slate-300">No users match these filters.</p>
                )}
              </div>
            )}

            <div className="mt-4 flex flex-wrap items-center justify-between gap-3 text-xs uppercase tracking-[0.3em] text-slate-300">
              <span>
                Page {pageIndex} of {totalPages}
              </span>
              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => setPageIndex((prev) => Math.max(1, prev - 1))}
                  disabled={pageIndex === 1}
                  className="rounded-full border border-white/15 bg-white/10 px-3 py-1 disabled:opacity-40"
                >
                  Prev
                </button>
                <button
                  type="button"
                  onClick={() => setPageIndex((prev) => Math.min(totalPages, prev + 1))}
                  disabled={pageIndex === totalPages}
                  className="rounded-full border border-white/15 bg-white/10 px-3 py-1 disabled:opacity-40"
                >
                  Next
                </button>
              </div>
            </div>
          </GlassPanel>
        )}

        {activeTab === "access" && (
          <GlassPanel
            variant="midnight"
            title="Access & security"
            subtitle="Monitor authentication and access posture."
          >
            <div className="mb-4 flex flex-wrap gap-2 text-xs uppercase tracking-[0.3em]">
              <button
                type="button"
                onClick={handleRevokeSessions}
                className="rounded-full border border-white/15 bg-white/10 px-3 py-1 text-slate-200 hover:border-white/40"
              >
                {revoking ? "Revoking…" : "Revoke sessions"}
              </button>
              <button
                type="button"
                onClick={() => setNotice("Failed login tracking will appear here once wired.")}
                className="rounded-full border border-white/15 bg-white/10 px-3 py-1 text-slate-200 hover:border-white/40"
              >
                View failed logins
              </button>
            </div>
            <div className="mb-4 flex flex-wrap items-center gap-3 rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-xs uppercase tracking-[0.3em] text-slate-300">
              <span>Revoke target</span>
              <select
                value={revokeTarget}
                onChange={(event) => setRevokeTarget(event.target.value)}
                className="rounded-full border border-white/15 bg-slate-950/40 px-3 py-1 text-xs uppercase tracking-[0.3em] text-white"
              >
                <option value="all">All sessions</option>
                {users.map((user) => (
                  <option key={user.id} value={user.id}>
                    {user.email}
                  </option>
                ))}
              </select>
            </div>
            <div className="space-y-4">
              {adminSections[1].items.map((item) => (
                <div key={item.title} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                  <p className="text-sm font-semibold text-white">{item.title}</p>
                  <p className="text-xs text-slate-300">{item.description}</p>
                </div>
              ))}
            </div>
          </GlassPanel>
        )}

        {activeTab === "data" && (
          <GlassPanel
            variant="midnight"
            title="Data governance"
            subtitle="Control data exports and retention."
          >
            <div className="mb-4 flex flex-wrap gap-2 text-xs uppercase tracking-[0.3em]">
              <button
                type="button"
                disabled
                className="rounded-full border border-white/10 bg-white/5 px-3 py-1 text-slate-500"
              >
                Purge data (coming soon)
              </button>
            </div>
            <div className="space-y-4">
              {adminSections[2].items.map((item) => (
                <div key={item.title} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                  <p className="text-sm font-semibold text-white">{item.title}</p>
                  <p className="text-xs text-slate-300">{item.description}</p>
                </div>
              ))}
            </div>
          </GlassPanel>
        )}

        {activeTab === "ingestion" && (
          <GlassPanel
            variant="midnight"
            title="Ingestion oversight"
            subtitle="Track statements and classification."
          >
            {ingestionLoading && <p className="text-sm text-slate-300">Loading ingestion runs…</p>}
            {ingestionError && (
              <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 px-3 py-2 text-xs text-rose-100">
                {ingestionError}
              </div>
            )}
            {!ingestionLoading && !ingestionError && (
              <div className="space-y-3">
                {ingestionRuns.length ? (
                  <div className="overflow-auto rounded-2xl border border-white/10">
                    <table className="min-w-full text-left text-xs text-slate-200">
                      <thead className="sticky top-0 bg-slate-900/80 text-[10px] uppercase tracking-[0.3em] text-slate-400">
                        <tr>
                          <th className="px-3 py-2">Date</th>
                          <th className="px-3 py-2">Account</th>
                          <th className="px-3 py-2">Source</th>
                          <th className="px-3 py-2">Model</th>
                          <th className="px-3 py-2">Records</th>
                          <th className="px-3 py-2">LLM</th>
                        </tr>
                      </thead>
                      <tbody>
                        {ingestionRuns.map((run) => (
                          <tr key={run.id} className="border-t border-white/5">
                            <td className="px-3 py-2 text-slate-300">
                              {new Date(run.createdAt).toLocaleString()}
                            </td>
                            <td className="px-3 py-2 text-white">
                              {run.accountName ?? "—"}
                            </td>
                            <td className="px-3 py-2 text-slate-200">
                              {run.sourceType.toUpperCase()}
                            </td>
                            <td className="px-3 py-2 text-slate-200">
                              {run.modelUsed ?? "unknown"}
                            </td>
                            <td className="px-3 py-2 text-slate-200">{run.createdCount}</td>
                            <td className="px-3 py-2">
                              <span
                                className={`rounded-full border px-2 py-0.5 text-[10px] uppercase tracking-[0.3em] ${
                                  run.usedLlm
                                    ? "border-cyan-300/40 bg-cyan-400/10 text-cyan-100"
                                    : "border-white/20 bg-white/5 text-slate-300"
                                }`}
                              >
                                {run.usedLlm ? "LLM" : "Heuristic"}
                              </span>
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                ) : (
                  <p className="text-xs text-slate-400">No ingestion runs yet.</p>
                )}
              </div>
            )}
          </GlassPanel>
        )}

        {activeTab === "audit" && (
          <GlassPanel
            variant="midnight"
            title="Audit trail"
            subtitle="Recent configuration and ingestion events."
          >
            {auditLoading && <p className="text-sm text-slate-300">Loading audit logs…</p>}
            {auditError && (
              <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 px-3 py-2 text-xs text-rose-100">
                {auditError}
              </div>
            )}
            {!auditLoading && !auditError && (
              <div className="space-y-3 text-sm text-slate-300">
                {auditLogs.length ? (
                  auditLogs.map((log) => (
                    <div key={log.id} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                      <p className="text-xs uppercase tracking-[0.3em] text-slate-400">
                        {new Date(log.createdAt).toLocaleString()}
                      </p>
                      <p className="text-sm font-semibold text-white">{log.action}</p>
                      <p className="text-xs text-slate-300">
                        {log.entityType ?? "—"} {log.entityId ? `· ${log.entityId.slice(0, 6)}` : ""}
                      </p>
                    </div>
                  ))
                ) : (
                  <p className="text-xs text-slate-400">No audit activity recorded yet.</p>
                )}
              </div>
            )}
          </GlassPanel>
        )}

        {activeTab === "health" && (
          <GlassPanel
            variant="midnight"
            title="System health"
            subtitle="Signals requiring attention."
            actions={
              <button className="inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/10 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-100 hover:border-white/40">
                <AlertTriangle className="h-4 w-4 text-amber-200" />
                Review alerts
              </button>
            }
          >
            <div className="grid gap-4 md:grid-cols-3">
              {[
                { label: "Ingestion backlog", value: "2 pending", tone: "text-amber-200" },
                { label: "Failed logins", value: "0 today", tone: "text-emerald-200" },
                { label: "Last backup", value: "2 hours ago", tone: "text-cyan-200" },
              ].map((item) => (
                <div key={item.label} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                  <p className="text-xs uppercase tracking-[0.3em] text-slate-400">{item.label}</p>
                  <p className={`mt-2 text-lg font-semibold ${item.tone}`}>{item.value}</p>
                </div>
              ))}
            </div>
          </GlassPanel>
        )}
      </div>

      {passwordResetTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/70 px-4">
          <div className="w-full max-w-md rounded-3xl border border-white/10 bg-slate-950/90 p-6 text-white shadow-2xl">
            <div className="flex items-start justify-between gap-4">
              <div>
                <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Reset password</p>
                <p className="mt-2 text-lg font-semibold text-white">{passwordResetTarget.email}</p>
                <p className="text-xs text-slate-400">Set a temporary password for this admin.</p>
              </div>
              <button
                type="button"
                onClick={() => setPasswordResetTarget(null)}
                className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200 hover:border-white/40"
              >
                Close
              </button>
            </div>
            <form
              className="mt-4 space-y-3"
              onSubmit={async (event) => {
                event.preventDefault();
                if (!passwordResetTarget) return;
                setResetSubmitting(true);
                setUserError(null);
                try {
                  const response = await fetch(`/api/users/${passwordResetTarget.id}`, {
                    method: "PATCH",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({ password: resetPassword }),
                  });
                  const payload = await response.json().catch(() => null);
                  if (!response.ok) {
                    throw new Error(payload?.error || "Unable to reset password.");
                  }
                  setPasswordResetTarget(null);
                  setResetPassword("");
                } catch (err) {
                  setUserError(err instanceof Error ? err.message : "Unable to reset password.");
                } finally {
                  setResetSubmitting(false);
                }
              }}
            >
              <label className="flex flex-col gap-1 text-sm">
                <span className="text-xs uppercase tracking-[0.3em] text-slate-300">New password</span>
                <input
                  type="password"
                  value={resetPassword}
                  onChange={(event) => setResetPassword(event.target.value)}
                  className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                  placeholder="Temporary password"
                  required
                />
              </label>
              <div className="flex items-center gap-3">
                <button
                  type="submit"
                  disabled={resetSubmitting}
                  className="rounded-full border border-white/20 bg-white/10 px-4 py-2 text-xs uppercase tracking-[0.3em] text-white hover:border-white/40 disabled:opacity-60"
                >
                  {resetSubmitting ? "Resetting…" : "Confirm reset"}
                </button>
                <button
                  type="button"
                  onClick={() => setPasswordResetTarget(null)}
                  className="text-xs uppercase tracking-[0.3em] text-slate-300 hover:text-white"
                >
                  Cancel
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </main>
  );
}
