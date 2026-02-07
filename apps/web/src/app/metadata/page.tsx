"use client";

import { ChangeEvent, useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { Check, ChevronDown, FileUp, Loader2, LogOut, PencilLine, Plus, RefreshCw, Settings, Sparkles, Trash2 } from "lucide-react";
import { GlassPanel } from "@/components/glass-panel";
import blueprint from "@/data/category-blueprints.json";
import { deriveCategoryGroup } from "@/lib/category-groups";
import { slugify } from "@/lib/slug";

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
  };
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
  accountId: string;
  currency: string;
  dryRun: boolean;
};

type IngestionPreviewRow = {
  date: string;
  description: string;
  amount: number;
  category: "INCOME" | "EXPENSE" | "INVESTMENT";
  categoryName: string;
  confidence: number;
};

type UserRole = "OWNER" | "MEMBER";

type ActiveFolio = {
  folioId: string;
  folioName: string;
  role: UserRole;
};

type SessionUser = {
  id: string;
  name: string;
  email: string;
  isAdmin: boolean;
};

type FolioOption = {
  id: string;
  name: string;
  role: UserRole;
  isActive: boolean;
};

type FolioMember = {
  id: string;
  userId: string;
  role: UserRole;
  email: string;
  name: string | null;
  isActive: boolean;
  createdAt: string;
};

type BlueprintCategory = {
  key: string;
  name: string;
  kind: "INCOME" | "EXPENSE";
  group: string;
};

type SettingsTab = "profile" | "currency" | "accounts" | "income" | "expenses" | "ingestion";

const currencyDescriptions: Record<string, string> = {
  INR: "Indian Rupee",
  USD: "US Dollar",
  EUR: "Euro",
  GBP: "British Pound",
  SGD: "Singapore Dollar",
};
const resolveAllowedCurrencies = (primary: string, secondary?: string | null) =>
  secondary && secondary !== primary ? [primary, secondary] : [primary];
const PRIMARY_EXPENSE_GROUP = "Home";
const accountCategoryMeta: { key: AccountCategory; label: string; description: string }[] = [
  { key: "SAVINGS", label: "Savings / Checking", description: "Daily-use and emergency accounts" },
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
  const blueprintGroups = Array.from(
    new Set((blueprint as BlueprintCategory[]).filter((cat) => cat.kind === "EXPENSE").map((cat) => cat.group)),
  );
  const groupSlugMap = new Map(blueprintGroups.map((group) => [slugify(group), group]));
  const groupSlugs = Array.from(groupSlugMap.keys()).sort((a, b) => b.length - a.length);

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

    let group = blueprintCat?.group;
    if (!group && cat.kind === "EXPENSE") {
      const groupMatch = groupSlugs.find((slug) => cat.slug.startsWith(`expense-${slug}-`));
      if (groupMatch) {
        group = groupSlugMap.get(groupMatch);
      }
    }
    if (!group) {
      group = "Other";
    }

    if (!grouped.has(group)) {
      grouped.set(group, []);
    }
    grouped.get(group)!.push(cat);
  });

  return grouped;
}

export function MetadataView({ embedded = false }: { embedded?: boolean }) {
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [successMessage, setSuccessMessage] = useState("");
  const [user, setUser] = useState<SessionUser | null>(null);
  const [activeFolio, setActiveFolio] = useState<ActiveFolio | null>(null);
  const [metadataData, setMetadataData] = useState<MetadataResponse | null>(null);
  const [primaryCurrency, setPrimaryCurrency] = useState("USD");
  const [secondaryCurrency, setSecondaryCurrency] = useState<string | null>(null);
  const [categories, setCategories] = useState<MetadataCategory[]>([]);
  const [draftNames, setDraftNames] = useState<Record<string, string>>({});
  const [editingCategoryId, setEditingCategoryId] = useState<string | null>(null);
  const [categoryBusyId, setCategoryBusyId] = useState<string | null>(null);
  const [newIncomeCategoryName, setNewIncomeCategoryName] = useState("");
  const [newExpenseCategoryNames, setNewExpenseCategoryNames] = useState<Record<string, string>>({});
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
        acc[meta.key] = { name: "", currency: "USD" };
        return acc;
      },
      {} as Record<AccountCategory, { name: string; currency: string }>,
    ),
  );
  const [ingestionFormState, setIngestionFormState] = useState<IngestionFormState>({
    sourceType: "csv",
    content: "",
    accountId: "",
    currency: "",
    dryRun: true,
  });
  const [ingestionSubmitting, setIngestionSubmitting] = useState(false);
  const [ingestionWarnings, setIngestionWarnings] = useState<string[]>([]);
  const [parsedTransactions, setParsedTransactions] = useState<unknown[]>([]);
  const [editableTransactions, setEditableTransactions] = useState<IngestionPreviewRow[]>([]);
  const [activeTab, setActiveTab] = useState<SettingsTab>("profile");
  const [currentRole, setCurrentRole] = useState<UserRole | null>(null);
  const [authLoading, setAuthLoading] = useState(true);
  const [folios, setFolios] = useState<FolioOption[]>([]);
  const [folioSwitching, setFolioSwitching] = useState(false);
  const [folioCreateOpen, setFolioCreateOpen] = useState(false);
  const [folioNameDraft, setFolioNameDraft] = useState("");
  const [folioCreateSubmitting, setFolioCreateSubmitting] = useState(false);
  const [members, setMembers] = useState<FolioMember[]>([]);
  const [membersLoading, setMembersLoading] = useState(false);
  const [memberForm, setMemberForm] = useState({ name: "", email: "", password: "" });
  const [memberSubmitting, setMemberSubmitting] = useState(false);

  const isOwner = currentRole === "OWNER";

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
        const authPayload = await authResponse.json().catch(() => null);
        if (authPayload?.user?.isAdmin) {
          window.location.href = "/admin";
          return;
        }
        const role = authPayload?.activeFolio?.role as UserRole | undefined;
        if (!role) {
          window.location.href = "/login";
          return;
        }
        if (!ignore) {
          setCurrentRole(role);
          setUser({
            id: authPayload.user.id,
            name: authPayload.user.name ?? authPayload.user.email,
            email: authPayload.user.email,
            isAdmin: Boolean(authPayload.user.isAdmin),
          });
          setActiveFolio({
            folioId: authPayload.activeFolio.folioId,
            folioName: authPayload.activeFolio.folioName,
            role: authPayload.activeFolio.role as UserRole,
          });
        }
        if (role === "MEMBER") {
          if (!ignore) {
            setLoading(false);
          }
          return;
        }

        const response = await fetch("/api/metadata", { cache: "no-store" });
        if (!response.ok) throw new Error("Unable to load metadata");
        const payload: MetadataResponse = await response.json();
        if (ignore) return;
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
        const allowedCurrencySet = new Set(
          resolveAllowedCurrencies(payload.currencies.selected.primary, payload.currencies.selected.secondary ?? null),
        );
        const loadedAccounts = (payload.accounts ?? []).filter((account) => allowedCurrencySet.has(account.currency));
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

      } catch {
        if (!ignore) {
          setError(err instanceof Error ? err.message : "Unable to load metadata");
        }
      } finally {
        if (!ignore) {
          setLoading(false);
          setAuthLoading(false);
        }
      }
    };
    load();
    return () => {
      ignore = true;
    };
  }, []);

  const loadFolios = useCallback(async () => {
    try {
      const response = await fetch("/api/folios", { cache: "no-store" });
      if (!response.ok) throw new Error("Unable to load folios");
      const payload = await response.json().catch(() => null);
      if (Array.isArray(payload?.folios)) {
        setFolios(payload.folios as FolioOption[]);
      }
    } catch {
      setError("Unable to load folios.");
    }
  }, []);

  const loadMembers = useCallback(async () => {
    if (!isOwner) return;
    setMembersLoading(true);
    try {
      const response = await fetch("/api/folios/members", { cache: "no-store" });
      if (!response.ok) throw new Error("Unable to load members");
      const payload = await response.json().catch(() => null);
      if (Array.isArray(payload?.members)) {
        setMembers(payload.members as FolioMember[]);
      }
    } catch {
      setError("Unable to load members.");
    } finally {
      setMembersLoading(false);
    }
  }, [isOwner]);

  useEffect(() => {
    if (!user) return;
    void loadFolios();
  }, [user, loadFolios]);

  useEffect(() => {
    void loadMembers();
  }, [loadMembers]);

  const handleLogout = async () => {
    try {
      await fetch("/api/auth/logout", { method: "POST" });
    } finally {
      window.location.href = "/login";
    }
  };

  const handleFolioSwitch = async (folioId: string) => {
    if (!folioId || folioId === activeFolio?.folioId) return;
    setFolioSwitching(true);
    try {
      const response = await fetch("/api/folios", {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ folioId }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        throw new Error(payload?.error || "Unable to switch folio.");
      }
      window.location.href = "/";
    } catch {
      setError("Unable to switch folio.");
    } finally {
      setFolioSwitching(false);
    }
  };

  const handleCreateFolio = async () => {
    if (!folioNameDraft.trim()) {
      setError("Folio name is required.");
      return;
    }
    setFolioCreateSubmitting(true);
    try {
      const response = await fetch("/api/folios", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ name: folioNameDraft.trim() }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        throw new Error(payload?.error || "Unable to create folio.");
      }
      setFolioNameDraft("");
      setFolioCreateOpen(false);
      await loadFolios();
      window.location.href = "/";
    } catch {
      setError("Unable to create folio.");
    } finally {
      setFolioCreateSubmitting(false);
    }
  };

  const handleAddMember = async () => {
    if (!memberForm.email.trim()) {
      setError("Email is required.");
      return;
    }
    setMemberSubmitting(true);
    try {
      const response = await fetch("/api/folios/members", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          name: memberForm.name.trim(),
          email: memberForm.email.trim(),
          password: memberForm.password.trim(),
        }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        throw new Error(payload?.error || "Unable to invite member.");
      }
      setMemberForm({ name: "", email: "", password: "" });
      await loadMembers();
    } catch {
      setError("Unable to invite member.");
    } finally {
      setMemberSubmitting(false);
    }
  };

  const handleMemberRoleChange = async (memberId: string, role: UserRole) => {
    if (memberId === user?.id) return;
    if (role === "OWNER" && !window.confirm("Transfer ownership to this member? You will become a member.")) return;
    try {
      const response = await fetch("/api/folios/members", {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ userId: memberId, role }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        throw new Error(payload?.error || "Unable to update member.");
      }
      window.location.href = "/";
    } catch {
      setError("Unable to update member.");
    }
  };

  const handleRemoveMember = async (memberId: string) => {
    if (memberId === user?.id) {
      setError("You cannot remove yourself.");
      return;
    }
    if (!window.confirm("Remove this member from the folio?")) return;
    try {
      const response = await fetch("/api/folios/members", {
        method: "DELETE",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ userId: memberId }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        throw new Error(payload?.error || "Unable to remove member.");
      }
      await loadMembers();
    } catch {
      setError("Unable to remove member.");
    }
  };

  const incomeCategories = useMemo(
    () => categories.filter((category) => category.kind === "INCOME"),
    [categories],
  );
  const expenseCategories = useMemo(
    () => categories.filter((category) => category.kind === "EXPENSE"),
    [categories],
  );
  const expenseGroupOptions = useMemo(() => {
    const seen = new Set<string>();
    const ordered: string[] = [];
    (blueprint as BlueprintCategory[])
      .filter((category) => category.kind === "EXPENSE")
      .forEach((category) => {
        if (seen.has(category.group)) return;
        seen.add(category.group);
        ordered.push(category.group);
      });
    return ordered;
  }, []);
  const expenseGroupSlugMap = useMemo(
    () => new Map(expenseGroupOptions.map((group) => [slugify(group), group])),
    [expenseGroupOptions],
  );
  const expenseGroupSlugs = useMemo(
    () => Array.from(expenseGroupSlugMap.keys()).sort((a, b) => b.length - a.length),
    [expenseGroupSlugMap],
  );
  useEffect(() => {
    setNewExpenseCategoryNames((prev) => {
      const next = { ...prev };
      expenseGroupOptions.forEach((group) => {
        if (typeof next[group] !== "string") {
          next[group] = "";
        }
      });
      return next;
    });
  }, [expenseGroupOptions]);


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
  const selectedCurrencyOptions = useMemo(() => {
    const primary = metadataData?.currencies.selected.primary ?? primaryCurrency ?? "USD";
    const secondary = metadataData?.currencies.selected.secondary ?? null;
    return secondary && secondary !== primary ? [primary, secondary] : [primary];
  }, [metadataData?.currencies.selected.primary, metadataData?.currencies.selected.secondary, primaryCurrency]);
  const ingestionCurrencyOptions = useMemo(
    () => (selectedCurrencyOptions.length ? selectedCurrencyOptions : ["USD"]),
    [selectedCurrencyOptions],
  );
  const canSubmitIngestion =
    ingestionFormState.content.trim().length > 0 &&
    !!ingestionFormState.sourceType &&
    !!ingestionFormState.accountId;

  useEffect(() => {
    const refreshAccountBalances = async () => {
      try {
        const response = await fetch("/api/accounts", { cache: "no-store" });
        if (!response.ok) return;
        const payload = await response.json();
        if (Array.isArray(payload?.accounts)) {
          const allowedSet = new Set(selectedCurrencyOptions);
          setAccounts(payload.accounts.filter((account: MetadataAccount) => allowedSet.has(account.currency)));
        }
      } catch {
        // best-effort; ignore
      }
    };
    void refreshAccountBalances();
  }, [selectedCurrencyOptions]);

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
  const tabMeta = useMemo(() => {
    const tabs: { key: SettingsTab; label: string; count?: number }[] = [{ key: "profile", label: "Profile" }];
    if (currentRole && currentRole !== "MEMBER") {
      tabs.push(
        { key: "currency", label: "Currencies", count: undefined },
        { key: "accounts", label: "Accounts", count: totalAccounts },
        { key: "income", label: "Income categories", count: incomeSplit.active.length },
        { key: "expenses", label: "Expense categories", count: activeExpenseCount },
        { key: "ingestion", label: "Ingestion", count: undefined },
      );
    }
    return tabs;
  }, [activeExpenseCount, currentRole, incomeSplit.active.length, totalAccounts]);
  const activeTabLabel = useMemo(
    () => tabMeta.find((tab) => tab.key === activeTab)?.label ?? "Profile",
    [activeTab, tabMeta],
  );

  useEffect(() => {
    const applyHashTab = () => {
      if (typeof window === "undefined") return;
      const value = window.location.hash.replace("#", "") as SettingsTab;
      if (tabMeta.some((tab) => tab.key === value)) {
        setActiveTab(value);
      }
    };
    applyHashTab();
    window.addEventListener("hashchange", applyHashTab);
    return () => window.removeEventListener("hashchange", applyHashTab);
  }, [tabMeta]);

  useEffect(() => {
    if (!tabMeta.some((tab) => tab.key === activeTab)) {
      setActiveTab("profile");
    }
  }, [activeTab, tabMeta]);

  const handleTabChange = (nextTab: SettingsTab) => {
    if (!tabMeta.some((tab) => tab.key === nextTab)) return;
    setActiveTab(nextTab);
    if (typeof window === "undefined") return;
    const nextHash = `#${nextTab}`;
    if (window.location.hash !== nextHash) {
      window.history.replaceState(null, "", nextHash);
    }
  };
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
    } catch {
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
    } catch {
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
    } catch {
      setError(err instanceof Error ? err.message : "Failed to delete account");
    } finally {
      setAccountBusyId(null);
      if (editingAccountId === accountId) {
        setEditingAccountId(null);
      }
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
      // Show parsed transactions in the content area for dry runs (pipe-delimited format)
      if (ingestionFormState.dryRun && payload?.transactions?.length) {
        const transactions = payload.transactions as IngestionPreviewRow[];
        setParsedTransactions(transactions);
        setEditableTransactions(
          transactions.map((txn) => ({
            ...txn,
            date: txn.date.split("T")[0] ?? txn.date,
          })),
        );
      } else if (!ingestionFormState.dryRun) {
        // Clear parsed transactions after successful save
        setParsedTransactions([]);
        setEditableTransactions([]);
      }
      setSuccessMessage(
        ingestionFormState.dryRun
          ? `Dry run complete. ${payload?.createdCount ?? 0} transactions parsed. Review and rerun to persist.`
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
        const allowedSet = new Set(
          resolveAllowedCurrencies(refreshed.currencies.selected.primary, refreshed.currencies.selected.secondary ?? null),
        );
        setAccounts((refreshed.accounts ?? []).filter((account) => allowedSet.has(account.currency)));
      }
    } catch {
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
              {selectedCurrencyOptions.map((currency) => (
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
                    {account.balance.available.toLocaleString()} available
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
    } catch {
      setError(err instanceof Error ? err.message : "Failed to save settings");
    } finally {
      setSaving(false);
    }
  };

  const normalizeCategoryName = useCallback((value: string) => value.trim().toLowerCase(), []);
  const handleCreateCategory = async (kind: "INCOME" | "EXPENSE", name: string, group?: string) => {
    const trimmed = name.trim();
    if (!trimmed) {
      setError("Category name is required");
      return;
    }
    const normalized = normalizeCategoryName(trimmed);
    const duplicate = categories.some((category) => {
      if (category.kind !== kind) return false;
      if (normalizeCategoryName(category.name) !== normalized) return false;
      if (kind !== "EXPENSE") return true;
      const slugGroup = expenseGroupSlugs.find((slug) => category.slug.startsWith(`expense-${slug}-`));
      const resolvedGroup = slugGroup ? expenseGroupSlugMap.get(slugGroup) : "Other";
      return resolvedGroup === (group ?? "Other");
    });
    if (duplicate) {
      setError("That category already exists.");
      return;
    }
    const busyKey = `create-${kind}-${group ?? "income"}`;
    setCategoryBusyId(busyKey);
    setError(null);
    setSuccessMessage("");
    try {
      const response = await fetch("/api/metadata/categories", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ name: trimmed, kind, group }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok) {
        throw new Error(payload?.error ?? "Failed to create category");
      }
      setCategories((prev) => [...prev, payload.category]);
      setDraftNames((prev) => ({ ...prev, [payload.category.id]: payload.category.name }));
      setSelectedCategoryIds((prev) => new Set(prev).add(payload.category.id));
      setSuccessMessage(`${payload.category.name} added`);
      if (kind === "INCOME") {
        setNewIncomeCategoryName("");
      } else if (group) {
        setNewExpenseCategoryNames((prev) => ({ ...prev, [group]: "" }));
      }
    } catch {
      setError(err instanceof Error ? err.message : "Failed to create category");
    } finally {
      setCategoryBusyId(null);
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
    } catch {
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

  if (loading || authLoading) {
    return embedded ? (
      <div className="flex items-center justify-center rounded-2xl border border-white/10 bg-white/5 py-16 text-white">
        <Loader2 className="h-8 w-8 animate-spin text-cyan-300" />
      </div>
    ) : (
      <main className="flex min-h-screen items-center justify-center bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 text-white">
        <Loader2 className="h-8 w-8 animate-spin text-cyan-300" />
      </main>
    );
  }

  if (error && !metadataData && currentRole === "OWNER") {
    return embedded ? (
      <div className="flex flex-col items-center justify-center gap-4 rounded-2xl border border-white/10 bg-white/5 py-16 text-white">
        <p className="text-sm text-slate-300">{error}</p>
      </div>
    ) : (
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

  if (!user || !activeFolio) return null;

  const Wrapper = embedded ? "section" : "main";
  const wrapperClass = embedded
    ? "settings-shell text-sm text-white"
    : "settings-shell min-h-screen bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 px-4 py-10 text-sm text-white";

  return (
    <Wrapper className={wrapperClass}>
      <div className={embedded ? "flex flex-col gap-8" : "mx-auto flex max-w-7xl flex-col gap-8"}>
        <div className="flex flex-col gap-4 md:flex-row md:items-center md:justify-between">
          <div>
            <div className="flex items-center gap-2">
              <Sparkles className="h-6 w-6 text-cyan-400" />
              <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Settings</p>
            </div>
            <h1 className="text-2xl font-semibold text-white">Settings</h1>
            <p className="text-sm text-slate-300">Account, folios, members, and metadata controls in one place.</p>
            <div className="mt-2 flex flex-wrap items-center gap-2 text-xs text-slate-300">
              <span className="rounded-full border border-white/10 px-3 py-1">Active tab: {activeTabLabel}</span>
            </div>
          </div>
          <div className="flex flex-wrap gap-3">
            {!embedded && (
              <Link
                href="/"
                className="rounded-full border border-white/20 px-4 py-2 text-xs uppercase tracking-[0.3em] text-white transition-colors hover:bg-white/5"
              >
                Back to dashboard
              </Link>
            )}
            {isOwner && activeTab !== "profile" && (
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
            )}
          </div>
        </div>

        {successMessage && (
          <div className="rounded-3xl border border-emerald-400/40 bg-emerald-400/10 px-4 py-3 text-sm text-emerald-200">
            {successMessage}
          </div>
        )}
        {error && (
          <div className="rounded-3xl border border-rose-400/40 bg-rose-400/10 px-4 py-3 text-sm text-rose-200">
            {error}
          </div>
        )}
        <div className="settings-tabbar sticky top-4 z-20 rounded-3xl border border-white/10 bg-slate-950/70 p-2 backdrop-blur">
          <div className="flex flex-wrap gap-3">
            {tabMeta.map((tab) => {
              const isActive = activeTab === tab.key;
              return (
                <button
                  key={tab.key}
                  type="button"
                  onClick={() => handleTabChange(tab.key as typeof activeTab)}
                  className={`flex items-center gap-2 rounded-full border px-4 py-2 text-xs font-semibold uppercase tracking-[0.25em] transition ${
                    isActive
                      ? "border-cyan-300/60 bg-cyan-400/20 text-cyan-100"
                      : "border-white/10 bg-white/5 text-slate-300 hover:border-white/30"
                  }`}
                >
                  {tab.label}
                  {tab.key === "profile" && activeFolio?.folioName ? (
                    <span className="rounded-full border border-white/20 bg-white/10 px-2 py-0.5 text-[9px] uppercase tracking-[0.2em] text-slate-200">
                      Active · {activeFolio.folioName}
                    </span>
                  ) : null}
                  {typeof tab.count === "number" && (
                    <span
                      className={`rounded-full px-2 py-0.5 text-[10px] font-semibold ${
                        isActive ? "bg-cyan-300/30 text-cyan-100" : "bg-white/10 text-slate-200"
                      }`}
                    >
                      {tab.count}
                    </span>
                  )}
                </button>
              );
            })}
          </div>
        </div>

        {activeTab === "profile" && (
          <div className="grid gap-6 lg:grid-cols-[1.1fr_0.9fr]">
            <GlassPanel variant="midnight" title="Account" subtitle="Session and folio details">
              <div className="space-y-4 text-sm text-white">
                <div>
                  <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Name</p>
                  <p className="text-lg font-semibold">{user.name}</p>
                </div>
                <div>
                  <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Email</p>
                  <p className="text-sm text-slate-300">{user.email}</p>
                </div>
                <div>
                  <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Role</p>
                  <p className="text-sm text-slate-300">{activeFolio.role === "OWNER" ? "Owner" : "Member"}</p>
                </div>
                <button
                  type="button"
                  onClick={handleLogout}
                  className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-4 py-2 text-xs uppercase tracking-[0.3em] text-white hover:border-white/40"
                >
                  <LogOut className="h-4 w-4" />
                  Log out
                </button>
              </div>
            </GlassPanel>

            <GlassPanel variant="midnight" title="Active folio" subtitle="Switch or create new folios">
              <div className="space-y-4">
                <select
                  value={activeFolio.folioId}
                  onChange={(event) => handleFolioSwitch(event.target.value)}
                  className="w-full rounded-2xl border border-white/20 bg-slate-950/40 px-3 py-2 text-sm text-white"
                  disabled={folioSwitching || folios.length <= 1}
                >
                  {folios.map((folio) => (
                    <option key={folio.id} value={folio.id}>
                      {folio.name} · {folio.role === "OWNER" ? "Owner" : "Member"}
                    </option>
                  ))}
                </select>
                <div className="flex items-center justify-between">
                  <button
                    type="button"
                    onClick={() => setFolioCreateOpen((prev) => !prev)}
                    className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200 hover:border-white/40"
                  >
                    <Settings className="h-3 w-3" />
                    New folio
                  </button>
                  <span className="text-[10px] uppercase tracking-[0.3em] text-slate-500">{folios.length} folios</span>
                </div>
                {folioCreateOpen && (
                  <div className="space-y-2 rounded-2xl border border-white/10 bg-white/5 p-3">
                    <input
                      value={folioNameDraft}
                      onChange={(event) => setFolioNameDraft(event.target.value)}
                      placeholder="Folio name"
                      className="w-full rounded-2xl border border-white/20 bg-slate-950/40 px-3 py-2 text-xs text-white"
                    />
                    <button
                      type="button"
                      onClick={handleCreateFolio}
                      disabled={folioCreateSubmitting}
                      className="w-full rounded-full border border-white/20 bg-white/10 px-3 py-2 text-[11px] uppercase tracking-[0.3em] text-white hover:border-white/40 disabled:opacity-60"
                    >
                      {folioCreateSubmitting ? "Creating…" : "Create folio"}
                    </button>
                  </div>
                )}
              </div>
            </GlassPanel>

            {isOwner && (
              <GlassPanel
                variant="midnight"
                title="Manage members"
                subtitle="Invite, transfer ownership, or remove access"
                className="lg:col-span-2"
              >
                <div className="grid gap-3 md:grid-cols-3">
                  <input
                    value={memberForm.name}
                    onChange={(event) => setMemberForm((prev) => ({ ...prev, name: event.target.value }))}
                    placeholder="Name (optional)"
                    className="rounded-2xl border border-white/20 bg-slate-950/40 px-3 py-2 text-xs text-white"
                  />
                  <input
                    value={memberForm.email}
                    onChange={(event) => setMemberForm((prev) => ({ ...prev, email: event.target.value }))}
                    placeholder="Email"
                    className="rounded-2xl border border-white/20 bg-slate-950/40 px-3 py-2 text-xs text-white"
                  />
                  <input
                    value={memberForm.password}
                    onChange={(event) => setMemberForm((prev) => ({ ...prev, password: event.target.value }))}
                    placeholder="Temp password"
                    type="password"
                    className="rounded-2xl border border-white/20 bg-slate-950/40 px-3 py-2 text-xs text-white"
                  />
                  <button
                    type="button"
                    onClick={handleAddMember}
                    disabled={memberSubmitting}
                    className="md:col-span-3 w-full rounded-full border border-white/20 bg-white/10 px-3 py-2 text-[11px] uppercase tracking-[0.3em] text-white hover:border-white/40 disabled:opacity-60"
                  >
                    {memberSubmitting ? "Inviting…" : "Invite member"}
                  </button>
                </div>
                {membersLoading ? (
                  <p className="mt-4 text-xs text-slate-400">Loading members…</p>
                ) : (
                  <div className="mt-4 space-y-2">
                    {members.map((member) => (
                      <div
                        key={member.id}
                        className="flex items-center justify-between gap-2 rounded-2xl border border-white/10 bg-white/5 px-3 py-2 text-xs"
                      >
                        <div>
                          <p className="font-semibold text-white">{member.name ?? member.email}</p>
                          <p className="text-[11px] text-slate-400">{member.email}</p>
                        </div>
                        <div className="flex items-center gap-2">
                          <select
                            value={member.role}
                            onChange={(event) =>
                              handleMemberRoleChange(member.userId, event.target.value as UserRole)
                            }
                            className="rounded-full border border-white/20 bg-slate-950/40 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white"
                            disabled={member.userId === user.id}
                          >
                            <option value="OWNER">Owner</option>
                            <option value="MEMBER">Member</option>
                          </select>
                          {member.userId === user.id && (
                            <span className="text-[10px] uppercase tracking-[0.2em] text-slate-500">You</span>
                          )}
                          <button
                            type="button"
                            onClick={() => handleRemoveMember(member.userId)}
                            className="rounded-full border border-white/20 bg-white/5 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-rose-200 hover:border-white/40"
                          >
                            Remove
                          </button>
                        </div>
                      </div>
                    ))}
                    {!members.length && <p className="text-xs text-slate-400">No members yet.</p>}
                  </div>
                )}
              </GlassPanel>
            )}
          </div>
        )}

        {activeTab === "currency" && (
          <GlassPanel className="space-y-6">
            <div>
              <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Currencies</p>
              <h2 className="text-xl font-semibold text-white">Dual currency preferences</h2>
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
        )}

        {activeTab === "ingestion" && (
          <IngestionPanelSection
            form={ingestionFormState}
            setForm={(updater) => setIngestionFormState((prev) => updater(prev))}
            currencyOptions={ingestionCurrencyOptions}
            canSubmit={canSubmitIngestion}
            submitting={ingestionSubmitting}
            warnings={ingestionWarnings}
            onSubmit={submitIngestion}
            onApprove={async () => {
              if (!ingestionFormState.accountId) {
                setError("Select an account to save this statement.");
                return;
              }
              if (!ingestionFormState.content.trim()) {
                setError("Statement content is empty. Please ingest a statement first.");
                return;
              }
              setIngestionSubmitting(true);
              setError(null);
              try {
                const editedPayload = editableTransactions.map((txn) => ({
                  date: txn.date,
                  description: txn.description,
                  amount: txn.amount,
                  category: txn.category,
                  categoryName: txn.categoryName,
                  currency: ingestionFormState.currency || undefined,
                }));
                const response = await fetch("/api/imports", {
                  method: "POST",
                  headers: { "Content-Type": "application/json" },
                  body: JSON.stringify({
                    ...ingestionFormState,
                    transactions: editedPayload.length ? editedPayload : undefined,
                    dryRun: false,
                    currency: ingestionFormState.currency || undefined,
                  }),
                });
                const payload = await response.json().catch(() => null);
                if (!response.ok) {
                  throw new Error(payload?.error || "Failed to save transactions");
                }
                setParsedTransactions([]);
                setEditableTransactions([]);
                setIngestionFormState((prev) => ({ ...prev, content: "" }));
                setSuccessMessage(`Statement saved: ${payload?.createdCount ?? 0} transactions created`);
                const refresh = await fetch("/api/metadata", { cache: "no-store" });
                if (refresh.ok) {
                  const refreshed = await refresh.json();
                  setMetadataData(refreshed);
                  const allowedSet = new Set(
                    resolveAllowedCurrencies(
                      refreshed.currencies.selected.primary,
                      refreshed.currencies.selected.secondary ?? null,
                    ),
                  );
                  setAccounts((refreshed.accounts ?? []).filter((account: MetadataAccount) => allowedSet.has(account.currency)));
                }
              } catch {
                setError(err instanceof Error ? err.message : "Failed to save transactions");
              } finally {
                setIngestionSubmitting(false);
              }
            }}
            onReset={() => {
              setIngestionFormState({
                sourceType: "csv",
                content: "",
                accountId: "",
                currency: "",
                dryRun: true,
              });
              setIngestionWarnings([]);
              setParsedTransactions([]);
              setEditableTransactions([]);
              setSuccessMessage("");
              setError(null);
            }}
            hasParsedTransactions={parsedTransactions.length > 0}
            editableTransactions={editableTransactions}
            onEditableChange={setEditableTransactions}
            accounts={accounts}
            activeIncomeCategories={incomeSplit.active}
            activeExpenseCategories={expenseCategories.filter((category) => selectedCategoryIds.has(category.id))}
          />
        )}

        {activeTab === "accounts" && (
          <GlassPanel className="space-y-6">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Accounts</p>
                <h2 className="text-xl font-semibold text-white">Accounts & institutions</h2>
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
                      {selectedCurrencyOptions.map((currency) => (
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
        )}

        {activeTab === "income" && (
          <GlassPanel className="space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Categories</p>
                <h2 className="text-xl font-semibold text-white">Income categories</h2>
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
                <div className="flex flex-wrap items-center gap-3 rounded-2xl border border-white/10 bg-white/5 p-4">
                  <div className="flex-1">
                    <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Add income category</p>
                    <input
                      type="text"
                      value={newIncomeCategoryName}
                      onChange={(event) => setNewIncomeCategoryName(event.target.value)}
                      placeholder="e.g., Freelance, Transfers"
                      className="mt-2 w-full rounded-2xl border border-white/15 bg-white/5 px-3 py-2 text-sm text-white"
                    />
                  </div>
                  <button
                    type="button"
                    onClick={() => handleCreateCategory("INCOME", newIncomeCategoryName)}
                    disabled={categoryBusyId === "create-INCOME-income"}
                    className="mt-6 inline-flex items-center gap-2 rounded-full bg-white/90 px-4 py-2 text-xs font-semibold text-slate-900 disabled:opacity-60"
                  >
                    {categoryBusyId === "create-INCOME-income" ? (
                      <Loader2 className="h-3.5 w-3.5 animate-spin" />
                    ) : (
                      <Plus className="h-3.5 w-3.5" />
                    )}
                    Add category
                  </button>
                </div>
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
        )}

        {activeTab === "expenses" && (
          <GlassPanel className="space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="text-xs uppercase tracking-[0.4em] text-slate-400">Expense categories</p>
                <h2 className="text-xl font-semibold text-white">Group selection</h2>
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
                      <div className="mt-4 space-y-4">
                        <div className="flex flex-wrap items-center gap-3 rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                          <div className="flex-1">
                            <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Add category</p>
                            <input
                              type="text"
                              value={newExpenseCategoryNames[group] ?? ""}
                              onChange={(event) =>
                                setNewExpenseCategoryNames((prev) => ({ ...prev, [group]: event.target.value }))
                              }
                              placeholder={`e.g., ${group === "Transport" ? "EV charging" : "New category"}`}
                              className="mt-2 w-full rounded-2xl border border-white/15 bg-white/5 px-3 py-2 text-sm text-white"
                            />
                          </div>
                          <button
                            type="button"
                            onClick={() => handleCreateCategory("EXPENSE", newExpenseCategoryNames[group] ?? "", group)}
                            disabled={categoryBusyId === `create-EXPENSE-${group}` || !newExpenseCategoryNames[group]?.trim()}
                            className="mt-6 inline-flex items-center gap-2 rounded-full bg-white/90 px-4 py-2 text-xs font-semibold text-slate-900 disabled:opacity-60"
                          >
                            {categoryBusyId === `create-EXPENSE-${group}` ? (
                              <Loader2 className="h-3.5 w-3.5 animate-spin" />
                            ) : (
                              <Plus className="h-3.5 w-3.5" />
                            )}
                            Add to {group}
                          </button>
                        </div>
                        <div className="grid gap-4 lg:grid-cols-2">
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
                      </div>
                    )}
                  </div>
                );
              })}
            </div>
          </GlassPanel>
        )}

      </div>
    </Wrapper>
  );
}

export default function MetadataPage() {
  return <MetadataView />;
}

type IngestionPanelSectionProps = {
  form: IngestionFormState;
  setForm: (updater: (prev: IngestionFormState) => IngestionFormState) => void;
  currencyOptions: string[];
  canSubmit: boolean;
  submitting: boolean;
  warnings: string[];
  onSubmit: () => void;
  onApprove: () => void;
  onReset: () => void;
  hasParsedTransactions: boolean;
  editableTransactions: IngestionPreviewRow[];
  onEditableChange: React.Dispatch<React.SetStateAction<IngestionPreviewRow[]>>;
  accounts: MetadataAccount[];
  activeIncomeCategories: MetadataCategory[];
  activeExpenseCategories: MetadataCategory[];
};

function IngestionPanelSection({
  form,
  setForm,
  currencyOptions,
  canSubmit,
  submitting,
  warnings,
  onSubmit,
  onApprove,
  onReset,
  hasParsedTransactions,
  editableTransactions,
  onEditableChange,
  accounts,
  activeIncomeCategories,
  activeExpenseCategories,
}: IngestionPanelSectionProps) {
  const [showRawContent, setShowRawContent] = useState(false);
  const [selectedAccountCategory, setSelectedAccountCategory] = useState<AccountCategory | "">("");
  const [expenseGroupFilter, setExpenseGroupFilter] = useState("all");
  const [categorySearch, setCategorySearch] = useState("");
  const [selectedRows, setSelectedRows] = useState<Set<number>>(new Set());
  const [bulkCategoryType, setBulkCategoryType] = useState<IngestionPreviewRow["category"]>("EXPENSE");
  const [bulkCategoryName, setBulkCategoryName] = useState("");
  const [recentIncomeCategories, setRecentIncomeCategories] = useState<string[]>(() => {
    if (typeof window === "undefined") return [];
    const stored = window.localStorage.getItem("sparrow:ingestion-recent-income");
    if (!stored) return [];
    try {
      const parsed = JSON.parse(stored);
      return Array.isArray(parsed) ? parsed.filter((item) => typeof item === "string") : [];
    } catch {
      return [];
    }
  });
  const [recentExpenseCategories, setRecentExpenseCategories] = useState<string[]>(() => {
    if (typeof window === "undefined") return [];
    const stored = window.localStorage.getItem("sparrow:ingestion-recent-expense");
    if (!stored) return [];
    try {
      const parsed = JSON.parse(stored);
      return Array.isArray(parsed) ? parsed.filter((item) => typeof item === "string") : [];
    } catch {
      return [];
    }
  });
  const incomeCategoryOptions = useMemo(() => {
    const names = activeIncomeCategories.map((category) => category.name);
    if (!names.includes("Other income")) {
      names.push("Other income");
    }
    return names.sort((a, b) => a.localeCompare(b));
  }, [activeIncomeCategories]);
  const expenseCategoriesWithGroup = useMemo(
    () =>
      activeExpenseCategories.map((category) => ({
        ...category,
        group: category.group ?? deriveCategoryGroup(category.slug),
      })),
    [activeExpenseCategories],
  );
  const expenseGroupOptions = useMemo(() => {
    const groups = new Set<string>();
    expenseCategoriesWithGroup.forEach((category) => {
      groups.add(category.group ?? "Other");
    });
    return ["all", ...Array.from(groups).sort((a, b) => a.localeCompare(b))];
  }, [expenseCategoriesWithGroup]);
  const expenseCategoryOptions = useMemo(() => {
    const names = expenseCategoriesWithGroup
      .filter((category) => expenseGroupFilter === "all" || category.group === expenseGroupFilter)
      .map((category) => category.name);
    if (!names.includes("Other")) {
      names.push("Other");
    }
    return names.sort((a, b) => a.localeCompare(b));
  }, [expenseCategoriesWithGroup, expenseGroupFilter]);
  const searchToken = categorySearch.trim().toLowerCase();
  const filteredIncomeOptions = useMemo(() => {
    if (!searchToken) return incomeCategoryOptions;
    return incomeCategoryOptions.filter((name) => name.toLowerCase().includes(searchToken));
  }, [incomeCategoryOptions, searchToken]);
  const filteredExpenseOptions = useMemo(() => {
    if (!searchToken) return expenseCategoryOptions;
    return expenseCategoryOptions.filter((name) => name.toLowerCase().includes(searchToken));
  }, [expenseCategoryOptions, searchToken]);
  const resolvedIncomeOptions = filteredIncomeOptions.length ? filteredIncomeOptions : incomeCategoryOptions;
  const resolvedExpenseOptions = filteredExpenseOptions.length ? filteredExpenseOptions : expenseCategoryOptions;
  const rememberCategory = (kind: IngestionPreviewRow["category"], name: string) => {
    if (!name) return;
    if (kind === "INCOME") {
      setRecentIncomeCategories((prev) => {
        const next = [name, ...prev.filter((item) => item !== name)].slice(0, 6);
        window.localStorage.setItem("sparrow:ingestion-recent-income", JSON.stringify(next));
        return next;
      });
    }
    if (kind === "EXPENSE") {
      setRecentExpenseCategories((prev) => {
        const next = [name, ...prev.filter((item) => item !== name)].slice(0, 6);
        window.localStorage.setItem("sparrow:ingestion-recent-expense", JSON.stringify(next));
        return next;
      });
    }
  };
  const mergedIncomeOptions = [
    ...recentIncomeCategories.filter((name) => resolvedIncomeOptions.includes(name)),
    ...resolvedIncomeOptions.filter((name) => !recentIncomeCategories.includes(name)),
  ];
  const mergedExpenseOptions = [
    ...recentExpenseCategories.filter((name) => resolvedExpenseOptions.includes(name)),
    ...resolvedExpenseOptions.filter((name) => !recentExpenseCategories.includes(name)),
  ];
  const defaultBulkCategoryName =
    bulkCategoryType === "INCOME"
      ? resolvedIncomeOptions[0] ?? "Other income"
      : bulkCategoryType === "EXPENSE"
        ? resolvedExpenseOptions[0] ?? "Other"
        : "Investment";
  const resolvedBulkCategoryName =
    bulkCategoryType === "INVESTMENT"
      ? "Investment"
      : bulkCategoryName ||
        defaultBulkCategoryName;
  const safeSelectedRows = useMemo(
    () => new Set([...selectedRows].filter((index) => index < editableTransactions.length)),
    [editableTransactions.length, selectedRows],
  );
  const resolvedAccountCategory = useMemo(() => {
    if (form.accountId) {
      const selected = accounts.find((account) => account.id === form.accountId);
      return selected?.category ?? selectedAccountCategory;
    }
    return selectedAccountCategory || accounts[0]?.category || "";
  }, [accounts, form.accountId, selectedAccountCategory]);
  const filteredAccounts = useMemo(
    () => (resolvedAccountCategory ? accounts.filter((account) => account.category === resolvedAccountCategory) : accounts),
    [accounts, resolvedAccountCategory],
  );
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
        <div className="grid gap-3 md:grid-cols-3">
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
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Account type *</span>
            <select
              className="rounded-2xl border border-white/10 bg-white/5 px-3 py-2 text-white"
              value={resolvedAccountCategory}
              onChange={(event) => {
                setSelectedAccountCategory(event.target.value as AccountCategory);
                setForm((prev) => ({ ...prev, accountId: "" }));
              }}
            >
              {accountCategoryMeta.map((meta) => (
                <option key={meta.key} value={meta.key} className="bg-slate-900">
                  {meta.label}
                </option>
              ))}
            </select>
          </label>
          <label className="flex flex-col gap-2 text-sm text-white">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Account *</span>
            <select
              className="rounded-2xl border border-white/10 bg-white/5 px-3 py-2 text-white"
              value={form.accountId}
              onChange={(event) => setForm((prev) => ({ ...prev, accountId: event.target.value }))}
            >
              <option value="">
                {filteredAccounts.length ? "Select account" : "No accounts in this type"}
              </option>
              {filteredAccounts.map((account) => (
                <option key={account.id} value={account.id} className="bg-slate-900">
                  {account.name} · {account.currency}
                </option>
              ))}
            </select>
          </label>
        </div>
        <label className="flex flex-col gap-2 text-sm text-white">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Statement content</span>
          {editableTransactions.length > 0 && (
            <button
              type="button"
              onClick={() => setShowRawContent((prev) => !prev)}
              className="w-fit rounded-full border border-white/20 bg-white/5 px-3 py-1 text-[10px] uppercase tracking-[0.3em] text-slate-300 hover:border-white/40"
            >
              {showRawContent ? "Hide raw statement" : "Show raw statement"}
            </button>
          )}
          {(showRawContent || editableTransactions.length === 0) && (
            <textarea
              className="min-h-[140px] rounded-2xl border border-white/10 bg-white/5 px-3 py-3 text-sm text-white placeholder:text-slate-400"
              placeholder="Paste CSV or text rows: date,description,amount,reference"
              value={form.content}
              onChange={(event) => setForm((prev) => ({ ...prev, content: event.target.value }))}
            />
          )}
        </label>
        <div className="flex flex-wrap items-center gap-3 text-sm text-white">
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
          <div className="flex items-center gap-2 text-slate-200">
            <input
              id="ingestion-file-input"
              type="file"
              accept=".csv,.txt,.pdf,text/plain,application/pdf"
              className="sr-only"
              onChange={handleFileChange}
            />
            <label
              htmlFor="ingestion-file-input"
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-1 text-xs font-semibold uppercase tracking-wide text-white transition hover:border-white/60"
            >
              <FileUp className="h-3.5 w-3.5" />
              Load file
            </label>
            <span className="text-xs text-slate-300">CSV/text/PDF</span>
          </div>
          <button
            type="button"
            onClick={onSubmit}
            disabled={!canSubmit || submitting}
            className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-xs font-semibold uppercase tracking-wide text-white transition hover:border-white/60 disabled:cursor-not-allowed disabled:opacity-60"
          >
            {submitting ? <RefreshCw className="h-4 w-4 animate-spin" /> : <FileUp className="h-4 w-4" />}
            Ingest
          </button>
          {hasParsedTransactions && (
            <button
              type="button"
              onClick={onApprove}
              disabled={submitting}
              className="inline-flex items-center gap-2 rounded-full border border-emerald-400/50 bg-emerald-500/20 px-4 py-2 text-xs font-semibold uppercase tracking-wide text-emerald-100 transition hover:border-emerald-400 hover:bg-emerald-500/30 disabled:cursor-not-allowed disabled:opacity-60"
            >
              <Check className="h-4 w-4" />
              Approve & Save
            </button>
          )}
          <button
            type="button"
            onClick={onReset}
            disabled={submitting}
            className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-2 text-xs font-semibold uppercase tracking-wide text-white transition hover:border-red-400/60 hover:bg-red-500/10 disabled:cursor-not-allowed disabled:opacity-60"
            title="Clear form for new upload"
          >
            <Trash2 className="h-4 w-4" />
            Clear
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
        {editableTransactions.length > 0 && (
          <div className="rounded-2xl border border-white/10 bg-white/5 p-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Edit parsed rows</p>
                <p className="text-[10px] uppercase tracking-[0.3em] text-slate-500">
                  Selected {safeSelectedRows.size}/{editableTransactions.length}
                </p>
              </div>
              <div className="flex flex-wrap items-center gap-2 text-xs text-slate-200">
                <label className="flex items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1">
                  <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Group</span>
                  <select
                    value={expenseGroupFilter}
                    onChange={(event) => setExpenseGroupFilter(event.target.value)}
                    className="bg-transparent text-white focus:outline-none"
                  >
                    {expenseGroupOptions.map((group) => (
                      <option key={group} value={group} className="bg-slate-900">
                        {group === "all" ? "All" : group}
                      </option>
                    ))}
                  </select>
                </label>
                <label className="flex items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1">
                  <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Search</span>
                  <input
                    value={categorySearch}
                    onChange={(event) => setCategorySearch(event.target.value)}
                    placeholder="Groceries"
                    className="w-32 bg-transparent text-white placeholder:text-slate-500 focus:outline-none"
                  />
                </label>
                <label className="flex items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1">
                  <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Apply</span>
                  <select
                    value={bulkCategoryType}
                    onChange={(event) => {
                      const nextType = event.target.value as IngestionPreviewRow["category"];
                      setBulkCategoryType(nextType);
                      if (nextType === "INCOME") {
                        setBulkCategoryName(resolvedIncomeOptions[0] ?? "Other income");
                      } else if (nextType === "EXPENSE") {
                        setBulkCategoryName(resolvedExpenseOptions[0] ?? "Other");
                      } else {
                        setBulkCategoryName("Investment");
                      }
                    }}
                    className="bg-transparent text-white focus:outline-none"
                  >
                    <option value="INCOME">Income</option>
                    <option value="EXPENSE">Expense</option>
                    <option value="INVESTMENT">Investment</option>
                  </select>
                </label>
                {bulkCategoryType !== "INVESTMENT" && (
                  <label className="flex items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1">
                    <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Category</span>
                    <select
                      value={resolvedBulkCategoryName}
                      onChange={(event) => setBulkCategoryName(event.target.value)}
                      className="bg-transparent text-white focus:outline-none"
                    >
                      {(bulkCategoryType === "INCOME" ? resolvedIncomeOptions : resolvedExpenseOptions).map((name) => (
                        <option key={name} value={name} className="bg-slate-900">
                          {name}
                        </option>
                      ))}
                    </select>
                  </label>
                )}
                  <button
                  type="button"
                  onClick={() => {
                    if (!safeSelectedRows.size) return;
                    onEditableChange((prev) =>
                      prev.map((row, index) =>
                        safeSelectedRows.has(index)
                          ? {
                              ...row,
                              category: bulkCategoryType,
                              categoryName:
                                bulkCategoryType === "INCOME"
                                  ? resolvedBulkCategoryName
                                  : bulkCategoryType === "EXPENSE"
                                    ? resolvedBulkCategoryName
                                    : "Investment",
                            }
                          : row,
                      ),
                    );
                    setSelectedRows(new Set());
                  }}
                  className="rounded-full border border-emerald-300/40 bg-emerald-400/10 px-3 py-1 text-[10px] font-semibold uppercase tracking-[0.3em] text-emerald-100 hover:border-emerald-200 disabled:opacity-60"
                  disabled={!safeSelectedRows.size}
                >
                  Apply
                </button>
              </div>
            </div>
            <div className="mt-3 max-h-72 overflow-auto">
              <table className="min-w-full text-left text-xs text-slate-200">
                <thead className="sticky top-0 bg-slate-900/80 text-[10px] uppercase tracking-[0.3em] text-slate-400">
                  <tr>
                    <th className="px-3 py-2">
                      <input
                        type="checkbox"
                        checked={safeSelectedRows.size > 0 && safeSelectedRows.size === editableTransactions.length}
                        onChange={(event) => {
                          if (event.target.checked) {
                            setSelectedRows(new Set(editableTransactions.map((_, index) => index)));
                          } else {
                            setSelectedRows(new Set());
                          }
                        }}
                        className="h-3.5 w-3.5 rounded border-white/40 bg-white/10"
                      />
                    </th>
                    <th className="px-3 py-2">Date</th>
                    <th className="px-3 py-2">Description</th>
                    <th className="px-3 py-2">Amount</th>
                    <th className="px-3 py-2">Category</th>
                    <th className="px-3 py-2">Confidence</th>
                  </tr>
                </thead>
                <tbody>
                  {editableTransactions.map((txn, index) => (
                    <tr key={`${txn.date}-${txn.description}-${index}`} className="border-t border-white/5">
                      <td className="px-3 py-2">
                        <input
                          type="checkbox"
                          checked={safeSelectedRows.has(index)}
                          onChange={(event) =>
                            setSelectedRows((prev) => {
                              const next = new Set(prev);
                              if (event.target.checked) {
                                next.add(index);
                              } else {
                                next.delete(index);
                              }
                              return next;
                            })
                          }
                          className="h-3.5 w-3.5 rounded border-white/40 bg-white/10"
                        />
                      </td>
                      <td className="px-3 py-2">
                        <input
                          type="date"
                          value={txn.date}
                          onChange={(event) =>
                            onEditableChange((prev) =>
                              prev.map((row, i) => (i === index ? { ...row, date: event.target.value } : row)),
                            )
                          }
                          className="w-full rounded-lg border border-white/15 bg-white/5 px-2 py-1 text-xs text-white"
                        />
                      </td>
                      <td className="px-3 py-2">
                        <input
                          type="text"
                          value={txn.description}
                          onChange={(event) =>
                            onEditableChange((prev) =>
                              prev.map((row, i) =>
                                i === index ? { ...row, description: event.target.value } : row,
                              ),
                            )
                          }
                          className="w-full rounded-lg border border-white/15 bg-white/5 px-2 py-1 text-xs text-white"
                        />
                      </td>
                      <td className="px-3 py-2">
                        <input
                          type="number"
                          step="0.01"
                          value={Number.isFinite(txn.amount) ? txn.amount : ""}
                          onChange={(event) =>
                            onEditableChange((prev) =>
                              prev.map((row, i) =>
                                i === index
                                  ? { ...row, amount: Number(event.target.value || 0) }
                                  : row,
                              ),
                            )
                          }
                          className="w-28 rounded-lg border border-white/15 bg-white/5 px-2 py-1 text-xs text-white"
                        />
                      </td>
                      <td className="px-3 py-2">
                        <div className="flex items-center gap-2">
                          <select
                            value={txn.category}
                            onChange={(event) =>
                              onEditableChange((prev) =>
                                prev.map((row, i) =>
                                  i === index
                                    ? {
                                        ...row,
                                        category: event.target.value as IngestionPreviewRow["category"],
                                        categoryName:
                                          event.target.value === "INCOME"
                                            ? resolvedIncomeOptions[0] ?? "Other income"
                                            : event.target.value === "EXPENSE"
                                              ? resolvedExpenseOptions[0] ?? "Other"
                                              : "Investment",
                                      }
                                    : row,
                                ),
                              )
                            }
                            className="rounded-lg border border-white/15 bg-white/5 px-2 py-1 text-[10px] text-white"
                          >
                            <option value="INCOME">Income</option>
                            <option value="EXPENSE">Expense</option>
                            <option value="INVESTMENT">Investment</option>
                          </select>
                          {txn.category === "INCOME" && (
                            <select
                              value={txn.categoryName}
                              onChange={(event) =>
                                onEditableChange((prev) => {
                                  const next = prev.map((row, i) =>
                                    i === index ? { ...row, categoryName: event.target.value } : row,
                                  );
                                  rememberCategory("INCOME", event.target.value);
                                  return next;
                                })
                              }
                              className="rounded-lg border border-white/15 bg-white/5 px-2 py-1 text-[10px] text-white"
                            >
                              {mergedIncomeOptions.map((name) => (
                                <option key={name} value={name} className="bg-slate-900">
                                  {name}
                                </option>
                              ))}
                            </select>
                          )}
                          {txn.category === "EXPENSE" && (
                            <select
                              value={txn.categoryName}
                              onChange={(event) =>
                                onEditableChange((prev) => {
                                  const next = prev.map((row, i) =>
                                    i === index ? { ...row, categoryName: event.target.value } : row,
                                  );
                                  rememberCategory("EXPENSE", event.target.value);
                                  return next;
                                })
                              }
                              className="rounded-lg border border-white/15 bg-white/5 px-2 py-1 text-[10px] text-white"
                            >
                              {mergedExpenseOptions.map((name) => (
                                <option key={name} value={name} className="bg-slate-900">
                                  {name}
                                </option>
                              ))}
                            </select>
                          )}
                          {txn.category === "INVESTMENT" && (
                            <span className="text-[10px] uppercase tracking-[0.3em] text-slate-400">
                              Investment
                            </span>
                          )}
                        </div>
                      </td>
                      <td className="px-3 py-2 text-[11px] text-slate-400">
                        {Math.round(txn.confidence * 100)}%
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <p className="mt-3 text-[11px] text-slate-400">
              Edits apply to date, description, amount, and category assignment.
            </p>
          </div>
        )}
      </div>
    </GlassPanel>
  );
}
