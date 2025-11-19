"use client";

import { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { Check, Loader2, PencilLine, Plus, RefreshCw, Sparkles } from "lucide-react";
import { GlassPanel } from "@/components/glass-panel";
import blueprint from "@/data/category-blueprints.json";

type MetadataCategory = {
  id: string;
  name: string;
  kind: "INCOME" | "EXPENSE";
  isSystem: boolean;
  slug: string;
};

type MetadataResponse = {
  currencies: {
    available: string[];
    selected: {
      primary: string;
      secondary: string;
    };
  };
  categories: {
    income: MetadataCategory[];
    expense: MetadataCategory[];
  };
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
  const [secondaryCurrency, setSecondaryCurrency] = useState("USD");
  const [categories, setCategories] = useState<MetadataCategory[]>([]);
  const [draftNames, setDraftNames] = useState<Record<string, string>>({});
  const [editingCategoryId, setEditingCategoryId] = useState<string | null>(null);
  const [categoryBusyId, setCategoryBusyId] = useState<string | null>(null);

  useEffect(() => {
    const load = async () => {
      try {
        const response = await fetch("/api/metadata", { cache: "no-store" });
        if (!response.ok) throw new Error("Unable to load metadata");
        const payload: MetadataResponse = await response.json();
        setMetadataData(payload);
        setPrimaryCurrency(payload.currencies.selected.primary);
        setSecondaryCurrency(payload.currencies.selected.secondary);
        const loadedCategories = [...payload.categories.income, ...payload.categories.expense];
        setCategories(loadedCategories);
        setDraftNames(
          loadedCategories.reduce<Record<string, string>>((acc, category) => {
            acc[category.id] = category.name;
            return acc;
          }, {}),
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

  const groupedExpenses = useMemo(() => groupCategoriesByGroup(expenseCategories), [expenseCategories]);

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
          secondaryCurrency,
        }),
      });
      if (!response.ok) {
        const payload = await response.json();
        throw new Error(payload.error ?? "Failed to save settings");
      }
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

    return (
      <div
        key={category.id}
        className="group relative rounded-2xl border border-white/10 bg-gradient-to-br from-white/5 to-white/[0.02] p-4 transition-all hover:border-white/20 hover:shadow-lg hover:shadow-cyan-500/10"
      >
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
      </div>
    );
  };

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
              <p className="text-sm uppercase tracking-[0.3em] text-slate-300">Secondary currency</p>
              <select
                value={secondaryCurrency}
                onChange={(event) => setSecondaryCurrency(event.target.value)}
                className="w-full rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-white transition-colors focus:border-cyan-400/50 focus:outline-none focus:ring-2 focus:ring-cyan-400/20"
              >
                {metadataData?.currencies.available.map((currency) => (
                  <option key={currency} value={currency} disabled={currency === primaryCurrency} className="bg-slate-800">
                    {currency} · {currencyDescriptions[currency] ?? ""}
                  </option>
                ))}
              </select>
            </div>
          </div>
        </GlassPanel>

        <GlassPanel className="space-y-6">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Categories</p>
            <h2 className="text-2xl font-semibold text-white">Income categories</h2>
            <p className="text-sm text-slate-300">
              Manage your income sources for comprehensive financial tracking.
            </p>
          </div>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {incomeCategories.map((category) => renderCategoryTile(category))}
          </div>
        </GlassPanel>

        {Array.from(groupedExpenses.entries()).map(([group, groupCategories]) => (
          <GlassPanel key={group} className="space-y-6">
            <div>
              <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Expense Group</p>
              <h2 className="text-2xl font-semibold text-white">{group}</h2>
              <p className="text-sm text-slate-300">
                Manage expense categories for {group.toLowerCase()} budgeting.
              </p>
            </div>
            <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
              {groupCategories.map((category) => renderCategoryTile(category))}
            </div>
          </GlassPanel>
        ))}
      </div>
    </main>
  );
}
