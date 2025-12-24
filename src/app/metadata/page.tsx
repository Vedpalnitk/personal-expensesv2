"use client";

import { ChangeEvent, useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { Check, ChevronDown, FileUp, Loader2, PencilLine, Plus, RefreshCw, Sparkles, Trash2 } from "lucide-react";
import { GlassPanel } from "@/components/glass-panel";
import blueprint from "@/data/category-blueprints.json";

type MetadataCategory = {
  id: string;
  name: string;
  kind: "INCOME" | "EXPENSE";
  isSystem: boolean;
  slug: string;
  isActive: boolean;
};

type AccountCategory = "SAVINGS" | "DEPOSIT" | "INVESTMENT" | "CREDIT_CARD";

type MetadataAccount = {
  id: string;
  name: string;
  category: AccountCategory;
  currency: string;
  balance?: {
    available: number;
    cleared: number;
    pending: number;
  };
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

type MetadataResponse = {
  currencies: {
    available: string[];
    selected: {
      primary: string;
      secondary: string | null;
    };
  };
  categories: {
    income: MetadataCategory[];
    expense: MetadataCategory[];
  };
  accounts: MetadataAccount[];
};

type IngestionFormState = {
  sourceType: "csv" | "text" | "pdf" | "ofx";
  content: string;
  accountHint: string;
  currency: string;
  dryRun: boolean;
};

type BlueprintCategory = {
  key: string;
  name: string;
  kind: "INCOME" | "EXPENSE";
  group: string;
};

const currencyDescriptions: Record<string, string> = {
  INR: "Indian Rupee",
  USD: "US Dollar",
  EUR: "Euro",
  GBP: "British Pound",
  SGD: "Singapore Dollar",
};
const PRIMARY_EXPENSE_GROUP = "HOME";
const accountCategoryMeta: { key: AccountCategory; label: string; description: string }[] = [
  { key: "SAVINGS", label: "Savings", description: "Daily-use and emergency accounts" },
  { key: "DEPOSIT", label: "Deposits", description: "Recurring deposits and term deposits" },
  { key: "INVESTMENT", label: "Investments", description: "Brokerage, mutual fund, retirement accounts" },
  { key: "CREDIT_CARD", label: "Credit Cards", description: "Cards to track repayments and statements" },
];

const arrayBufferToBase64 = (buffer: ArrayBuffer) => {
  let binary = "";
  const bytes = new Uint8Array(buffer);
  for (let i = 0; i < bytes.byteLength; i += 1) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary);
};

// Group categories by their group field from blueprint
function groupCategoriesByGroup(categories: MetadataCategory[]): Map<string, MetadataCategory[]> {
  const blueprintMap = new Map<string, BlueprintCategory>();
  (blueprint as BlueprintCategory[]).forEach((cat) => {
    blueprintMap.set(cat.key, cat);
  });

  const grouped = new Map<string, MetadataCategory[]>();

  categories.forEach((cat) => {
    // First try exact match
    let blueprintCat = blueprintMap.get(cat.slug);

    // If no exact match, try to find a blueprint entry with similar base slug
    // This handles renamed categories that have slugs like "expense-salon-time" instead of "expense-salon"
    if (!blueprintCat) {
      for (const [key, value] of blueprintMap.entries()) {
        // Check if the category slug starts with a blueprint key (base pattern)
        // e.g., "expense-salon-time" starts with "expense-salon"
        if (cat.slug.startsWith(key) || key.startsWith(cat.slug.split('-').slice(0, -1).join('-'))) {
          blueprintCat = value;
          break;
        }
      }
    }

    const group = blueprintCat?.group || "Other";

    if (!grouped.has(group)) {
      grouped.set(group, []);
    }
    grouped.get(group)!.push(cat);
  });

  return grouped;
}

export default function MetadataPage() {
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [successMessage, setSuccessMessage] = useState("");
  const [metadataData, setMetadataData] = useState<MetadataResponse | null>(null);
  const [primaryCurrency, setPrimaryCurrency] = useState("INR");
  const [secondaryCurrency, setSecondaryCurrency] = useState<string | null>(null);
  const [categories, setCategories] = useState<MetadataCategory[]>([]);
  const [draftNames, setDraftNames] = useState<Record<string, string>>({});
  const [editingCategoryId, setEditingCategoryId] = useState<string | null>(null);
  const [categoryBusyId, setCategoryBusyId] = useState<string | null>(null);
  const [selectedCategoryIds, setSelectedCategoryIds] = useState<Set<string>>(new Set());
  const [incomeExpanded, setIncomeExpanded] = useState(true);
  const [expandedExpenseGroups, setExpandedExpenseGroups] = useState<Set<string>>(new Set());
  const [accounts, setAccounts] = useState<MetadataAccount[]>([]);
  const [accountDrafts, setAccountDrafts] = useState<Record<string, { name: string; currency: string }>>({});
  const [editingAccountId, setEditingAccountId] = useState<string | null>(null);
  const [accountBusyId, setAccountBusyId] = useState<string | null>(null);
  const [newAccountForms, setNewAccountForms] = useState<Record<AccountCategory, { name: string; currency: string }>>(() =>
    accountCategoryMeta.reduce(
      (acc, meta) => {
        acc[meta.key] = { name: "", currency: "INR" };
        return acc;
      },
      {} as Record<AccountCategory, { name: string; currency: string }>,
    ),
  );
  const [ingestionFormState, setIngestionFormState] = useState<IngestionFormState>({
    sourceType: "csv",
    content: "",
    accountHint: "",
    currency: "",
    dryRun: true,
  });
  const [ingestionSubmitting, setIngestionSubmitting] = useState(false);
  const [ingestionWarnings, setIngestionWarnings] = useState<string[]>([]);

  useEffect(() => {
    const load = async () => {
      try {
        const response = await fetch("/api/metadata", { cache: "no-store" });
        if (!response.ok) throw new Error("Unable to load metadata");
        const payload: MetadataResponse = await response.json();
        setMetadataData(payload);
        setPrimaryCurrency(payload.currencies.selected.primary);
        setSecondaryCurrency(payload.currencies.selected.secondary ?? null);
        const loadedCategories = [...payload.categories.income, ...payload.categories.expense];
        setCategories(loadedCategories);
        setSelectedCategoryIds(
          new Set(loadedCategories.filter((category) => category.isActive).map((category) => category.id)),
        );
        setDraftNames(
          loadedCategories.reduce<Record<string, string>>((acc, category) => {
            acc[category.id] = category.name;
            return acc;
          }, {}),
        );
        const loadedAccounts = payload.accounts ?? [];
        setAccounts(loadedAccounts);
        setAccountDrafts(
          loadedAccounts.reduce<Record<string, { name: string; currency: string }>>((acc, account) => {
            acc[account.id] = { name: account.name, currency: account.currency };
            return acc;
          }, {}),
        );
        setNewAccountForms(
          accountCategoryMeta.reduce<Record<AccountCategory, { name: string; currency: string }>>((acc, meta) => {
            acc[meta.key] = { name: "", currency: payload.currencies.selected.primary };
            return acc;
          }, {} as Record<AccountCategory, { name: string; currency: string }>),
        );
      } catch (err) {
        setError(err instanceof Error ? err.message : "Unable to load metadata");
      } finally {
        setLoading(false);
      }
    };
    load();
  }, []);

  const incomeCategories = useMemo(
    () => categories.filter((category) => category.kind === "INCOME"),
    [categories],
  );
  const expenseCategories = useMemo(
    () => categories.filter((category) => category.kind === "EXPENSE"),
    [categories],
  );

  const splitBySelection = useCallback(
    (items: MetadataCategory[]) => {
      const active: MetadataCategory[] = [];
      const inactive: MetadataCategory[] = [];
      items.forEach((item) => {
        if (selectedCategoryIds.has(item.id)) {
          active.push(item);
        } else {
          inactive.push(item);
        }
      });
      active.sort((a, b) => a.name.localeCompare(b.name));
      inactive.sort((a, b) => a.name.localeCompare(b.name));
      return { active, inactive };
    },
    [selectedCategoryIds],
  );

  const incomeSplit = useMemo(() => splitBySelection(incomeCategories), [incomeCategories, splitBySelection]);

  const expenseGroups = useMemo(() => {
    const grouped = groupCategoriesByGroup(expenseCategories);
    const mapped = Array.from(grouped.entries()).map(([group, items]) => {
      const { active, inactive } = splitBySelection(items);
      return { group, active, inactive };
    });
    return mapped.sort((a, b) => {
      const aIsPrimary = a.group === PRIMARY_EXPENSE_GROUP;
      const bIsPrimary = b.group === PRIMARY_EXPENSE_GROUP;
      if (aIsPrimary && !bIsPrimary) return -1;
      if (bIsPrimary && !aIsPrimary) return 1;
      return a.group.localeCompare(b.group);
    });
  }, [expenseCategories, splitBySelection]);
  const groupedAccounts = useMemo(
    () =>
      accountCategoryMeta.map((meta) => ({
        ...meta,
        items: accounts.filter((account) => account.category === meta.key),
      })),
    [accounts],
  );
  const ingestionCurrencyOptions = useMemo(
    () => metadataData?.currencies.available ?? ["INR"],
    [metadataData?.currencies.available],
  );
  const canSubmitIngestion = ingestionFormState.content.trim().length > 0 && !!ingestionFormState.sourceType;

  useEffect(() => {
    const refreshAccountBalances = async () => {
      try {
        const response = await fetch("/api/accounts", { cache: "no-store" });
        if (!response.ok) return;
        const payload = await response.json();
        if (Array.isArray(payload?.accounts)) {
          setAccounts(payload.accounts);
        }
      } catch {
        // best-effort; ignore
      }
    };
    void refreshAccountBalances();
  }, []);

  useEffect(() => {
    setExpandedExpenseGroups((current) => {
      if (!expenseGroups.length) {
        return new Set<string>();
      }
      const next = new Set<string>();
      expenseGroups.forEach(({ group }) => {
        if (current.has(group)) {
          next.add(group);
        }
      });
      if (!next.size) {
        const primary = expenseGroups.find(({ group }) => group === PRIMARY_EXPENSE_GROUP);
        if (primary) {
          next.add(primary.group);
        } else {
          next.add(expenseGroups[0].group);
        }
      }
      return next;
    });
  }, [expenseGroups]);

  const activeExpenseCount = useMemo(
    () => expenseGroups.reduce((sum, current) => sum + current.active.length, 0),
    [expenseGroups],
  );
  const activeIncomeCount = incomeSplit.active.length;
  const totalActiveCount = activeIncomeCount + activeExpenseCount;
  const totalCategories = categories.length;
  const areAllExpenseGroupsExpanded =
    expenseGroups.length > 0 && expandedExpenseGroups.size === expenseGroups.length;
  const totalAccounts = accounts.length;
  useEffect(() => {
    setAccountDrafts((prev) =>
      accounts.reduce<Record<string, { name: string; currency: string }>>((acc, account) => {
        acc[account.id] = prev[account.id] ?? { name: account.name, currency: account.currency };
        return acc;
      }, {}),
    );
  }, [accounts]);
  useEffect(() => {
    setNewAccountForms((prev) =>
      accountCategoryMeta.reduce<Record<AccountCategory, { name: string; currency: string }>>((acc, meta) => {
        const existing = prev[meta.key] ?? { name: "", currency: primaryCurrency };
        acc[meta.key] = existing.name ? existing : { ...existing, currency: primaryCurrency };
        return acc;
      }, {} as Record<AccountCategory, { name: string; currency: string }>),
    );
  }, [primaryCurrency]);

  const toggleCategorySelection = (categoryId: string) => {
    setSelectedCategoryIds((prev) => {
      const next = new Set(prev);
      if (next.has(categoryId)) {
        next.delete(categoryId);
      } else {
        next.add(categoryId);
      }
      return next;
    });
  };

  const handleNewAccountFormChange = (
    category: AccountCategory,
    field: "name" | "currency",
    value: string,
  ) => {
    setNewAccountForms((prev) => ({
      ...prev,
      [category]: {
        ...prev[category],
        [field]: value,
      },
    }));
  };

  const handleCreateAccount = async (category: AccountCategory) => {
    const form = newAccountForms[category];
    const name = form?.name?.trim();
    const currency = form?.currency || primaryCurrency;
    if (!name) {
      setError("Account name is required");
      return;
    }
    setAccountBusyId(`create-${category}`);
    setError(null);
    setSuccessMessage("");
    try {
      const response = await fetch("/api/accounts", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ name, category, currency }),
      });
      if (!response.ok) {
        const payload = await response.json();
        throw new Error(payload.error ?? "Failed to create account");
      }
      const payload = await response.json();
      setAccounts((prev) => [...prev, payload.account]);
      setNewAccountForms((prev) => ({
        ...prev,
        [category]: { name: "", currency: primaryCurrency },
      }));
      setSuccessMessage("Account added");
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to create account");
    } finally {
      setAccountBusyId(null);
    }
  };

  const handleAccountDraftChange = (
    accountId: string,
    field: "name" | "currency",
    value: string,
  ) => {
    setAccountDrafts((prev) => ({
      ...prev,
      [accountId]: {
        ...prev[accountId],
        [field]: value,
      },
    }));
  };

  const handleUpdateAccount = async (accountId: string) => {
    const draft = accountDrafts[accountId];
    if (!draft) return;
    const name = draft.name.trim();
    if (!name) {
      setError("Account name is required");
      return;
    }
    const currency = draft.currency;
    setAccountBusyId(accountId);
    setError(null);
      setSuccessMessage("");
    try {
      const response = await fetch("/api/accounts", {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ id: accountId, name, currency }),
      });
      if (!response.ok) {
        const payload = await response.json();
        throw new Error(payload.error ?? "Failed to update account");
      }
      const payload = await response.json();
      setAccounts((prev) => prev.map((account) => (account.id === accountId ? payload.account : account)));
      setEditingAccountId(null);
      setSuccessMessage("Account updated");
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to update account");
    } finally {
      setAccountBusyId(null);
    }
  };

  const handleDeleteAccount = async (accountId: string) => {
    setAccountBusyId(accountId);
    setError(null);
    setSuccessMessage("");
    try {
      const response = await fetch("/api/accounts", {
        method: "DELETE",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ id: accountId }),
      });
      if (!response.ok) {
        const payload = await response.json();
        throw new Error(payload.error ?? "Failed to delete account");
      }
      setAccounts((prev) => prev.filter((account) => account.id !== accountId));
      setSuccessMessage("Account removed");
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to delete account");
    } finally {
      setAccountBusyId(null);
      if (editingAccountId === accountId) {
        setEditingAccountId(null);
      }
    }
  };

  const markAccountTransactionsCleared = async (ids: string[]) => {
    if (!ids.length) return;
    try {
      const response = await fetch("/api/accounts/clear", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ ids }),
      });
      if (!response.ok) {
        const payload = await response.json().catch(() => null);
        throw new Error(payload?.error ?? "Unable to clear transactions");
      }
      setSuccessMessage("Transactions marked cleared");
      // Refresh accounts with latest balances
      const refresh = await fetch("/api/accounts", { cache: "no-store" });
      if (refresh.ok) {
        const payload = await refresh.json();
        if (Array.isArray(payload?.accounts)) {
          setAccounts(payload.accounts);
        }
      }
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to clear transactions");
    }
  };

  const submitIngestion = async () => {
    if (!canSubmitIngestion) return;
    setIngestionSubmitting(true);
    setIngestionWarnings([]);
    setError(null);
    setSuccessMessage("");
    try {
      const response = await fetch("/api/imports", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          ...ingestionFormState,
          currency: ingestionFormState.currency || undefined,
        }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        const message = (payload && typeof payload.error === "string" && payload.error) || "Failed to ingest statement";
        throw new Error(message);
      }
      if (payload?.warnings?.length) {
        setIngestionWarnings(payload.warnings as string[]);
      }
      setSuccessMessage(
        ingestionFormState.dryRun
          ? "Dry run complete. Review warnings and rerun to persist."
          : `Statement ingested: ${payload?.createdCount ?? 0} records processed`,
      );
      const refresh = await fetch("/api/metadata", { cache: "no-store" });
      if (refresh.ok) {
        const refreshed: MetadataResponse = await refresh.json();
        setMetadataData(refreshed);
        setPrimaryCurrency(refreshed.currencies.selected.primary);
        setSecondaryCurrency(refreshed.currencies.selected.secondary ?? null);
        const loadedCategories = [...refreshed.categories.income, ...refreshed.categories.expense];
        setCategories(loadedCategories);
        setSelectedCategoryIds(
          new Set(loadedCategories.filter((category) => category.isActive).map((category) => category.id)),
        );
        setAccounts(refreshed.accounts ?? []);
      }
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to ingest statement");
    } finally {
      setIngestionSubmitting(false);
    }
  };

  const handleCancelAccountEdit = (accountId: string) => {
    setEditingAccountId(null);
    const existing = accounts.find((account) => account.id === accountId);
    if (!existing) return;
    setAccountDrafts((prev) => ({
      ...prev,
      [accountId]: { name: existing.name, currency: existing.currency },
    }));
  };

  const renderAccountCard = (account: MetadataAccount) => {
    const draft = accountDrafts[account.id] ?? { name: account.name, currency: account.currency };
    const isEditing = editingAccountId === account.id;
    const busy = accountBusyId === account.id;
    return (
      <div key={account.id} className="rounded-2xl border border-white/10 bg-white/5 p-3">
        {isEditing ? (
          <div className="space-y-3">
            <input
              className="w-full rounded-xl border border-white/15 bg-white/5 px-3 py-2 text-sm text-white"
              value={draft.name}
              onChange={(event) => handleAccountDraftChange(account.id, "name", event.target.value)}
              placeholder="Account name"
            />
            <select
              className="w-full rounded-xl border border-white/15 bg-white/5 px-3 py-2 text-sm text-white"
              value={draft.currency}
              onChange={(event) => handleAccountDraftChange(account.id, "currency", event.target.value)}
            >
              {metadataData?.currencies.available.map((currency) => (
                <option key={currency} value={currency} className="bg-slate-900">
                  {currency} · {currencyDescriptions[currency] ?? ""}
                </option>
              ))}
            </select>
            <div className="flex gap-2">
              <button
                type="button"
                disabled={busy}
                onClick={() => handleUpdateAccount(account.id)}
                className="flex flex-1 items-center justify-center gap-2 rounded-lg bg-gradient-to-r from-cyan-400 to-emerald-400 px-3 py-1.5 text-xs font-semibold text-slate-900 disabled:opacity-50"
              >
                {busy ? <Loader2 className="h-3 w-3 animate-spin" /> : <Check className="h-3 w-3" />}
                Save
              </button>
              <button
                type="button"
                onClick={() => handleCancelAccountEdit(account.id)}
                className="flex flex-1 items-center justify-center gap-2 rounded-lg border border-white/20 px-3 py-1.5 text-xs text-slate-300"
              >
                Cancel
              </button>
            </div>
          </div>
        ) : (
          <div className="space-y-2">
            <div className="flex items-start justify-between gap-2">
              <div>
                <p className="text-sm font-semibold text-white">{account.name}</p>
                <p className="text-xs uppercase tracking-[0.3em] text-slate-400">{account.currency}</p>
                {account.balance && (
                  <p className="text-sm text-emerald-200">
                    {account.balance.available.toLocaleString()} available{" "}
                    <span className="text-[11px] text-slate-300">
                      cleared {account.balance.cleared.toLocaleString()} · pending {account.balance.pending.toLocaleString()}
                    </span>
                  </p>
                )}
              </div>
              <div className="flex gap-2">
                <button
                  type="button"
                  onClick={() => setEditingAccountId(account.id)}
                  className="rounded-full border border-white/20 p-1.5 text-slate-300 hover:border-white/40 hover:text-white"
                >
                  <PencilLine className="h-3.5 w-3.5" />
                </button>
                <button
                  type="button"
                  disabled={accountBusyId === account.id}
                  onClick={() => handleDeleteAccount(account.id)}
                  className="rounded-full border border-white/20 p-1.5 text-rose-200 hover:border-rose-300 hover:text-rose-100 disabled:opacity-50"
                >
                  {accountBusyId === account.id ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Trash2 className="h-3.5 w-3.5" />}
                </button>
              </div>
            </div>
            {account.recent && account.recent.length > 0 && (
              <div className="space-y-1 rounded-xl border border-white/5 bg-white/5 p-2 text-xs text-slate-200">
                <div className="flex items-center justify-between">
                  <span className="uppercase tracking-[0.3em] text-slate-300">Recent</span>
                  <span className="text-[11px] text-slate-400">Cleared?</span>
                </div>
                {account.recent.map((tx) => (
                  <div key={tx.id} className="flex items-center justify-between gap-2">
                    <div>
                      <p className="font-semibold text-white">
                        {tx.amount >= 0 ? "+" : ""}
                        {tx.amount.toLocaleString()} · {new Date(tx.postedAt).toISOString().slice(0, 10)}
                      </p>
                      <p className="text-[11px] text-slate-300">{tx.description}</p>
                    </div>
                    <button
                      type="button"
                      onClick={() => markAccountTransactionsCleared([tx.id])}
                      className={`rounded-full border px-2 py-1 text-[11px] font-semibold ${
                        tx.cleared
                          ? "border-emerald-300 bg-emerald-400/20 text-emerald-100"
                          : "border-white/30 bg-white/10 text-white hover:border-white/60"
                      }`}
                    >
                      {tx.cleared ? "Cleared" : "Mark"}
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}
      </div>
    );
  };

  const toggleExpenseGroup = (group: string) => {
    setExpandedExpenseGroups((prev) => {
      const next = new Set(prev);
      if (next.has(group)) {
        next.delete(group);
      } else {
        next.add(group);
      }
      return next;
    });
  };

  const setAllExpenseGroups = (expandAll: boolean) => {
    if (expandAll) {
      setExpandedExpenseGroups(new Set(expenseGroups.map(({ group }) => group)));
    } else {
      setExpandedExpenseGroups(new Set());
    }
  };

  const handleSave = async () => {
    setSaving(true);
    setSuccessMessage("");
    setError(null);
    try {
      const response = await fetch("/api/metadata", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          primaryCurrency,
          secondaryCurrency: secondaryCurrency ?? null,
          selectedCategoryIds: Array.from(selectedCategoryIds),
        }),
      });
      if (!response.ok) {
        const payload = await response.json();
        throw new Error(payload.error ?? "Failed to save settings");
      }
      setCategories((prev) =>
        prev.map((category) => ({
          ...category,
          isActive: selectedCategoryIds.has(category.id),
        })),
      );
      setSuccessMessage("Metadata updated successfully");
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to save settings");
    } finally {
      setSaving(false);
    }
  };

  const handleRenameCategory = async (id: string) => {
    const value = draftNames[id]?.trim();
    if (!value) return;
    setCategoryBusyId(id);
    setError(null);
    setSuccessMessage("");
    try {
      const response = await fetch("/api/metadata/categories", {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ id, name: value }),
      });
      if (!response.ok) {
        const payload = await response.json();
        throw new Error(payload.error ?? "Failed to update category");
      }
      const payload = await response.json();
      setCategories((prev) => prev.map((category) => (category.id === id ? payload.category : category)));
      setDraftNames((prev) => ({ ...prev, [id]: payload.category.name }));
      setSuccessMessage("Category renamed");
      setEditingCategoryId(null);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to update category");
    } finally {
      setCategoryBusyId(null);
    }
  };

  const renderCategoryTile = (category: MetadataCategory) => {
    const value = draftNames[category.id] ?? category.name;
    const hasChanged = value.trim() !== category.name;
    const isEditing = editingCategoryId === category.id;
    const isSelected = selectedCategoryIds.has(category.id);
    const tileClassName = [
      "group relative rounded-2xl border p-4 transition-all",
      isSelected
        ? "border-emerald-400/60 bg-emerald-400/[0.08] shadow-lg shadow-emerald-500/10"
        : "border-white/10 bg-gradient-to-br from-white/5 to-white/[0.02] hover:border-white/20 hover:shadow-lg hover:shadow-cyan-500/10",
    ].join(" ");

    return (
      <div key={category.id} className={tileClassName}>
        {isEditing ? (
          <div className="space-y-3">
            <input
              className="w-full rounded-xl border border-white/20 bg-white/5 px-3 py-2 text-sm text-white outline-none focus:border-cyan-400/50 focus:ring-2 focus:ring-cyan-400/20"
              value={value}
              onChange={(event) => setDraftNames((prev) => ({ ...prev, [category.id]: event.target.value }))}
              autoFocus
            />
            <div className="flex gap-2">
              <button
                type="button"
                disabled={!hasChanged || categoryBusyId === category.id}
                onClick={() => handleRenameCategory(category.id)}
                className="flex flex-1 items-center justify-center gap-2 rounded-lg bg-gradient-to-r from-cyan-500 to-emerald-500 px-3 py-1.5 text-xs font-medium text-slate-900 transition-opacity disabled:opacity-40"
              >
                {categoryBusyId === category.id ? (
                  <>
                    <Loader2 className="h-3 w-3 animate-spin" />
                    Saving
                  </>
                ) : (
                  <>
                    <Check className="h-3 w-3" />
                    Save
                  </>
                )}
              </button>
              <button
                type="button"
                onClick={() => {
                  setEditingCategoryId(null);
                  setDraftNames((prev) => ({ ...prev, [category.id]: category.name }));
                }}
                className="rounded-lg border border-white/20 px-3 py-1.5 text-xs text-slate-300 transition-colors hover:bg-white/5"
              >
                Cancel
              </button>
            </div>
          </div>
        ) : (
          <div className="flex items-center justify-between">
            <div className="flex-1">
              <p className="text-sm font-medium text-white">{category.name}</p>
            </div>
            <button
              type="button"
              onClick={() => setEditingCategoryId(category.id)}
              className="rounded-lg border border-white/10 p-2 text-slate-400 opacity-0 transition-all hover:border-cyan-400/50 hover:text-cyan-400 group-hover:opacity-100"
            >
              <PencilLine className="h-3.5 w-3.5" />
            </button>
          </div>
        )}
        <div className="mt-4 flex items-center justify-between gap-2">
          <span
            className={`rounded-full px-3 py-1 text-xs font-semibold ${
              isSelected ? "bg-emerald-400/20 text-emerald-200" : "bg-white/5 text-slate-300"
            }`}
          >
            {isSelected ? "Active" : "Hidden"}
          </span>
          <button
            type="button"
            onClick={() => toggleCategorySelection(category.id)}
            className={`flex items-center gap-1.5 rounded-full px-3 py-1 text-xs font-semibold transition ${
              isSelected
                ? "bg-emerald-400/90 text-slate-900 hover:bg-emerald-300"
                : "bg-white/10 text-white hover:bg-white/20"
            }`}
          >
            {isSelected ? <Check className="h-3 w-3" /> : <Plus className="h-3 w-3" />}
            {isSelected ? "Selected" : "Activate"}
          </button>
        </div>
      </div>
    );
  };

  const renderEmptyState = (message: string) => (
    <div className="rounded-2xl border border-dashed border-white/10 bg-white/5 p-4 text-center text-xs uppercase tracking-[0.3em] text-slate-500">
      {message}
    </div>
  );

  if (loading) {
    return (
      <main className="flex min-h-screen items-center justify-center bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 text-white">
        <Loader2 className="h-8 w-8 animate-spin text-cyan-300" />
      </main>
    );
  }

  if (error && !metadataData) {
    return (
      <main className="flex min-h-screen flex-col items-center justify-center gap-4 bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 text-white">
        <p className="text-sm text-slate-300">{error}</p>
        <Link
          href="/"
          className="rounded-full border border-white/20 px-4 py-2 text-xs uppercase tracking-[0.3em] text-white"
        >
          Back to dashboard
        </Link>
      </main>
    );
  }

  return (
    <main className="min-h-screen bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 px-4 py-10 text-white">
      <div className="mx-auto flex max-w-7xl flex-col gap-8">
        <div className="flex flex-col gap-4 md:flex-row md:items-center md:justify-between">
          <div>
            <div className="flex items-center gap-2">
              <Sparkles className="h-6 w-6 text-cyan-400" />
              <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Console settings</p>
            </div>
            <h1 className="text-3xl font-semibold text-white">Metadata & Categories</h1>
            <p className="text-sm text-slate-300">Control household currencies and budgeting categories.</p>
          </div>
          <div className="flex flex-wrap gap-3">
            <Link
              href="/"
              className="rounded-full border border-white/20 px-4 py-2 text-xs uppercase tracking-[0.3em] text-white transition-colors hover:bg-white/5"
            >
              Back to dashboard
            </Link>
            <button
              type="button"
              onClick={handleSave}
              disabled={saving}
              className="flex items-center gap-2 rounded-full bg-gradient-to-r from-cyan-400 to-emerald-400 px-6 py-2 text-sm font-semibold text-slate-900 shadow-lg shadow-cyan-500/30 transition-opacity disabled:opacity-50"
            >
              {saving ? (
                <>
                  <Loader2 className="h-4 w-4 animate-spin" />
                  Saving
                </>
              ) : (
                <>
                  <RefreshCw className="h-4 w-4" />
                  Save metadata
                </>
              )}
            </button>
          </div>
        </div>

        {successMessage && (
          <div className="rounded-3xl border border-emerald-400/40 bg-emerald-400/10 px-4 py-3 text-sm text-emerald-200">
            {successMessage}
          </div>
        )}
        {error && metadataData && (
          <div className="rounded-3xl border border-rose-400/40 bg-rose-400/10 px-4 py-3 text-sm text-rose-200">
            {error}
          </div>
        )}
        {totalCategories > 0 && (
          <div className="flex flex-wrap gap-3 text-xs text-slate-300">
            <span className="rounded-full border border-emerald-400/40 px-3 py-1 text-emerald-200">
              Active categories: {totalActiveCount}
            </span>
            <span className="rounded-full border border-white/10 px-3 py-1">
              Hidden categories: {totalCategories - totalActiveCount}
            </span>
          </div>
        )}

        <GlassPanel className="space-y-6">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Currencies</p>
            <h2 className="text-2xl font-semibold text-white">Dual currency preferences</h2>
          </div>
          <div className="grid gap-6 md:grid-cols-2">
            <div className="space-y-2">
              <p className="text-sm uppercase tracking-[0.3em] text-slate-300">Primary currency</p>
              <select
                value={primaryCurrency}
                onChange={(event) => setPrimaryCurrency(event.target.value)}
                className="w-full rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-white transition-colors focus:border-cyan-400/50 focus:outline-none focus:ring-2 focus:ring-cyan-400/20"
              >
                {metadataData?.currencies.available.map((currency) => (
                  <option key={currency} value={currency} disabled={currency === secondaryCurrency} className="bg-slate-800">
                    {currency} · {currencyDescriptions[currency] ?? ""}
                  </option>
                ))}
              </select>
            </div>
            <div className="space-y-2">
              <div className="flex items-center justify-between text-sm uppercase tracking-[0.3em] text-slate-300">
                <p>Secondary currency</p>
                <span className="text-[0.55rem] normal-case tracking-normal text-slate-400">Optional</span>
              </div>
              <select
                value={secondaryCurrency ?? ""}
                onChange={(event) => {
                  const value = event.target.value;
                  setSecondaryCurrency(value ? value : null);
                }}
                className="w-full rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-white transition-colors focus:border-cyan-400/50 focus:outline-none focus:ring-2 focus:ring-cyan-400/20"
              >
                <option value="" className="bg-slate-800 text-slate-400">
                  None · show amounts in primary currency only
                </option>
                {metadataData?.currencies.available
                  .filter((currency) => currency !== primaryCurrency)
                  .map((currency) => (
                    <option key={currency} value={currency} className="bg-slate-800">
                    {currency} · {currencyDescriptions[currency] ?? ""}
                    </option>
                  ))}
              </select>
            </div>
          </div>
        </GlassPanel>

        <IngestionPanelSection
          form={ingestionFormState}
          setForm={(updater) => setIngestionFormState((prev) => updater(prev))}
          currencyOptions={ingestionCurrencyOptions}
          canSubmit={canSubmitIngestion}
          submitting={ingestionSubmitting}
          warnings={ingestionWarnings}
          onSubmit={submitIngestion}
        />

        <GlassPanel className="space-y-6">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Accounts</p>
              <h2 className="text-2xl font-semibold text-white">Accounts & institutions</h2>
              <p className="text-sm text-slate-300">Organize savings, deposits, investments, and cards with their home currency.</p>
            </div>
            <span className="rounded-full border border-white/15 px-4 py-1.5 text-xs text-slate-200">
              {totalAccounts} account{totalAccounts === 1 ? "" : "s"}
            </span>
          </div>
          <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-4">
            {groupedAccounts.map(({ key, label, description, items }) => (
              <div key={key} className="space-y-4 rounded-2xl border border-white/10 bg-white/5 p-4">
                <div className="space-y-1">
                  <p className="text-xs uppercase tracking-[0.3em] text-slate-400">{label}</p>
                  <p className="text-[11px] text-slate-400">{description}</p>
                </div>
                <div className="space-y-3">
                  {items.length ? (
                    items.map((account) => renderAccountCard(account))
                  ) : (
                    <p className="rounded-xl border border-dashed border-white/15 bg-white/5 px-3 py-4 text-center text-[10px] uppercase tracking-[0.3em] text-slate-500">
                      No accounts yet
                    </p>
                  )}
                </div>
                <div className="space-y-2">
                  <input
                    className="w-full rounded-2xl border border-white/15 bg-white/5 px-3 py-2 text-sm text-white"
                    placeholder={`Add ${label} account`}
                    value={newAccountForms[key].name}
                    onChange={(event) => handleNewAccountFormChange(key, "name", event.target.value)}
                  />
                  <select
                    className="w-full rounded-2xl border border-white/15 bg-white/5 px-3 py-2 text-sm text-white"
                    value={newAccountForms[key].currency}
                    onChange={(event) => handleNewAccountFormChange(key, "currency", event.target.value)}
                  >
                    {metadataData?.currencies.available.map((currency) => (
                      <option key={currency} value={currency} className="bg-slate-900">
                        {currency} · {currencyDescriptions[currency] ?? ""}
                      </option>
                    ))}
                  </select>
                  <button
                    type="button"
                    onClick={() => handleCreateAccount(key)}
                    disabled={accountBusyId === `create-${key}`}
                    className="flex w-full items-center justify-center gap-2 rounded-full bg-white/90 px-3 py-2 text-xs font-semibold text-slate-900 disabled:opacity-60"
                  >
                    {accountBusyId === `create-${key}` ? <Loader2 className="h-3.5 w-3.5 animate-spin" /> : <Plus className="h-3.5 w-3.5" />}
                    Add {label}
                  </button>
                </div>
              </div>
            ))}
          </div>
        </GlassPanel>

        <GlassPanel className="space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Categories</p>
              <h2 className="text-2xl font-semibold text-white">Income categories</h2>
              <p className="text-sm text-slate-300">
                Manage all income sources without scrolling past expense groups.
              </p>
            </div>
            <button
              type="button"
              onClick={() => setIncomeExpanded((prev) => !prev)}
              className="rounded-full border border-white/15 px-4 py-1.5 text-xs font-semibold uppercase tracking-[0.25em] text-slate-200 transition hover:border-white/40"
            >
              {incomeExpanded ? "Collapse" : "Expand"}
            </button>
          </div>
          {incomeExpanded && (
            <>
              <div className="flex flex-wrap gap-3 text-xs text-slate-300">
                <span className="rounded-full border border-emerald-400/40 px-3 py-1 text-emerald-200">
                  Active: {incomeSplit.active.length}
                </span>
                <span className="rounded-full border border-white/10 px-3 py-1">
                  Available: {incomeSplit.inactive.length}
                </span>
              </div>
              <div className="grid gap-6 lg:grid-cols-2">
                <div className="space-y-2">
                  <div className="flex items-center justify-between text-xs uppercase tracking-[0.3em] text-slate-400">
                    <span>Active</span>
                    <span className="text-[0.6rem] normal-case tracking-normal text-emerald-200">Visible in dropdowns</span>
                  </div>
                  <div className="max-h-64 overflow-y-auto pr-1">
                    <div className="grid gap-4 sm:grid-cols-2">
                      {incomeSplit.active.length
                        ? incomeSplit.active.map((category) => renderCategoryTile(category))
                        : renderEmptyState("No active income categories")}
                    </div>
                  </div>
                </div>
                <div className="space-y-2">
                  <div className="flex items-center justify-between text-xs uppercase tracking-[0.3em] text-slate-400">
                    <span>Available</span>
                    <span className="text-[0.6rem] normal-case tracking-normal text-slate-300">Tap to activate</span>
                  </div>
                  <div className="max-h-64 overflow-y-auto pr-1">
                    <div className="grid gap-4 sm:grid-cols-2">
                      {incomeSplit.inactive.length
                        ? incomeSplit.inactive.map((category) => renderCategoryTile(category))
                        : renderEmptyState("All income categories active")}
                    </div>
                  </div>
                </div>
              </div>
            </>
          )}
        </GlassPanel>

        <GlassPanel className="space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Expense categories</p>
              <h2 className="text-2xl font-semibold text-white">Group selection</h2>
              <p className="text-sm text-slate-300">
                Collapse any group you rarely touch—the summary chips stay visible so you still see counts at a glance.
              </p>
            </div>
            <button
              type="button"
              onClick={() => setAllExpenseGroups(!areAllExpenseGroupsExpanded)}
              className="rounded-full border border-white/15 px-4 py-1.5 text-xs font-semibold uppercase tracking-[0.25em] text-slate-200 transition hover:border-white/40"
            >
              {areAllExpenseGroupsExpanded ? "Collapse all" : "Expand all"}
            </button>
          </div>
          <div className="flex flex-wrap gap-3 text-xs text-slate-300">
            <span className="rounded-full border border-emerald-400/40 px-3 py-1 text-emerald-200">
              Active: {activeExpenseCount}
            </span>
            <span className="rounded-full border border-white/10 px-3 py-1">
              Available: {totalCategories - totalActiveCount}
            </span>
          </div>
          <div className="space-y-3">
            {expenseGroups.map(({ group, active, inactive }) => {
              const isExpanded = expandedExpenseGroups.has(group);
              return (
                <div
                  key={group}
                  className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3 transition hover:border-white/20"
                >
                  <button
                    type="button"
                    onClick={() => toggleExpenseGroup(group)}
                    className="flex w-full items-center justify-between gap-4 text-left"
                  >
                    <div>
                      <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Expense Group</p>
                      <p className="text-lg font-semibold text-white">{group}</p>
                      <div className="mt-1 flex flex-wrap gap-2 text-xs text-slate-300">
                        <span className="rounded-full border border-emerald-400/30 px-3 py-0.5 text-emerald-200">
                          Active {active.length}
                        </span>
                        <span className="rounded-full border border-white/10 px-3 py-0.5">
                          Available {inactive.length}
                        </span>
                      </div>
                    </div>
                    <ChevronDown
                      className={`h-4 w-4 text-slate-200 transition-transform ${isExpanded ? "rotate-180" : ""}`}
                    />
                  </button>
                  {isExpanded && (
                    <div className="mt-4 grid gap-4 lg:grid-cols-2">
                      <div className="space-y-2">
                        <div className="flex items-center justify-between text-xs uppercase tracking-[0.3em] text-slate-400">
                          <span>Active</span>
                          <span className="text-[0.6rem] normal-case tracking-normal text-emerald-200">
                            Visible in dropdowns
                          </span>
                        </div>
                        <div className="max-h-64 overflow-y-auto pr-1">
                          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
                            {active.length
                              ? active.map((category) => renderCategoryTile(category))
                              : renderEmptyState(`No active ${group} categories`)}
                          </div>
                        </div>
                      </div>
                      <div className="space-y-2">
                        <div className="flex items-center justify-between text-xs uppercase tracking-[0.3em] text-slate-400">
                          <span>Available</span>
                          <span className="text-[0.6rem] normal-case tracking-normal text-slate-300">Tap to activate</span>
                        </div>
                        <div className="max-h-64 overflow-y-auto pr-1">
                          <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-3">
                            {inactive.length
                              ? inactive.map((category) => renderCategoryTile(category))
                              : renderEmptyState(`All ${group} categories active`)}
                          </div>
                        </div>
                      </div>
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </GlassPanel>
      </div>
    </main>
  );
}

type IngestionPanelSectionProps = {
  form: IngestionFormState;
  setForm: (updater: (prev: IngestionFormState) => IngestionFormState) => void;
  currencyOptions: string[];
  canSubmit: boolean;
  submitting: boolean;
  warnings: string[];
  onSubmit: () => void;
};

function IngestionPanelSection({
  form,
  setForm,
  currencyOptions,
  canSubmit,
  submitting,
  warnings,
  onSubmit,
}: IngestionPanelSectionProps) {
  const handleFileChange = useCallback(
    (event: ChangeEvent<HTMLInputElement>) => {
      const file = event.target.files?.[0];
      if (!file) return;

      const isPdf = file.type === "application/pdf" || file.name.toLowerCase().endsWith(".pdf");
      const isCsv = file.type.includes("csv") || file.name.toLowerCase().endsWith(".csv");

      if (isPdf) {
        const reader = new FileReader();
        reader.onload = () => {
          const result = reader.result;
          if (result instanceof ArrayBuffer) {
            const base64 = arrayBufferToBase64(result);
            setForm((prev) => ({
              ...prev,
              sourceType: "pdf",
              content: `data:application/pdf;base64,${base64}`,
            }));
          }
        };
        reader.readAsArrayBuffer(file);
        return;
      }

      const reader = new FileReader();
      reader.onload = () => {
        const text = typeof reader.result === "string" ? reader.result : "";
        setForm((prev) => ({
          ...prev,
          sourceType: isCsv ? "csv" : "text",
          content: text,
        }));
      };
      reader.readAsText(file);
    },
    [setForm],
  );

  return (
    <GlassPanel
      variant="graphite"
      title="AI ingestion (beta)"
      subtitle="Paste CSV/text/PDF statements to classify with the LLM and create accounts"
    >
      <div className="space-y-4">
        <div className="grid gap-3 md:grid-cols-2">
          <label className="flex flex-col gap-2 text-sm text-white">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Source type</span>
            <select
              className="rounded-2xl border border-white/10 bg-white/5 px-3 py-2 text-white"
              value={form.sourceType}
              onChange={(event) =>
                setForm((prev) => ({ ...prev, sourceType: event.target.value as typeof prev.sourceType }))
              }
            >
              <option value="csv">CSV (preferred)</option>
              <option value="text">Text</option>
              <option value="pdf">PDF</option>
              <option value="ofx">OFX (pending parser)</option>
            </select>
          </label>
          <label className="flex flex-col gap-2 text-sm text-white">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Account hint</span>
            <input
              className="rounded-2xl border border-white/10 bg-white/5 px-3 py-2 text-white placeholder:text-slate-400"
              placeholder="e.g., HDFC Savings"
              value={form.accountHint}
              onChange={(event) => setForm((prev) => ({ ...prev, accountHint: event.target.value }))}
            />
          </label>
        </div>
        <label className="flex flex-col gap-2 text-sm text-white">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Statement content</span>
          <textarea
            className="min-h-[140px] rounded-2xl border border-white/10 bg-white/5 px-3 py-3 text-sm text-white placeholder:text-slate-400"
            placeholder="Paste CSV or text rows: date,description,amount,reference"
            value={form.content}
            onChange={(event) => setForm((prev) => ({ ...prev, content: event.target.value }))}
          />
        </label>
        <div className="flex flex-wrap items-center gap-3 text-sm text-white">
          <label className="flex items-center gap-2 text-slate-200">
            <input
              type="checkbox"
              className="h-4 w-4 accent-cyan-400"
              checked={form.dryRun}
              onChange={(event) => setForm((prev) => ({ ...prev, dryRun: event.target.checked }))}
            />
            Dry run (no writes)
          </label>
          <label className="flex items-center gap-2 text-slate-200">
            <span>Currency</span>
            <select
              className="rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs text-white"
              value={form.currency}
              onChange={(event) => setForm((prev) => ({ ...prev, currency: event.target.value }))}
            >
              <option value="">Auto</option>
              {currencyOptions.map((currency) => (
                <option key={currency} value={currency}>
                  {currency}
                </option>
              ))}
            </select>
          </label>
          <label className="flex items-center gap-2 text-slate-200">
            <input
              type="file"
              accept=".csv,.txt,.pdf,text/plain,application/pdf"
              className="text-xs"
              onChange={handleFileChange}
            />
            <span className="text-xs text-slate-300">Load file (CSV/text/PDF)</span>
          </label>
          <button
            type="button"
            onClick={onSubmit}
            disabled={!canSubmit || submitting}
            className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-xs font-semibold uppercase tracking-wide text-white transition hover:border-white/60 disabled:cursor-not-allowed disabled:opacity-60"
          >
            {submitting ? <RefreshCw className="h-4 w-4 animate-spin" /> : <FileUp className="h-4 w-4" />}
            {form.dryRun ? "Test ingest" : "Ingest & save"}
          </button>
        </div>
        {warnings.length > 0 && (
          <div className="rounded-2xl border border-amber-400/40 bg-amber-400/10 px-4 py-3 text-xs text-amber-100">
            <p className="font-semibold uppercase tracking-[0.3em]">Warnings</p>
            <ul className="mt-2 list-disc space-y-1 pl-5">
              {warnings.map((warning, index) => (
                <li key={`${warning}-${index}`}>{warning}</li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </GlassPanel>
  );
}
