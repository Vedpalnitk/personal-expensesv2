/* eslint-disable @typescript-eslint/ban-ts-comment */
// @ts-nocheck
"use client";

import { ChangeEvent, FormEvent, useCallback, useEffect, useMemo, useState, useId } from "react";
import Link from "next/link";
import type { EChartsOption } from "echarts";
import {
  ArrowUpRight,
  ArrowLeftRight,
  BarChart2,
  Banknote,
  ClipboardList,
  Calendar,
  LineChart,
  ListChecks,
  Shield,
  Moon,
  LogOut,
  Menu,
  RefreshCw,
  Settings,
  Sparkles,
  Sun,
  TrendingUp,
  Trash2,
  Wallet2,
  Target,
  PiggyBank,
  FileUp,
} from "lucide-react";
import { deriveCategoryGroup } from "@/lib/category-groups";
import { GlassPanel } from "@/components/glass-panel";
import { EChartsChart } from "@/components/charts/echarts-chart";
import { StatusBadge } from "@/components/status-badge";
import { ToastProvider, useToast } from "@/components/toast-provider";
import type { FloorBalance, GoalItem } from "@/data/mock";
import type { Currency } from "@/generated/prisma/client";
import { deriveSmartInsights, type SmartInsight } from "@/lib/smart-insights";
import { formatCurrency, formatINR } from "@/lib/format";

const navItems = [
  { id: "dashboard", label: "Dashboard", icon: LineChart },
  { id: "income", label: "Income", icon: PiggyBank },
  { id: "investments", label: "Investments", icon: TrendingUp },
  { id: "expenses", label: "Expenses", icon: ClipboardList },
  { id: "ledger", label: "Ledger", icon: BarChart2 },
  { id: "moneyflow", label: "Moneyflow", icon: ArrowLeftRight },
  { id: "goals", label: "Goals", icon: Target },
] as const;

function arrayBufferToBase64(buffer: ArrayBuffer) {
  let binary = "";
  const bytes = new Uint8Array(buffer);
  for (let i = 0; i < bytes.byteLength; i += 1) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary);
}

type SectionId = (typeof navItems)[number]["id"];
const PAGE_SIZE = 10;
type VendorPaymentRecord = {
  id: string;
  vendor: string;
  service: string;
  amount: number;
  from: string;
  invoiceDate: string;
  dueDate?: string;
  status: "PAID" | "DUE" | "SCHEDULED";
  method: string;
  reference: string;
  accountId?: string | null;
  accountCurrency?: string | null;
};
type LedgerTableRow = {
  id: string;
  dateLabel: string;
  dateValue: Date;
  description: string;
  category: string;
  paidBy: string;
  kind: "EXPENSE" | "INCOME" | "INVESTMENT" | "TRANSFER";
  amount: number;
  currency: string;
  notes?: string;
};
type LedgerEntryPayload = {
  id: string;
  dateLabel: string;
  dateValue: string;
  description: string;
  category: string;
  amount: number;
  notes?: string;
  paidBy?: string;
  currency?: string;
  kind?: "EXPENSE" | "INCOME" | "INVESTMENT" | "TRANSFER";
};
type LlmInsight = {
  id: string;
  title: string;
  detail: string;
  severity: "info" | "warning" | "positive";
  metric?: string;
};
type ExpenseEntry = {
  id: string;
  date: string;
  description: string;
  category: string;
  amount: number;
  currency?: string | null;
  notes?: string;
  attachment?: UploadedAttachment;
  goal?: string;
  recurrence?: Recurrence;
  recurrenceEndDate?: string | null;
  recurrenceCount?: number | null;
  accountId?: string | null;
  accountName?: string | null;
};
type ExpenseFormData = {
  date: string;
  description: string;
  category: string;
  amount: number;
  notes?: string;
  attachment?: UploadedAttachment;
  goal?: string;
  recurrence?: Recurrence;
  recurrenceEndDate?: string | null;
  recurrenceCount?: number | null;
  accountId?: string | null;
};
type IngestionFormState = {
  sourceType: "csv" | "text" | "pdf" | "ofx";
  content: string;
  accountHint: string;
  currency: string;
  dryRun: boolean;
};
type UploadedAttachment = {
  key: string;
  url: string;
  name: string;
  size: number;
};

const GOAL_STATUS_OPTIONS: GoalItem["status"][] = ["NOT_STARTED", "IN_PROGRESS", "ACHIEVED", "ABANDONED"];

const goalStatusLabels: Record<GoalItem["status"], string> = {
  NOT_STARTED: "Not started",
  IN_PROGRESS: "In progress",
  ACHIEVED: "Achieved",
  ABANDONED: "On hold",
};

const goalTypeLabels: Record<GoalItem["type"], string> = {
  SAVINGS: "Savings",
  DEBT_PAYOFF: "Debt payoff",
  INVESTMENT: "Investment",
  EXPENSE_REDUCTION: "Expense reduction",
  INCOME_INCREASE: "Income increase",
  EMERGENCY_FUND: "Emergency fund",
  OTHER: "Other",
};

const formatGoalStatus = (status: GoalItem["status"]) => goalStatusLabels[status] ?? status;
const formatGoalType = (type: GoalItem["type"]) => goalTypeLabels[type] ?? type;
const formatLedgerKind = (kind: LedgerTableRow["kind"]) =>
  kind === "INCOME"
    ? "Income"
    : kind === "EXPENSE"
      ? "Expense"
      : kind === "INVESTMENT"
        ? "Investment"
        : "Transfer";
const transactionKindStyles: Record<LedgerTableRow["kind"], string> = {
  INCOME: "border-emerald-400/40 bg-emerald-500/10 text-emerald-200",
  EXPENSE: "border-rose-400/40 bg-rose-500/10 text-rose-200",
  INVESTMENT: "border-cyan-400/40 bg-cyan-500/10 text-cyan-200",
  TRANSFER: "border-indigo-400/40 bg-indigo-500/10 text-indigo-200",
};
const transactionKindDots: Record<LedgerTableRow["kind"], string> = {
  INCOME: "bg-emerald-300",
  EXPENSE: "bg-rose-300",
  INVESTMENT: "bg-cyan-300",
  TRANSFER: "bg-indigo-300",
};
const DASHBOARD_WIDGETS = [
  { id: "overall_net_worth", label: "Overall net worth" },
  { id: "smart_insights", label: "Smart insights" },
  { id: "income_vs_expenses", label: "Income vs expenses" },
  { id: "expense_timeline", label: "Expense timeline" },
  { id: "cashflow_bridge", label: "Cashflow bridge" },
  { id: "investment_mix", label: "Investment mix" },
  { id: "spending_calendar", label: "Spending calendar" },
  { id: "category_treemap", label: "Category treemap" },
  { id: "budget_vs_spend", label: "Budget vs spend" },
  { id: "weekly_spend", label: "Weekly spend rhythm" },
  { id: "cash_runway", label: "Cash runway" },
  { id: "category_spike", label: "Category spike" },
  { id: "moneyflow_summary", label: "Moneyflow summary" },
  { id: "goals_progress", label: "Goals progress" },
  { id: "recent_transactions", label: "Recent transactions" },
] as const;
type DashboardWidgetId = typeof DASHBOARD_WIDGETS[number]["id"];
const DASHBOARD_WIDGET_LOCKED = new Set<DashboardWidgetId>([
  "overall_net_worth",
  "smart_insights",
  "goals_progress",
  "recent_transactions",
]);
const DEFAULT_DASHBOARD_VISIBILITY = DASHBOARD_WIDGETS.reduce((acc, widget) => {
  acc[widget.id] = true;
  return acc;
}, {} as Record<DashboardWidgetId, boolean>);
const formatGoalPriority = (priority: number) =>
  ({ 1: "High", 2: "Medium", 3: "Low" }[priority as 1 | 2 | 3] ?? `P${priority}`);
type ResidentProfile = {
  id: string;
  name: string;
  floor: string;
  role: "OWNER" | "MEMBER";
  contact: string;
  folioId: string | null;
  folioName: string | null;
  isAdmin: boolean;
};


type SortDirection = "asc" | "desc";
type SortState<K extends string = string> = {
  key: K;
  direction: SortDirection;
};

type Recurrence = "NONE" | "WEEKLY" | "MONTHLY" | "QUARTERLY" | "YEARLY";

const getInitials = (name: string) =>
  name
    .split(" ")
    .filter(Boolean)
    .map((part) => part[0])
    .join("")
    .slice(0, 2)
    .toUpperCase();

type AddExpenseFormProps = {
  expenseCategories: MetadataCategory[];
  accounts: AccountItem[];
  onSubmit: (expense: ExpenseFormData) => void;
};
type AddExpenseFormComponentProps = AddExpenseFormProps & { onSubmitted?: () => void };

type GoalFormValues = Omit<GoalItem, "id">;

const monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
const recurrenceOptions: Recurrence[] = ["NONE", "WEEKLY", "MONTHLY", "QUARTERLY", "YEARLY"];
type IncomeEntry = {
  id: string;
  categoryId: string;
  categoryName: string;
  categorySlug: string;
  accountId: string | null;
  accountName: string | null;
  accountCategory: string | null;
  amount: number;
  currency: string;
  receivedDate: string;
  description: string;
  notes?: string | null;
  recurrence?: Recurrence;
  recurrenceEndDate?: string | null;
  recurrenceCount?: number | null;
};
type IncomeFormData = {
  amount: number;
  categoryId: string;
  accountId?: string | null;
  receivedDate: string;
  currency: string;
  description?: string;
  notes?: string;
  recurrence?: Recurrence;
  recurrenceEndDate?: string | null;
  recurrenceCount?: number | null;
};
type AccountItem = {
  id: string;
  name: string;
  category: string;
  currency: string;
  balance?: {
    available: number;
  };
  recent?: {
    id: string;
    amount: number;
    type: string;
    description: string;
    reference?: string | null;
    postedAt: string;
  }[];
};
type InvestmentEntry = {
  id: string;
  date: string;
  accountId: string | null;
  accountName: string;
  currency: string;
  amount: number;
  note?: string;
  description: string;
  recurrence?: Recurrence;
  recurrenceEndDate?: string | null;
  recurrenceCount?: number | null;
};
type MetadataCategory = {
  id: string;
  name: string;
  slug: string;
  isActive: boolean;
  group?: string;
};
type MonthlyBudgetEntry = {
  id: string;
  group: string;
  month: string;
  amount: number;
  currency: string;
};

export default function Home() {
  return (
    <ToastProvider>
      <DashboardApp />
    </ToastProvider>
  );
}

function DashboardApp() {
  const pushToast = useToast();
  const getErrorMessage = useCallback((error: unknown) => {
    if (error instanceof Error) return error.message;
    if (typeof error === "string") return error;
    return "Unexpected error. Please try again.";
  }, []);
  const notifyError = useCallback(
    (title: string, error: unknown) => {
      pushToast({ title, description: getErrorMessage(error), variant: "error" });
    },
    [getErrorMessage, pushToast],
  );
  const notifySuccess = useCallback(
    (title: string, description?: string) => {
      pushToast({ title, description, variant: "success" });
    },
    [pushToast],
  );
  const [activeSection, setActiveSection] = useState<SectionId>("dashboard");
  const [theme, setTheme] = useState<"dark" | "light">("dark");
  const [mobileNavOpen, setMobileNavOpen] = useState(false);
  const [expenses, setExpenses] = useState<ExpenseEntry[]>([]);
  const [goalList, setGoalList] = useState<GoalItem[]>([]);
  const [floorBalances, setFloorBalances] = useState<FloorBalance[]>([]);
  const [ledgerEntries, setLedgerEntries] = useState<LedgerTableRow[]>([]);
  const [incomeEntries, setIncomeEntries] = useState<IncomeEntry[]>([]);
  const [incomeCategories, setIncomeCategories] = useState<MetadataCategory[]>([]);
  const [expenseCategories, setExpenseCategories] = useState<MetadataCategory[]>([]);
  const [accounts, setAccounts] = useState<AccountItem[]>([]);
  const [investmentEntries, setInvestmentEntries] = useState<InvestmentEntry[]>([]);
  const [smartInsights, setSmartInsights] = useState<SmartInsight[]>([]);
  const [insightsGeneratedAt, setInsightsGeneratedAt] = useState<Date | null>(null);
  const [llmInsights, setLlmInsights] = useState<LlmInsight[]>([]);
  const [llmInsightsStatus, setLlmInsightsStatus] = useState<"idle" | "loading" | "ready" | "error">("idle");
  const [llmInsightsError, setLlmInsightsError] = useState<string | null>(null);
  const [llmInsightsGeneratedAt, setLlmInsightsGeneratedAt] = useState<Date | null>(null);
  const [llmInsightsWarnings, setLlmInsightsWarnings] = useState<string[]>([]);
  const [ingestionFormState, setIngestionForm] = useState<IngestionFormState>({
    sourceType: "csv",
    content: "",
    accountHint: "",
    currency: "",
    dryRun: true,
  });
  const [ingestionSubmitting, setIngestionSubmitting] = useState(false);
  const [ingestionWarnings, setIngestionWarnings] = useState<string[]>([]);
  const [moneyflowMonth, setMoneyflowMonth] = useState(() => {
    const now = new Date();
    return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, "0")}`;
  });
  const toggleIncomeRecurring = (id: string, recurrence: Recurrence) => {
    setIncomeEntries((prev) =>
      prev.map((entry) =>
        entry.id === id ? { ...entry, recurrence } : entry,
      ),
    );
  };
  const toggleExpenseRecurring = (id: string, recurrence: Recurrence) => {
    setExpenses((prev) =>
      prev.map((entry) =>
        entry.id === id ? { ...entry, recurrence } : entry,
      ),
    );
  };
  const toggleInvestmentRecurring = (id: string, recurrence: Recurrence) => {
    setInvestmentEntries((prev) =>
      prev.map((entry) =>
        entry.id === id ? { ...entry, recurrence } : entry,
      ),
    );
  };
  const [addExpenseOpen, setAddExpenseOpen] = useState(false);
  const [addIncomeOpen, setAddIncomeOpen] = useState(false);
  const [addInvestmentOpen, setAddInvestmentOpen] = useState(false);
  const [addTransferOpen, setAddTransferOpen] = useState(false);
  const [addRemittanceOpen, setAddRemittanceOpen] = useState(false);
  const [ingestionOpen, setIngestionOpen] = useState(false);
  const [ledgerEditing, setLedgerEditing] = useState<LedgerTableRow | null>(null);
  const [ledgerSaving, setLedgerSaving] = useState(false);
  const [goalModalOpen, setGoalModalOpen] = useState(false);
  const [goalEditing, setGoalEditing] = useState<GoalItem | null>(null);
  const [profileEditOpen, setProfileEditOpen] = useState(false);
  const [currencyPreferences, setCurrencyPreferences] = useState<{ primary: string; secondary: string | null }>({
    primary: "INR",
    secondary: null,
  });
  const [displayCurrency, setDisplayCurrency] = useState<string>("INR");
  const fetchAccountBalances = useCallback(async () => {
    try {
      const response = await fetch("/api/accounts", { cache: "no-store" });
      if (!response.ok) throw new Error("Failed to load accounts");
      const payload = await response.json();
      if (Array.isArray(payload?.accounts)) {
        setAccounts((previous) => {
          const map = new Map(previous.map((account) => [account.id, account]));
          payload.accounts.forEach((account: AccountItem) => {
            map.set(account.id, {
              ...(map.get(account.id) ?? account),
              balance: account.balance,
              recent: account.recent,
            });
          });
          return Array.from(map.values());
        });
      }
    } catch (error) {
      console.error("Failed to load account balances", error);
    }
  }, []);
  const updateLedgerEntry = useCallback(
    async (
      id: string,
      updates: {
        entryType?: "EXPENSE" | "INCOME" | "INVESTMENT";
        date?: string;
        description?: string;
        category?: string;
        amount?: number;
        notes?: string | null;
      },
    ) => {
      try {
        const response = await fetch("/api/ledger", {
          method: "PATCH",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ id, ...updates }),
        });
        const payload = await response.json().catch(() => null);
        if (!response.ok || !payload?.entry) {
          const message =
            (payload && typeof payload.error === "string" && payload.error) ||
            (await response.text().catch(() => null)) ||
            "Failed to update ledger entry";
          throw new Error(message);
        }

        const updated = payload.entry as LedgerEntryPayload & { currency?: string | null; paidBy?: string | null };
        const parsedDate = new Date(updated.dateValue);
        const dateValue = Number.isNaN(parsedDate.getTime()) ? new Date() : parsedDate;
        const row: LedgerTableRow = {
          id: updated.id,
          dateLabel: formatDate(updated.dateLabel),
          dateValue,
          description: updated.description,
          category: updated.category,
          paidBy: updated.paidBy ?? "Personal",
          amount: updated.amount,
          currency: updated.currency ?? currencyPreferences.primary,
          notes: updated.notes ?? undefined,
          kind: updated.kind ?? "EXPENSE",
        };

        setLedgerEntries((prev) => prev.map((entry) => (entry.id === id ? row : entry)));

        if (typeof payload.deletedExpenseId === "string" && payload.deletedExpenseId.length > 0) {
          setExpenses((prev) => prev.filter((expense) => expense.id !== payload.deletedExpenseId));
        }
        if (payload.income && typeof payload.income.id === "string") {
          setIncomeEntries((prev) => [
            payload.income as IncomeEntry,
            ...prev.filter((income) => income.id !== payload.income.id),
          ]);
        }
        if (payload.investment && typeof payload.investment.id === "string") {
          setInvestmentEntries((prev) => [
            payload.investment as InvestmentEntry,
            ...prev.filter((investment) => investment.id !== payload.investment.id),
          ]);
        }

        if (payload.expense && typeof payload.expense.id === "string") {
          setExpenses((prev) =>
            prev.map((expense) =>
              expense.id === payload.expense.id
                ? {
                    ...expense,
                    date: payload.expense.date,
                    description: payload.expense.description,
                    category: payload.expense.category,
                    amount: payload.expense.amount,
                    notes: payload.expense.notes ?? undefined,
                  }
                : expense,
            ),
          );
        }

        await fetchAccountBalances();
        notifySuccess("Ledger entry updated", row.description);
      } catch (error) {
        notifyError("Failed to update ledger entry", error);
        throw error;
      }
    },
    [currencyPreferences.primary, fetchAccountBalances, notifyError, notifySuccess],
  );

  const allowedCurrencies = useMemo(() => {
    const primary = currencyPreferences.primary || "INR";
    const secondary = currencyPreferences.secondary;
    return secondary && secondary !== primary ? [primary, secondary] : [primary];
  }, [currencyPreferences]);
  const goalsForCurrency = useMemo(() => {
    const baseCurrency = currencyPreferences.primary || "INR";
    return goalList.filter((goal) => (goal.currency ?? baseCurrency) === displayCurrency);
  }, [currencyPreferences.primary, displayCurrency, goalList]);
  const ingestionCurrencyOptions = useMemo(
    () => (allowedCurrencies.length ? allowedCurrencies : ["INR"]),
    [allowedCurrencies],
  );
  const canSubmitIngestion = ingestionFormState.content.trim().length > 0 && !!ingestionFormState.sourceType;
  const [currentUser, setCurrentUser] = useState<ResidentProfile | null>(null);
  const storageKey = useCallback(
    (key: string) => (currentUser?.id ? `sparrow:${currentUser.id}:${key}` : `sparrow:${key}`),
    [currentUser?.id],
  );
  useEffect(() => {
    if (!currentUser?.id) return;
    const legacyKeys = [
      { legacy: "sparrow:displayCurrency", key: "displayCurrency" },
      { legacy: "sparrow:xp-theme", key: "xp-theme" },
      { legacy: "sparrow:dashboard-widget-visibility", key: "dashboard-widget-visibility" },
      { legacy: "sparrow:moneyflow-include-transfers", key: "moneyflow-include-transfers" },
      { legacy: "sparrow:moneyflow-include-investments", key: "moneyflow-include-investments" },
    ];

    legacyKeys.forEach(({ legacy, key }) => {
      const legacyValue = window.localStorage.getItem(legacy);
      const userKey = storageKey(key);
      if (legacyValue && !window.localStorage.getItem(userKey)) {
        window.localStorage.setItem(userKey, legacyValue);
      }
      if (legacyValue !== null) {
        window.localStorage.removeItem(legacy);
      }
    });
  }, [currentUser?.id, storageKey]);
  const [authLoading, setAuthLoading] = useState(true);
  const [vendorPaymentRecords, setVendorPaymentRecords] = useState<VendorPaymentRecord[]>([]);
  const recalcSmartInsights = useCallback(() => {
    const preferredCurrency = (displayCurrency as Currency) || (currencyPreferences.primary as Currency) || "INR";
    const resolvedPrimary = currencyPreferences.primary || "INR";
    const expensesForCurrency = expenses.filter(
      (expense) => ((expense.currency ?? resolvedPrimary) as string) === displayCurrency,
    );
    const incomesForCurrency = incomeEntries.filter((income) => income.currency === displayCurrency);
    const vendorPaymentsForCurrency = vendorPaymentRecords.filter(
      (payment) => ((payment.accountCurrency ?? resolvedPrimary) as string) === displayCurrency,
    );
    const insights = deriveSmartInsights({
      expenses: expensesForCurrency.map((expense) => ({
        ...expense,
        currency: expense.currency ?? preferredCurrency,
      })),
      incomes: incomesForCurrency,
      vendorPayments: vendorPaymentsForCurrency,
      currency: preferredCurrency,
    });
    setSmartInsights(insights);
    setInsightsGeneratedAt(new Date());
  }, [currencyPreferences.primary, displayCurrency, expenses, incomeEntries, vendorPaymentRecords]);
  useEffect(() => {
    recalcSmartInsights();
  }, [recalcSmartInsights]);
  const fetchLlmInsights = useCallback(async () => {
    try {
      setLlmInsightsStatus("loading");
      setLlmInsightsError(null);
      const response = await fetch(`/api/insights/llm?currency=${displayCurrency}`, { cache: "no-store" });
      if (!response.ok) {
        const errorText = await response.text().catch(() => "Failed to load insights");
        throw new Error(errorText);
      }
      const data = (await response.json()) as {
        insights?: LlmInsight[];
        generatedAt?: string;
        warnings?: string[];
      };
      setLlmInsights(Array.isArray(data.insights) ? data.insights : []);
      setLlmInsightsGeneratedAt(data.generatedAt ? new Date(data.generatedAt) : new Date());
      setLlmInsightsWarnings(Array.isArray(data.warnings) ? data.warnings : []);
      setLlmInsightsStatus("ready");
    } catch (error) {
      setLlmInsightsStatus("error");
      setLlmInsightsError(error instanceof Error ? error.message : "Failed to load insights");
    }
  }, [displayCurrency]);
  const refreshIngestedData = useCallback(async () => {
    try {
      const [expensesRes, incomeRes, ledgerRes, investmentsRes] = await Promise.all([
        fetch("/api/expenses", { cache: "no-store" }),
        fetch("/api/income", { cache: "no-store" }),
        fetch("/api/ledger", { cache: "no-store" }),
        fetch("/api/investments", { cache: "no-store" }),
      ]);
      if (!expensesRes.ok || !incomeRes.ok || !ledgerRes.ok || !investmentsRes.ok) {
        throw new Error("Failed to refresh data after ingestion");
      }
      const [expensesData, incomeData, ledgerData, investmentsData] = await Promise.all([
        expensesRes.json(),
        incomeRes.json(),
        ledgerRes.json(),
        investmentsRes.json(),
      ]);
      if (Array.isArray(expensesData.expenses)) {
        const normalizedExpenses = expensesData.expenses.map((expense: ExpenseEntry & { isRecurring?: boolean }) => {
          const { isRecurring: legacyRecurring, ...rest } = expense;
          const recurrence = expense.recurrence ?? (legacyRecurring ? "MONTHLY" : "NONE");
          return { ...rest, recurrence };
        });
        setExpenses(normalizedExpenses);
      }
      if (Array.isArray(incomeData?.incomes)) {
        const normalizedIncome = incomeData.incomes.map((entry: IncomeEntry & { isRecurring?: boolean }) => {
          const { isRecurring: legacyRecurring, ...rest } = entry;
          const recurrence = entry.recurrence ?? (legacyRecurring ? "MONTHLY" : "NONE");
          return { ...rest, recurrence };
        });
        setIncomeEntries(normalizedIncome);
      }
      if (Array.isArray(ledgerData.entries)) {
        const mapped: LedgerTableRow[] = ledgerData.entries.map((entry: LedgerEntryPayload) => {
          const parsedDate = new Date(entry.dateValue);
          const dateValue = Number.isNaN(parsedDate.getTime()) ? new Date() : parsedDate;
          return {
            id: entry.id,
            dateLabel: formatDate(entry.dateLabel),
            dateValue,
            description: entry.description,
            category: entry.category,
            paidBy: entry.paidBy ?? "Personal",
            amount: entry.amount,
            currency: entry.currency ?? currencyPreferences.primary,
            notes: entry.notes ?? undefined,
            kind: entry.kind ?? "EXPENSE",
          };
        });
        setLedgerEntries(mapped);
      }
      if (Array.isArray(investmentsData?.investments)) {
        const normalizedInvestments = investmentsData.investments.map(
          (entry: InvestmentEntry & { isRecurring?: boolean }) => {
            const { isRecurring, ...rest } = entry;
            const recurrence = entry.recurrence ?? (isRecurring ? "MONTHLY" : "NONE");
            return { ...rest, recurrence };
          },
        );
        setInvestmentEntries(normalizedInvestments);
      }
      await fetchAccountBalances();
      recalcSmartInsights();
    } catch (error) {
      console.error("Failed to refresh ingestion data", error);
      notifyError("Failed to refresh ingestion data", error);
    }
  }, [currencyPreferences.primary, fetchAccountBalances, notifyError, recalcSmartInsights]);
  const handleDeleteLedgerEntry = useCallback(
    async (entry: LedgerTableRow) => {
      if (entry.kind === "TRANSFER") return;
      try {
        const response = await fetch("/api/ledger", {
          method: "DELETE",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ id: entry.id }),
        });
        const payload = await response.json().catch(() => null);
        if (!response.ok) {
          const message =
            (payload && typeof payload.error === "string" && payload.error) ||
            (await response.text().catch(() => null)) ||
            "Failed to delete ledger entry";
          throw new Error(message);
        }
        setLedgerEntries((prev) => prev.filter((row) => row.id !== entry.id));
        if (typeof payload?.deletedExpenseId === "string") {
          setExpenses((prev) => prev.filter((expense) => expense.id !== payload.deletedExpenseId));
        }
        if (typeof payload?.deletedIncomeId === "string") {
          setIncomeEntries((prev) => prev.filter((income) => income.id !== payload.deletedIncomeId));
        }
        if (typeof payload?.deletedInvestmentId === "string") {
          setInvestmentEntries((prev) => prev.filter((investment) => investment.id !== payload.deletedInvestmentId));
        }
        await fetchAccountBalances();
        notifySuccess("Transaction deleted", entry.description);
      } catch (error) {
        notifyError("Failed to delete ledger entry", error);
      }
    },
    [fetchAccountBalances, notifyError, notifySuccess],
  );
  const floorOptions = useMemo(() => floorBalances.map((floor) => floor.floor), [floorBalances]);
  const expensesForCurrency = useMemo(() => {
    const resolvedPrimary = currencyPreferences.primary || "INR";
    return expenses.filter((expense) => (expense.currency ?? resolvedPrimary) === displayCurrency);
  }, [currencyPreferences.primary, displayCurrency, expenses]);
  const vendorPaymentsForCurrency = useMemo(() => {
    const resolvedPrimary = currencyPreferences.primary || "INR";
    return vendorPaymentRecords.filter((payment) => (payment.accountCurrency ?? resolvedPrimary) === displayCurrency);
  }, [currencyPreferences.primary, displayCurrency, vendorPaymentRecords]);
  const incomesForCurrency = useMemo(
    () => incomeEntries.filter((income) => income.currency === displayCurrency),
    [incomeEntries, displayCurrency],
  );
  const investmentsForCurrency = useMemo(
    () => investmentEntries.filter((investment) => investment.currency === displayCurrency),
    [investmentEntries, displayCurrency],
  );
  const accountsForCurrency = useMemo(
    () => accounts.filter((account) => account.currency === displayCurrency),
    [accounts, displayCurrency],
  );
  const transactionalAccounts = useMemo(
    () => accountsForCurrency.filter((account) => account.category !== "DEPOSIT" && account.category !== "INVESTMENT"),
    [accountsForCurrency],
  );
  const investmentAccounts = useMemo(
    () => accountsForCurrency.filter((account) => account.category === "DEPOSIT" || account.category === "INVESTMENT"),
    [accountsForCurrency],
  );
  const sortedExpenses = useMemo(
    () =>
      [...expensesForCurrency].sort(
        (a, b) => new Date(a.date).getTime() - new Date(b.date).getTime(),
      ),
    [expensesForCurrency],
  );
  const monthlyTrend = useMemo(() => groupExpensesByMonth(sortedExpenses), [sortedExpenses]);
  const monthlyAverage = useMemo(() => {
    if (!monthlyTrend.length) return 0;
    const sum = monthlyTrend.reduce((acc, row) => acc + row.total, 0);
    return sum / monthlyTrend.length;
  }, [monthlyTrend]);
  const currentMonthKey = new Date().toISOString().slice(0, 7);
  const monthlyExpenseTotal = useMemo(
    () =>
      expensesForCurrency
        .filter((expense) => expense.date.startsWith(currentMonthKey))
        .reduce((sum, expense) => sum + expense.amount, 0),
    [expensesForCurrency, currentMonthKey],
  );
  const monthlyIncomeTotal = useMemo(
    () =>
      incomesForCurrency
        .filter((income) => income.receivedDate.startsWith(currentMonthKey))
        .reduce((sum, income) => sum + income.amount, 0),
    [incomesForCurrency, currentMonthKey],
  );
  const budgetCap = 100000;
  const netBalance = useMemo(
    () =>
      accountsForCurrency.reduce((sum, account) => sum + (account.balance?.available ?? 0), 0),
    [accountsForCurrency],
  );
  const calcUpcomingImpact = useCallback(
    (days: number) => {
      const now = new Date();
      const horizon = new Date();
      horizon.setDate(now.getDate() + days);
      const upcomingIncome = incomesForCurrency
        .filter((income) => {
          const d = new Date(income.receivedDate);
          return d > now && d <= horizon;
        })
        .reduce((sum, income) => sum + income.amount, 0);
      const upcomingBills = vendorPaymentsForCurrency
        .filter((bill) => {
          if (!bill.dueDate) return false;
          const d = new Date(bill.dueDate);
          return d > now && d <= horizon && bill.status === "DUE";
        })
        .reduce((sum, bill) => sum + bill.amount, 0);
      return upcomingIncome - upcomingBills;
    },
    [incomesForCurrency, vendorPaymentsForCurrency],
  );
  const monthToDateRemaining = budgetCap - monthlyExpenseTotal;
  const upcomingImpact30 = calcUpcomingImpact(30);
  const categoryBreakdown = useMemo(() => {
    const totals: Record<string, number> = {};
    sortedExpenses.forEach((expense) => {
      totals[expense.category] = (totals[expense.category] ?? 0) + expense.amount;
    });
    return totals;
  }, [sortedExpenses]);
  const recentExpensesList = useMemo(
    () => sortedExpenses.slice(-5).reverse(),
    [sortedExpenses],
  );
  const handleSaveGoal = async (goal: GoalFormValues) => {
    try {
      if (goalEditing) {
        const response = await fetch(`/api/goals/${goalEditing.id}`, {
          method: "PUT",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(goal),
        });
        if (!response.ok) throw new Error("Failed to update project");
        const data = await response.json();
        if (data?.goal) {
          setGoalList((prev) =>
            prev.map((existing) => (existing.id === data.goal.id ? data.project : existing)),
          );
        }
      } else {
        const response = await fetch("/api/goals", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(goal),
        });
        if (!response.ok) throw new Error("Failed to create project");
        const data = await response.json();
        if (data?.goal) {
          setGoalList((prev) => [data.goal, ...prev]);
        }
      }
      notifySuccess(goalEditing ? "Project updated" : "Project added", goal.name);
    } catch (error) {
      console.error("Failed to save project", error);
      notifyError("Failed to save project", error);
    } finally {
      setGoalEditing(null);
      setGoalModalOpen(false);
    }
  };
  const handleSaveProfile = async (updated: ResidentProfile) => {
    void updated;
    // No-op for single user app - profile updates not supported
    setProfileEditOpen(false);
  };

  useEffect(() => {
    let ignore = false;
    const bootstrap = async () => {
      try {
      const [
        expensesRes,
        vendorRes,
        projectsRes,
        ledgerRes,
        metadataRes,
        incomeRes,
        accountsRes,
        investmentsRes,
      ] = await Promise.all([
        fetch("/api/expenses", { cache: "no-store" }),
        fetch("/api/vendor-payments", { cache: "no-store" }),
        fetch("/api/goals", { cache: "no-store" }),
        fetch("/api/ledger", { cache: "no-store" }),
        fetch("/api/metadata", { cache: "no-store" }),
        fetch("/api/income", { cache: "no-store" }),
        fetch("/api/accounts", { cache: "no-store" }),
        fetch("/api/investments", { cache: "no-store" }),
      ]);
      if (!expensesRes.ok) throw new Error("Failed to load expenses");
      if (!vendorRes.ok) throw new Error("Failed to load vendor payments");
      if (!projectsRes.ok) throw new Error("Failed to load goals");
      if (!ledgerRes.ok) throw new Error("Failed to load ledger");
      if (!metadataRes.ok) throw new Error("Failed to load metadata");
      if (!incomeRes.ok) throw new Error("Failed to load income");
      if (!accountsRes.ok) throw new Error("Failed to load accounts");
      if (!investmentsRes.ok) throw new Error("Failed to load investments");

      const [
        expensesData,
        vendorData,
        projectsData,
        ledgerData,
        metadataData,
        incomeData,
        accountsData,
        investmentsData,
      ] = await Promise.all([
        expensesRes.json(),
        vendorRes.json(),
        projectsRes.json(),
        ledgerRes.json(),
        metadataRes.json(),
        incomeRes.json(),
        accountsRes.json(),
        investmentsRes.json(),
      ]);
        if (ignore) return;

        let normalizedExpenses: ExpenseEntry[] = [];
        let normalizedIncome: IncomeEntry[] = [];
        let normalizedVendorPayments: VendorPaymentRecord[] = [];

        if (metadataData?.currencies?.selected) {
          setCurrencyPreferences({
            primary: metadataData.currencies.selected.primary,
            secondary: metadataData.currencies.selected.secondary ?? null,
          });
        }
        if (Array.isArray(metadataData?.categories?.income)) {
          setIncomeCategories(
            metadataData.categories.income.filter((category: MetadataCategory) => category.isActive !== false),
          );
        }
        if (Array.isArray(metadataData?.categories?.expense)) {
          const activeExpenses = metadataData.categories.expense.filter(
            (category: MetadataCategory) => category.isActive !== false,
          );
          const enriched = activeExpenses.map((category: MetadataCategory) => ({
            ...category,
            group: deriveCategoryGroup(category.slug),
          }));
          setExpenseCategories(enriched);
        }
        if (Array.isArray(accountsData?.accounts)) {
          setAccounts(accountsData.accounts);
        } else if (Array.isArray(metadataData?.accounts)) {
          setAccounts(metadataData.accounts);
        }

        if (Array.isArray(expensesData.expenses)) {
          normalizedExpenses = expensesData.expenses.map((expense: ExpenseEntry & { isRecurring?: boolean }) => {
            const { isRecurring: legacyRecurring, ...rest } = expense;
            const recurrence = expense.recurrence ?? (legacyRecurring ? "MONTHLY" : "NONE");
            return { ...rest, recurrence };
          });
          setExpenses(normalizedExpenses);
        }
        if (Array.isArray(vendorData.vendorPayments)) {
          normalizedVendorPayments = vendorData.vendorPayments.map((payment: VendorPaymentRecord & { accountId?: string | null; accountCurrency?: string | null }) => ({
            ...payment,
            invoiceDate: payment.invoiceDate.slice(0, 10),
            dueDate: payment.dueDate ? payment.dueDate.slice(0, 10) : undefined,
            accountCurrency: payment.accountCurrency ?? payment.account?.currency ?? payment.currency ?? null,
            accountId: payment.accountId ?? null,
          }));
          setVendorPaymentRecords(normalizedVendorPayments);
        }
        if (Array.isArray(projectsData.goals)) {
          setGoalList(projectsData.goals);
        }
        if (Array.isArray(ledgerData.entries)) {
          const primaryCurrency = metadataData?.currencies?.selected?.primary ?? "INR";
          const mapped: LedgerTableRow[] = ledgerData.entries.map((entry: LedgerEntryPayload) => {
            const parsedDate = new Date(entry.dateValue);
            const dateValue = Number.isNaN(parsedDate.getTime()) ? new Date() : parsedDate;
            return {
              id: entry.id,
              dateLabel: formatDate(entry.dateLabel),
              dateValue,
              description: entry.description,
              category: entry.category,
              paidBy: entry.paidBy ?? "Personal",
              amount: entry.amount,
              currency: entry.currency ?? primaryCurrency,
              notes: entry.notes ?? undefined,
              kind: entry.kind ?? "EXPENSE",
            };
          });
          setLedgerEntries(mapped);
        }
        if (Array.isArray(incomeData?.incomes)) {
          normalizedIncome = incomeData.incomes.map((entry: IncomeEntry & { isRecurring?: boolean }) => {
            const { isRecurring: legacyRecurring, ...rest } = entry;
            const recurrence = entry.recurrence ?? (legacyRecurring ? "MONTHLY" : "NONE");
            return { ...rest, recurrence };
          });
          setIncomeEntries(normalizedIncome);
        }
        if (Array.isArray(investmentsData?.investments)) {
          const normalizedInvestments = investmentsData.investments.map(
            (entry: InvestmentEntry & { isRecurring?: boolean }) => {
              const { isRecurring, ...rest } = entry;
              const recurrence = entry.recurrence ?? (isRecurring ? "MONTHLY" : "NONE");
              return { ...rest, recurrence };
            },
          );
          setInvestmentEntries(normalizedInvestments);
        }
      } catch (error) {
        console.error("Failed to load dashboard data", error);
        notifyError("Failed to load dashboard data", error);
      }
    };
    bootstrap();
    return () => {
      ignore = true;
    };
  }, [notifyError]);

  useEffect(() => {
    if (!allowedCurrencies.length) return;
    const stored = window.localStorage.getItem(storageKey("displayCurrency"));
    if (stored && allowedCurrencies.includes(stored)) {
      setDisplayCurrency(stored);
      return;
    }
    setDisplayCurrency((prev) => (allowedCurrencies.includes(prev) ? prev : allowedCurrencies[0]));
  }, [allowedCurrencies, storageKey]);

  useEffect(() => {
    if (!displayCurrency) return;
    window.localStorage.setItem(storageKey("displayCurrency"), displayCurrency);
  }, [displayCurrency, storageKey]);

  useEffect(() => {
    void fetchAccountBalances();
  }, [fetchAccountBalances]);
  const handleAddExpense = async (data: ExpenseFormData) => {
    try {
      const response = await fetch("/api/expenses", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(data),
      });
      if (!response.ok) throw new Error("Failed to create expense");
      const payload = await response.json();
      const expenseList = Array.isArray(payload?.expenses)
        ? payload.expenses
        : payload?.expense
          ? [payload.expense]
          : [];
      if (expenseList.length) {
        const mapped = expenseList.map((item: ExpenseEntry & { isRecurring?: boolean }) => {
          const { isRecurring, ...expense } = item;
          return {
            ...expense,
            recurrence: expense.recurrence ?? data.recurrence ?? (isRecurring ? "MONTHLY" : "NONE"),
          };
        });
        mapped.sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime());
        setExpenses((prev) => [...mapped, ...prev]);
        notifySuccess(
          "Expense saved",
          `${mapped[0].category} · ${formatINR(mapped[0].amount)}${mapped.length > 1 ? ` · ${mapped.length} entries` : ""}`,
        );
      }
      const ledgerList = Array.isArray(payload?.ledgerEntries)
        ? payload.ledgerEntries
        : payload?.ledgerEntry
          ? [payload.ledgerEntry]
          : [];
      if (ledgerList.length) {
        const mappedLedger = ledgerList.map((entry: LedgerEntryPayload) => {
          const parsed = new Date(entry.dateValue);
          const dateValue = Number.isNaN(parsed.getTime()) ? new Date() : parsed;
          return {
            id: entry.id,
            dateLabel: formatDate(entry.dateLabel),
            dateValue,
            description: entry.description,
            category: entry.category,
            paidBy: entry.paidBy ?? "Personal",
            amount: entry.amount,
            currency: entry.currency ?? currencyPreferences.primary,
            notes: entry.notes ?? undefined,
            kind: entry.kind ?? "EXPENSE",
          } as LedgerTableRow;
        });
        mappedLedger.sort((a, b) => b.dateValue.getTime() - a.dateValue.getTime());
        setLedgerEntries((prev) => [...mappedLedger, ...prev]);
      }
      await fetchAccountBalances();
      await refreshFloors();
    } catch (error) {
      console.error("Failed to add expense", error);
      notifyError("Failed to add expense", error);
    }
  };
  const handleAddIncome = async (data: IncomeFormData) => {
    try {
      const response = await fetch("/api/income", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(data),
      });
      const payload = await response.json().catch(() => null);
      const incomeList = Array.isArray(payload?.incomes)
        ? payload.incomes
        : payload?.income
          ? [payload.income]
          : [];
      if (!response.ok || !incomeList.length) {
        const message =
          (payload && typeof payload.error === "string" && payload.error) ||
          (await response.text().catch(() => null)) ||
          "Failed to add income";
        throw new Error(message);
      }
      const mapped = incomeList.map((item: IncomeEntry & { isRecurring?: boolean }) => {
        const { isRecurring, ...income } = item;
        return {
          ...income,
          recurrence: income.recurrence ?? data.recurrence ?? (isRecurring ? "MONTHLY" : "NONE"),
        };
      });
      mapped.sort((a, b) => new Date(b.receivedDate).getTime() - new Date(a.receivedDate).getTime());
      setIncomeEntries((prev) => [...mapped, ...prev]);
      notifySuccess(
        "Income saved",
        `${mapped[0].categoryName} · ${formatCurrency(mapped[0].amount, mapped[0].currency)}${
          mapped.length > 1 ? ` · ${mapped.length} entries` : ""
        }`,
      );
      await fetchAccountBalances();
    } catch (error) {
      console.error("Failed to add income", error);
      notifyError("Failed to add income", error);
    }
  };
  const handleAddTransfer = async (payload: {
    fromAccountId: string;
    toAccountId: string;
    amount: number;
    date: string;
    reference?: string;
    recurrence?: Recurrence;
    recurrenceEndDate?: string | null;
    recurrenceCount?: number | null;
  }) => {
    try {
      const response = await fetch("/api/transfers", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });
      const data = await response.json().catch(() => null);
      if (!response.ok) {
        const message = (data && typeof data.error === "string" && data.error) || "Failed to create transfer";
        throw new Error(message);
      }
      const occurrenceCount = Array.isArray(data?.occurrences) ? data.occurrences.length : 1;
      notifySuccess(
        "Transfer saved",
        `${payload.amount} moved${occurrenceCount > 1 ? ` · ${occurrenceCount} entries` : ""}`,
      );
      await fetchAccountBalances();
    } catch (error) {
      console.error("Failed to create transfer", error);
      notifyError("Failed to create transfer", error);
    }
  };
  const handleAddRemittance = async (payload: {
    fromAccountId: string;
    toAccountId: string;
    debitAmount: number;
    creditAmount: number;
    date: string;
    reference?: string;
    recurrence?: Recurrence;
    recurrenceEndDate?: string | null;
    recurrenceCount?: number | null;
  }) => {
    try {
      const response = await fetch("/api/remittances", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });
      const data = await response.json().catch(() => null);
      if (!response.ok) {
        const message = (data && typeof data.error === "string" && data.error) || "Failed to create remittance";
        throw new Error(message);
      }
      const occurrenceCount = Array.isArray(data?.occurrences) ? data.occurrences.length : 1;
      notifySuccess(
        "Remittance saved",
        `Funds moved across currencies${occurrenceCount > 1 ? ` · ${occurrenceCount} entries` : ""}`,
      );
      await fetchAccountBalances();
    } catch (error) {
      console.error("Failed to create remittance", error);
      notifyError("Failed to create remittance", error);
    }
  };
  const submitIngestion = useCallback(async () => {
    if (!ingestionFormState.content.trim()) return;
    setIngestionSubmitting(true);
    setIngestionWarnings([]);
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
        const message =
          (payload && typeof payload.error === "string" && payload.error) || "Failed to ingest statement";
        throw new Error(message);
      }
      if (payload?.warnings?.length) {
        setIngestionWarnings(payload.warnings as string[]);
      }
      notifySuccess(
        ingestionFormState.dryRun ? "Dry run complete" : "Statement ingested",
        `${payload?.createdCount ?? 0} records processed`,
      );
      if (!ingestionFormState.dryRun) {
        await refreshIngestedData();
      }
    } catch (error) {
      console.error("Failed to ingest statement", error);
      notifyError("Failed to ingest statement", error);
    } finally {
      setIngestionSubmitting(false);
    }
  }, [ingestionFormState, notifyError, notifySuccess, refreshIngestedData]);
  const handleLogout = useCallback(async () => {
    try {
      await fetch("/api/auth/logout", { method: "POST" });
    } finally {
      window.location.href = "/login";
    }
  }, []);
  const ledgerTableEntries = useMemo(() => {
    const resolvedPrimary = currencyPreferences.primary || "INR";
    return ledgerEntries.filter((entry) => (entry.currency ?? resolvedPrimary) === displayCurrency);
  }, [currencyPreferences.primary, displayCurrency, ledgerEntries]);

  useEffect(() => {
    const stored = window.localStorage.getItem(storageKey("xp-theme"));
    const initial = stored === "light" || stored === "dark" ? stored : "dark";
    setTheme(initial);
  }, [storageKey]);

  useEffect(() => {
    document.documentElement.dataset.theme = theme;
    window.localStorage.setItem(storageKey("xp-theme"), theme);
  }, [theme, storageKey]);

  useEffect(() => {
    let ignore = false;
    const loadSession = async () => {
      try {
        const response = await fetch("/api/auth/me", { cache: "no-store" });
        if (!response.ok) {
          if (!ignore) {
            window.location.href = "/login";
          }
          return;
        }
        const payload = await response.json().catch(() => null);
        if (!payload?.user) {
          if (!ignore) {
            window.location.href = "/login";
          }
          return;
        }
        if (payload.user.isAdmin) {
          window.location.href = "/admin";
          return;
        }
        if (!payload.activeFolio) {
          window.location.href = "/login";
          return;
        }
        if (!ignore) {
          setCurrentUser({
            id: payload.user.id,
            name: payload.user.name ?? payload.user.email,
            role: payload.activeFolio.role,
            floor: "",
            contact: payload.user.email,
            folioId: payload.activeFolio.folioId,
            folioName: payload.activeFolio.folioName,
            isAdmin: Boolean(payload.user.isAdmin),
          });
        }
      } catch (error) {
        if (!ignore) {
          window.location.href = "/login";
        }
      } finally {
        if (!ignore) {
          setAuthLoading(false);
        }
      }
    };
    loadSession();
    return () => {
      ignore = true;
    };
  }, []);


  if (authLoading) {
    return (
      <main className="flex min-h-screen items-center justify-center bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 text-white">
        <p className="text-sm uppercase tracking-[0.4em] text-slate-400">Loading session…</p>
      </main>
    );
  }

  if (!currentUser) {
    return null;
  }

  const sidebarContent = (
    <div className="flex h-full flex-col gap-4">
      <div className="flex items-center gap-3 rounded-3xl border border-white/10 bg-white/5 px-4 py-3">
        <Sparkles className="h-5 w-5 text-cyan-300" />
        <div>
          <p className="text-lg font-semibold text-white">Sparrow</p>
          <p className="whitespace-nowrap text-[10px] uppercase tracking-[0.15em] text-slate-400">Personal expenses</p>
        </div>
      </div>
      <button
        type="button"
        onClick={() => setTheme(theme === "dark" ? "light" : "dark")}
        className="flex items-center justify-between rounded-3xl border border-white/20 bg-white/5 px-4 py-3 text-xs font-medium uppercase tracking-[0.3em] text-slate-200 transition hover:border-white/40"
      >
        <div className="flex items-center gap-3 text-sm normal-case tracking-normal">
          {theme === "dark" ? (
            <Sun className="h-4 w-4 text-amber-300" />
          ) : (
            <Moon className="h-4 w-4 text-indigo-500" />
          )}
          <span>{theme === "dark" ? "Light Mode" : "Dark Mode"}</span>
        </div>
        <span className="rounded-full border border-white/30 px-2 py-0.5 text-[10px]">
          {theme === "dark" ? "OFF" : "ON"}
        </span>
      </button>
      <nav className="space-y-2">
        {navItems.map((item) => (
          <button
            key={item.id}
            onClick={() => {
              setActiveSection(item.id);
              setMobileNavOpen(false);
            }}
            className={`flex w-full items-center justify-between rounded-3xl border px-4 py-3 text-left transition ${
              activeSection === item.id
                ? "border-white/50 bg-white/10 text-white"
                : "border-transparent text-slate-300 hover:border-white/20 hover:bg-white/5"
            }`}
          >
            <div className="flex items-center gap-3">
              <item.icon className="h-4 w-4" />
              <span className="text-sm font-medium">{item.label}</span>
            </div>
            <ArrowUpRight className="h-4 w-4" />
          </button>
        ))}
      </nav>
      {currentUser.isAdmin && (
        <Link
          href="/admin"
          className="mb-4 flex items-center justify-between rounded-3xl border border-white/15 bg-white/5 px-4 py-3 text-sm font-semibold text-white transition hover:border-white/40"
        >
          <span>Admin portal</span>
          <Shield className="h-4 w-4" />
        </Link>
      )}
      {currentUser && (
        <Link
          href="/settings"
          className="mt-auto rounded-3xl border border-white/10 bg-white/5 p-4 text-left text-sm text-white transition hover:border-white/30"
        >
          <div className="group flex items-center justify-between gap-3">
            <div className="flex items-center gap-3">
              <div className="flex h-10 w-10 items-center justify-center rounded-full border border-white/30 bg-white/10 text-sm font-semibold">
                {getInitials(currentUser.name)}
              </div>
              <div>
                <p className="text-[10px] uppercase tracking-[0.3em] text-slate-400">Profile</p>
                <p className="text-lg font-semibold text-white">{currentUser.name}</p>
                <p className="text-[11px] text-slate-400">
                  {currentUser.role === "OWNER" ? "Owner" : "Member"}
                </p>
              </div>
            </div>
            <button
              type="button"
              onClick={(event) => {
                event.preventDefault();
                event.stopPropagation();
                handleLogout();
              }}
              aria-label="Log out"
              title="Log out"
              className="inline-flex h-8 w-8 items-center justify-center rounded-full border border-white/20 bg-white/10 text-white opacity-0 transition hover:border-white/40 group-hover:opacity-100"
            >
              <LogOut className="h-4 w-4" />
            </button>
          </div>
        </Link>
      )}
    </div>
  );

  const uploadAttachment = async (file: File): Promise<UploadedAttachment> => {
    try {
      const formData = new FormData();
      formData.append("file", file);
      const response = await fetch("/api/attachments", { method: "POST", body: formData });
      if (!response.ok) {
        const message = await response.text().catch(() => "Failed to upload attachment");
        throw new Error(message);
      }
      const data = await response.json();
      return data.attachment as UploadedAttachment;
    } catch (error) {
      notifyError("Failed to upload attachment", error);
      throw error;
    }
  };
  const handleAttachToExpense = async (expenseId: string, file: File) => {
    try {
      const uploaded = await uploadAttachment(file);
      const response = await fetch("/api/expenses", {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ id: expenseId, attachmentKey: uploaded.url }),
      });
      const payload = await response.json().catch(() => null);
      if (!response.ok || !payload?.expense) {
        const message =
          (payload && typeof payload.error === "string" && payload.error) ||
          (await response.text().catch(() => null)) ||
          "Failed to attach file";
        throw new Error(message);
      }
      setExpenses((prev) =>
        prev.map((expense) => (expense.id === expenseId ? { ...expense, attachment: uploaded } : expense)),
      );
      notifySuccess("Attachment added", uploaded.name);
    } catch (error) {
      console.error("Failed to attach to expense", error);
      notifyError("Failed to attach to expense", error);
    }
  };
  const handleAddInvestment = async (payload: {
    date: string;
    accountId: string | null;
    amount: number;
    note?: string;
    description?: string;
    recurrence?: Recurrence;
    recurrenceEndDate?: string | null;
    recurrenceCount?: number | null;
  }) => {
    try {
      const response = await fetch("/api/investments", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });
      const data = await response.json().catch(() => null);
      const investmentList = Array.isArray(data?.investments)
        ? data.investments
        : data?.investment
          ? [data.investment]
          : [];
      if (!response.ok || !investmentList.length) {
        const message =
          (data && typeof data.error === "string" && data.error) ||
          (await response.text().catch(() => null)) ||
          "Failed to add investment";
        throw new Error(message);
      }
      const mapped = investmentList.map((entry: InvestmentEntry) => ({
        ...entry,
        recurrence: entry.recurrence ?? payload.recurrence ?? "NONE",
      }));
      mapped.sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime());
      setInvestmentEntries((prev) => [...mapped, ...prev]);
      notifySuccess(
        "Investment saved",
        `${mapped[0].description}${mapped.length > 1 ? ` · ${mapped.length} entries` : ""}`,
      );
      await Promise.all([fetchAccountBalances(), refreshInvestments()]);
    } catch (error) {
      console.error("Failed to add investment", error);
      notifyError("Failed to add investment", error);
    }
  };
  const refreshFloors = async () => {
    try {
      const response = await fetch("/api/floors", { cache: "no-store" });
      if (response.status === 404) return;
      if (!response.ok) throw new Error("Failed to refresh floors");
      const data = await response.json();
      if (Array.isArray(data.floors)) {
        setFloorBalances(data.floors);
      }
    } catch (error) {
      console.error("Failed to refresh floor balances", error);
    }
  };
  const refreshIncome = async () => {
    try {
      const response = await fetch("/api/income", { cache: "no-store" });
      if (!response.ok) throw new Error("Failed to refresh income");
      const data = await response.json();
      if (Array.isArray(data.incomes)) {
        setIncomeEntries(data.incomes);
      }
    } catch (error) {
      console.error("Failed to refresh income entries", error);
    }
  };
  const refreshInvestments = async () => {
    try {
      const response = await fetch("/api/investments", { cache: "no-store" });
      if (!response.ok) throw new Error("Failed to refresh investments");
      const data = await response.json();
      if (Array.isArray(data.investments)) {
        const normalized = data.investments.map((entry: InvestmentEntry & { isRecurring?: boolean }) => {
          const { isRecurring, ...rest } = entry;
          const recurrence = entry.recurrence ?? (isRecurring ? "MONTHLY" : "NONE");
          return { ...rest, recurrence };
        });
        setInvestmentEntries(normalized);
      }
    } catch (error) {
      console.error("Failed to refresh investment entries", error);
    }
  };
const addExpenseProps = {
  expenseCategories,
  accounts: transactionalAccounts,
  onSubmit: handleAddExpense,
};
  const openAddExpenseForm = () => setAddExpenseOpen(true);
  const closeAddExpenseForm = () => setAddExpenseOpen(false);
  const openAddIncomeForm = () => setAddIncomeOpen(true);
  const closeAddIncomeForm = () => setAddIncomeOpen(false);
  const openAddInvestmentForm = () => setAddInvestmentOpen(true);
  const closeAddInvestmentForm = () => setAddInvestmentOpen(false);
  const openAddTransferForm = () => setAddTransferOpen(true);
  const closeAddTransferForm = () => setAddTransferOpen(false);
  const openAddRemittanceForm = () => setAddRemittanceOpen(true);
  const closeAddRemittanceForm = () => setAddRemittanceOpen(false);
  const openIngestionForm = () => setIngestionOpen(true);
  const closeIngestionForm = () => setIngestionOpen(false);
  const openAddProjectForm = () => {
    setGoalEditing(null);
    setGoalModalOpen(true);
  };
  const openEditProjectForm = (goal: GoalItem) => {
    setGoalEditing(goal);
    setGoalModalOpen(true);
  };
  const closeProjectForm = () => {
    setGoalModalOpen(false);
    setGoalEditing(null);
  };

  return (
    <main className="relative min-h-screen overflow-hidden px-4 py-10 sm:px-8">
      {addExpenseOpen && (
        <AddExpenseDialog
          addExpenseProps={addExpenseProps}
          displayCurrency={displayCurrency}
          currencyOptions={allowedCurrencies}
          onCurrencyChange={setDisplayCurrency}
          onClose={closeAddExpenseForm}
        />
      )}
      {addTransferOpen && (
        <AddTransferDialog
          accounts={accountsForCurrency}
          displayCurrency={displayCurrency}
          currencyOptions={allowedCurrencies}
          onCurrencyChange={setDisplayCurrency}
          onClose={closeAddTransferForm}
          onSubmit={handleAddTransfer}
        />
      )}
      {addRemittanceOpen && (
        <AddRemittanceDialog
          accounts={accounts}
          onClose={closeAddRemittanceForm}
          onSubmit={handleAddRemittance}
        />
      )}
      {ingestionOpen && (
        <IngestionDialog
          form={ingestionFormState}
          setForm={setIngestionForm}
          currencyOptions={ingestionCurrencyOptions}
          canSubmit={canSubmitIngestion}
          submitting={ingestionSubmitting}
          warnings={ingestionWarnings}
          onSubmit={submitIngestion}
          onClose={closeIngestionForm}
        />
      )}
      {ledgerEditing && (
        <EditLedgerDialog
          entry={ledgerEditing}
          saving={ledgerSaving}
          onClose={() => {
            if (!ledgerSaving) setLedgerEditing(null);
          }}
          onSave={async (updates) => {
            setLedgerSaving(true);
            try {
              await updateLedgerEntry(ledgerEditing.id, updates);
              setLedgerEditing(null);
            } finally {
              setLedgerSaving(false);
            }
          }}
        />
      )}
      {addIncomeOpen && (
        <AddIncomeDialog
          categories={incomeCategories}
          accounts={transactionalAccounts}
          displayCurrency={displayCurrency}
          currencyOptions={allowedCurrencies}
          onCurrencyChange={setDisplayCurrency}
          onClose={closeAddIncomeForm}
          onSubmit={async (payload) => {
            await handleAddIncome(payload);
            closeAddIncomeForm();
          }}
        />
      )}
      {addInvestmentOpen && (
        <AddInvestmentDialog
          accounts={investmentAccounts}
          displayCurrency={displayCurrency}
          currencyOptions={allowedCurrencies}
          onCurrencyChange={setDisplayCurrency}
          onClose={closeAddInvestmentForm}
          onSubmit={async (payload) => {
            await handleAddInvestment(payload);
            closeAddInvestmentForm();
          }}
        />
      )}
      {profileEditOpen && currentUser && (
        <EditProfileDialog
          floors={floorOptions}
          profile={currentUser}
          onClose={() => setProfileEditOpen(false)}
          onSave={handleSaveProfile}
        />
      )}
      {goalModalOpen && (
        <GoalDialog
          key={goalEditing?.id ?? "new-project"}
          onClose={closeProjectForm}
          onSubmit={handleSaveGoal}
          goal={goalEditing}
          currencyOptions={allowedCurrencies}
          displayCurrency={displayCurrency}
        />
      )}
      <div className="mx-auto flex max-w-7xl flex-col gap-6 pb-6 lg:flex-row lg:pb-0">
        <aside
          className={`hidden w-64 flex-shrink-0 flex-col gap-4 rounded-4xl border p-5 text-sm text-slate-100 shadow-2xl backdrop-blur-2xl lg:flex lg:sticky lg:top-6 lg:h-[calc(100vh-3rem)] lg:self-start lg:overflow-y-auto ${
            theme === "light"
              ? "border-slate-200/70 bg-[linear-gradient(160deg,rgba(255,226,241,0.96),rgba(214,236,255,0.88))] shadow-slate-200/60"
              : "border-white/10 bg-white/5 shadow-slate-900/20"
          }`}
        >
          {sidebarContent}
        </aside>

        {mobileNavOpen && (
          <div
            className="fixed inset-0 z-40 bg-black/50 backdrop-blur-sm lg:hidden"
            onClick={() => setMobileNavOpen(false)}
          />
        )}
        <div
          className={`fixed inset-y-0 left-0 z-50 flex w-72 flex-col gap-4 rounded-r-4xl border p-5 text-sm text-slate-100 shadow-2xl backdrop-blur-2xl transition-transform duration-300 lg:hidden ${
            theme === "light"
              ? "border-slate-200/70 bg-[linear-gradient(160deg,rgba(255,226,241,0.97),rgba(214,236,255,0.9))] shadow-slate-200/60"
              : "border-white/10 bg-white/5 shadow-slate-900/20"
          } ${mobileNavOpen ? "translate-x-0" : "-translate-x-full"}`}
        >
          {sidebarContent}
        </div>

        <section className="flex-1 space-y-4 lg:max-h-[calc(100vh-3rem)] lg:overflow-y-auto lg:pr-3">
          <div className="mb-4 flex items-center justify-between lg:hidden">
            <button
              type="button"
              onClick={() => setMobileNavOpen(true)}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white"
            >
              <Menu className="h-4 w-4" /> Menu
            </button>
            <button
              type="button"
              onClick={() => setTheme(theme === "dark" ? "light" : "dark")}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-2 text-sm font-medium text-white"
            >
              {theme === "dark" ? <Sun className="h-4 w-4" /> : <Moon className="h-4 w-4" />}
              {theme === "dark" ? "Light" : "Dark"}
            </button>
          </div>
          {activeSection === "dashboard" && (
            <DashboardSection
              monthlyAverage={monthlyAverage}
              monthlyIncomeTotal={monthlyIncomeTotal}
              monthlyExpenseTotal={monthlyExpenseTotal}
              netBalance={netBalance}
              upcomingImpact30={upcomingImpact30}
              monthToDateRemaining={monthToDateRemaining}
              budgetCap={budgetCap}
              displayCurrency={displayCurrency}
              displayTheme={theme}
              currencyOptions={allowedCurrencies}
              onCurrencyChange={setDisplayCurrency}
              accounts={accounts}
              currencyPreferences={currencyPreferences}
              ledgerEntries={ledgerEntries}
              expensesForCurrency={expensesForCurrency}
              incomesForCurrency={incomesForCurrency}
              investmentsForCurrency={investmentsForCurrency}
              monthlyTrend={monthlyTrend}
              categoryBreakdown={categoryBreakdown}
              recentExpenses={recentExpensesList}
              projectsData={goalsForCurrency}
              vendorPaymentRecords={vendorPaymentsForCurrency}
              allVendorPayments={vendorPaymentRecords}
              onAddExpenseClick={openAddExpenseForm}
              onAddIncomeClick={openAddIncomeForm}
              onAddInvestmentClick={openAddInvestmentForm}
              onAddTransferClick={openAddTransferForm}
              onAddRemittanceClick={openAddRemittanceForm}
              onAddIngestionClick={openIngestionForm}
              smartInsights={smartInsights}
              insightsGeneratedAt={insightsGeneratedAt}
              llmInsights={llmInsights}
              llmInsightsStatus={llmInsightsStatus}
              llmInsightsError={llmInsightsError}
              llmInsightsWarnings={llmInsightsWarnings}
              llmInsightsGeneratedAt={llmInsightsGeneratedAt}
              onFetchLlmInsights={fetchLlmInsights}
              onOpenMoneyflow={() => setActiveSection("moneyflow")}
              storageKey={storageKey}
            />
          )}
          {activeSection === "income" && (
            <IncomeSection
              incomes={incomesForCurrency}
              accounts={accountsForCurrency}
              categories={incomeCategories}
              defaultCurrency={displayCurrency}
              displayCurrency={displayCurrency}
              currencyOptions={allowedCurrencies}
              onCurrencyChange={setDisplayCurrency}
              onAddIncomeClick={openAddIncomeForm}
              onRefresh={refreshIncome}
              onToggleRecurring={toggleIncomeRecurring}
              openAddTransferForm={openAddTransferForm}
              openAddRemittanceForm={openAddRemittanceForm}
            />
          )}
          {activeSection === "investments" && (
            <InvestmentSection
              accounts={accountsForCurrency}
              goals={goalsForCurrency}
              investmentEntries={investmentsForCurrency}
              displayCurrency={displayCurrency}
              displayTheme={theme}
              currencyOptions={allowedCurrencies}
              onCurrencyChange={setDisplayCurrency}
              onAddInvestmentClick={openAddInvestmentForm}
              onToggleRecurring={toggleInvestmentRecurring}
            />
          )}
          {activeSection === "expenses" && (
            <ExpensesSection
              expenses={sortedExpenses}
              expenseCategories={expenseCategories}
              displayCurrency={displayCurrency}
              displayTheme={theme}
              currencyOptions={allowedCurrencies}
              onCurrencyChange={setDisplayCurrency}
              onAddExpenseClick={openAddExpenseForm}
              onAttach={(expenseId, file) => handleAttachToExpense(expenseId, file)}
              onToggleRecurring={toggleExpenseRecurring}
            />
          )}
          {activeSection === "ledger" && (
            <LedgerSection
              entries={ledgerTableEntries}
              onAddExpenseClick={openAddExpenseForm}
              onAddIncomeClick={openAddIncomeForm}
              onAddInvestmentClick={openAddInvestmentForm}
              onAddTransferClick={openAddTransferForm}
              onAddRemittanceClick={openAddRemittanceForm}
              onAddIngestionClick={openIngestionForm}
              onEditEntry={setLedgerEditing}
              onDeleteEntry={handleDeleteLedgerEntry}
              currencyOptions={allowedCurrencies}
              displayCurrency={displayCurrency}
              onCurrencyChange={setDisplayCurrency}
            />
          )}
          {activeSection === "moneyflow" && (
            <MoneyflowSection
              entries={ledgerTableEntries}
              displayCurrency={displayCurrency}
              selectedMonth={moneyflowMonth}
              onMonthChange={setMoneyflowMonth}
              currencyOptions={allowedCurrencies}
              onCurrencyChange={setDisplayCurrency}
              storageKey={storageKey}
            />
          )}
          {activeSection === "goals" && (
            <GoalsSection
              goals={goalsForCurrency}
              onAddGoalClick={openAddProjectForm}
              onEditProject={openEditProjectForm}
              currencyOptions={allowedCurrencies}
              displayCurrency={displayCurrency}
              onCurrencyChange={setDisplayCurrency}
            />
          )}
        </section>
      </div>
    </main>
  );
}

function DashboardSection({
  monthlyAverage,
  monthlyIncomeTotal,
  monthlyExpenseTotal,
  netBalance,
  upcomingImpact30,
  monthToDateRemaining,
  budgetCap,
  displayCurrency,
  displayTheme,
  currencyOptions,
  onCurrencyChange,
  accounts,
  currencyPreferences,
  ledgerEntries,
  expensesForCurrency,
  incomesForCurrency,
  investmentsForCurrency,
  monthlyTrend,
  categoryBreakdown,
  recentExpenses,
  projectsData,
  vendorPaymentRecords,
  allVendorPayments,
  onAddExpenseClick,
  onAddIncomeClick,
  onAddInvestmentClick,
  onAddTransferClick,
  onAddRemittanceClick,
  onAddIngestionClick,
  smartInsights,
  insightsGeneratedAt,
  llmInsights,
  llmInsightsStatus,
  llmInsightsError,
  llmInsightsWarnings,
  llmInsightsGeneratedAt,
  onFetchLlmInsights,
  onOpenMoneyflow,
  storageKey,
}: {
  monthlyAverage: number;
  monthlyIncomeTotal: number;
  monthlyExpenseTotal: number;
  netBalance: number;
  upcomingImpact30: number;
  monthToDateRemaining: number;
  budgetCap: number;
  displayCurrency: string;
  displayTheme: "dark" | "light";
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  accounts: AccountItem[];
  currencyPreferences: { primary: string; secondary: string | null };
  ledgerEntries: LedgerTableRow[];
  expensesForCurrency: ExpenseEntry[];
  incomesForCurrency: IncomeEntry[];
  investmentsForCurrency: InvestmentEntry[];
  monthlyTrend: MonthlyTrendRow[];
  categoryBreakdown: Record<string, number>;
  recentExpenses: ExpenseEntry[];
  projectsData: GoalItem[];
  vendorPaymentRecords: VendorPaymentRecord[];
  allVendorPayments: VendorPaymentRecord[];
  onAddExpenseClick: () => void;
  onAddIncomeClick: () => void;
  onAddInvestmentClick: () => void;
  onAddTransferClick: () => void;
  onAddRemittanceClick: () => void;
  onAddIngestionClick: () => void;
  smartInsights: SmartInsight[];
  insightsGeneratedAt: Date | null;
  llmInsights: LlmInsight[];
  llmInsightsStatus: "idle" | "loading" | "ready" | "error";
  llmInsightsError: string | null;
  llmInsightsWarnings: string[];
  llmInsightsGeneratedAt: Date | null;
  onFetchLlmInsights: () => void;
  onOpenMoneyflow: () => void;
  storageKey: (key: string) => string;
}) {
  const resolveStorageKey = useCallback(
    (key: string) => (typeof storageKey === "function" ? storageKey(key) : `sparrow:${key}`),
    [storageKey],
  );
  const [chartTheme, setChartTheme] = useState({
    text: "rgba(246, 251, 255, 0.95)",
    textMuted: "rgba(181, 198, 255, 0.75)",
    primary: "rgba(56, 189, 248, 0.95)",
    secondary: "rgba(52, 211, 153, 0.95)",
    accent: "rgba(248, 113, 113, 0.95)",
    rose: "rgba(236, 72, 153, 0.9)",
    amber: "rgba(251, 191, 36, 0.9)",
    indigo: "rgba(129, 140, 248, 0.9)",
    grid: "rgba(148, 163, 184, 0.2)",
    surface: "rgba(255, 255, 255, 0.08)",
    tooltipBg: "rgba(6, 12, 31, 0.92)",
    tooltipText: "rgba(248, 250, 252, 0.95)",
  });
  useEffect(() => {
    const styles = getComputedStyle(document.documentElement);
    const readVar = (name: string, fallback: string) => {
      const value = styles.getPropertyValue(name).trim();
      return value || fallback;
    };
    setChartTheme({
      text: readVar("--chart-text", chartTheme.text),
      textMuted: readVar("--chart-text-muted", chartTheme.textMuted),
      primary: readVar("--chart-primary", chartTheme.primary),
      secondary: readVar("--chart-secondary", chartTheme.secondary),
      accent: readVar("--chart-accent", chartTheme.accent),
      rose: readVar("--chart-rose", chartTheme.rose),
      amber: readVar("--chart-amber", chartTheme.amber),
      indigo: readVar("--chart-indigo", chartTheme.indigo),
      grid: readVar("--chart-grid", chartTheme.grid),
      surface: readVar("--chart-surface", chartTheme.surface),
      tooltipBg: readVar("--chart-tooltip-bg", chartTheme.tooltipBg),
      tooltipText: readVar("--chart-tooltip-text", chartTheme.tooltipText),
    });
  }, [displayTheme]);
  const formatDisplay = useCallback((value: number) => formatCurrency(value, displayCurrency), [displayCurrency]);
  const yearlyProjection = monthlyAverage * 12;
  const weeklyRunRate = monthlyAverage / 4.33;
  const [trendRange, setTrendRange] = useState<"3m" | "6m">("6m");
  const [comparisonRange, setComparisonRange] = useState<"6m" | "12m" | "ytd">("6m");
  const [categoryFilter, setCategoryFilter] = useState<"all" | "top3">("all");
  const [selectedMonth, setSelectedMonth] = useState<string | null>(null);
  const [selectedCategory, setSelectedCategory] = useState<string | null>(null);
  const [transactionsFilter, setTransactionsFilter] = useState<"all" | LedgerTableRow["kind"]>("all");
  const [goalsProgressFilter, setGoalsProgressFilter] = useState<"recent" | "due" | "funded">("recent");
  const [investmentMixFilter, setInvestmentMixFilter] = useState<"all" | "one_time" | "recurring">("all");
  const [investmentMixMonthIndex, setInvestmentMixMonthIndex] = useState(() => {
    const keys = buildMonthKeys("6m");
    return Math.max(0, keys.length - 1);
  });
  const [calendarMonthIndex, setCalendarMonthIndex] = useState(() => {
    const keys = buildMonthKeys("6m");
    return Math.max(0, keys.length - 1);
  });
  const [treemapMonthIndex, setTreemapMonthIndex] = useState(() => {
    const keys = buildMonthKeys("6m");
    return Math.max(0, keys.length - 1);
  });
  const [cashflowMonthIndex, setCashflowMonthIndex] = useState(() => {
    const keys = buildMonthKeys("6m");
    return Math.max(0, keys.length - 1);
  });
  const [weekOffset, setWeekOffset] = useState(0);
  const [dockOpen, setDockOpen] = useState(false);
  const [showWidgetSettings, setShowWidgetSettings] = useState(false);
  const [widgetVisibility, setWidgetVisibility] = useState<Record<DashboardWidgetId, boolean>>(
    DEFAULT_DASHBOARD_VISIBILITY,
  );
  useEffect(() => {
    const stored = window.localStorage.getItem(resolveStorageKey("dashboard-widget-visibility"));
    if (!stored) return;
    try {
      const parsed = JSON.parse(stored) as Record<string, boolean>;
      setWidgetVisibility((prev) => ({
        ...prev,
        ...Object.fromEntries(
          DASHBOARD_WIDGETS.map((widget) => [
            widget.id,
            typeof parsed[widget.id] === "boolean" ? parsed[widget.id] : prev[widget.id],
          ]),
        ),
      }));
    } catch {
      // Ignore malformed storage.
    }
  }, [resolveStorageKey]);
  useEffect(() => {
    window.localStorage.setItem(resolveStorageKey("dashboard-widget-visibility"), JSON.stringify(widgetVisibility));
  }, [resolveStorageKey, widgetVisibility]);
  const toggleWidgetVisibility = useCallback((id: DashboardWidgetId) => {
    if (DASHBOARD_WIDGET_LOCKED.has(id)) return;
    setWidgetVisibility((prev) => ({ ...prev, [id]: !prev[id] }));
  }, []);
  const handleShowAllWidgets = useCallback(() => {
    setWidgetVisibility((prev) => {
      const next = { ...prev };
      DASHBOARD_WIDGETS.forEach((widget) => {
        next[widget.id] = true;
      });
      return next;
    });
  }, []);
  const handleHideAllWidgets = useCallback(() => {
    setWidgetVisibility((prev) => {
      const next = { ...prev };
      DASHBOARD_WIDGETS.forEach((widget) => {
        next[widget.id] = DASHBOARD_WIDGET_LOCKED.has(widget.id) ? true : false;
      });
      return next;
    });
  }, []);
  const isWidgetVisible = useCallback(
    (id: DashboardWidgetId) => widgetVisibility[id],
    [widgetVisibility],
  );
  const filteredTrend = monthlyTrend.slice(-(trendRange === "3m" ? 3 : 6));
  const categoryEntries = Object.entries(categoryBreakdown).sort((a, b) => b[1] - a[1]);
  const displayedCategories =
    categoryFilter === "top3" ? categoryEntries.slice(0, 3) : categoryEntries;
  const selectedMonthLabel = useMemo(() => {
    if (!selectedMonth) return null;
    return monthlyTrend.find((trend) => trend.id === selectedMonth)?.label ?? null;
  }, [monthlyTrend, selectedMonth]);
  const incomeTrend = useMemo(
    () => groupAmountsByMonth(incomesForCurrency, (income) => income.receivedDate, (income) => income.amount),
    [incomesForCurrency],
  );
  const comparisonMonths = useMemo(
    () => buildMonthKeys(comparisonRange),
    [comparisonRange],
  );
  const comparisonLabels = useMemo(
    () =>
      comparisonMonths.map((key) =>
        formatMonthLabel(new Date(monthKeyToTimestamp(key)).toISOString()),
      ),
    [comparisonMonths],
  );
  const cashflowMonths = useMemo(() => buildMonthKeys("6m"), []);
  const cashflowMonthKey = cashflowMonths[cashflowMonthIndex] ?? cashflowMonths[cashflowMonths.length - 1];
  const cashflowMonthLabel = useMemo(() => {
    if (!cashflowMonthKey) return "—";
    return formatMonthLabel(new Date(monthKeyToTimestamp(cashflowMonthKey)).toISOString());
  }, [cashflowMonthKey]);
  const cashflowMonthToken = useMemo(() => {
    if (!cashflowMonthKey) return "";
    const [yearPart, monthPart] = cashflowMonthKey.split("-");
    const monthValue = String(Number(monthPart) + 1).padStart(2, "0");
    return `${yearPart}-${monthValue}`;
  }, [cashflowMonthKey]);
  const investmentMixMonths = useMemo(() => buildMonthKeys("6m"), []);
  const investmentMixMonthKey =
    investmentMixMonths[investmentMixMonthIndex] ?? investmentMixMonths[investmentMixMonths.length - 1];
  const investmentMixMonthLabel = useMemo(() => {
    if (!investmentMixMonthKey) return "—";
    return formatMonthLabel(new Date(monthKeyToTimestamp(investmentMixMonthKey)).toISOString());
  }, [investmentMixMonthKey]);
  const investmentMixMonthToken = useMemo(() => {
    if (!investmentMixMonthKey) return "";
    const [yearPart, monthPart] = investmentMixMonthKey.split("-");
    const monthValue = String(Number(monthPart) + 1).padStart(2, "0");
    return `${yearPart}-${monthValue}`;
  }, [investmentMixMonthKey]);
  const calendarMonths = useMemo(() => buildMonthKeys("6m"), []);
  const calendarMonthKey =
    calendarMonths[calendarMonthIndex] ?? calendarMonths[calendarMonths.length - 1];
  const calendarMonthLabel = useMemo(() => {
    if (!calendarMonthKey) return "—";
    return formatMonthLabel(new Date(monthKeyToTimestamp(calendarMonthKey)).toISOString());
  }, [calendarMonthKey]);
  const calendarRange = useMemo(() => {
    if (!calendarMonthKey) return null;
    const [yearPart, monthPart] = calendarMonthKey.split("-");
    const year = Number(yearPart);
    const month = Number(monthPart);
    const start = new Date(Date.UTC(year, month, 1));
    const end = new Date(start);
    end.setUTCDate(end.getUTCDate() + 89);
    return {
      start,
      end,
      startKey: start.toISOString().slice(0, 10),
      endKey: end.toISOString().slice(0, 10),
    };
  }, [calendarMonthKey]);
  const calendarRangeLabel = useMemo(() => {
    if (!calendarRange) return "—";
    const startLabel = calendarRange.start.toLocaleDateString("en-IN", { month: "short", day: "numeric" });
    const endLabel = calendarRange.end.toLocaleDateString("en-IN", { month: "short", day: "numeric" });
    return `${startLabel} – ${endLabel}`;
  }, [calendarRange]);
  const treemapMonths = useMemo(() => buildMonthKeys("6m"), []);
  const treemapMonthKey = treemapMonths[treemapMonthIndex] ?? treemapMonths[treemapMonths.length - 1];
  const treemapMonthLabel = useMemo(() => {
    if (!treemapMonthKey) return "—";
    return formatMonthLabel(new Date(monthKeyToTimestamp(treemapMonthKey)).toISOString());
  }, [treemapMonthKey]);
  const treemapMonthToken = useMemo(() => {
    if (!treemapMonthKey) return "";
    const [yearPart, monthPart] = treemapMonthKey.split("-");
    const monthValue = String(Number(monthPart) + 1).padStart(2, "0");
    return `${yearPart}-${monthValue}`;
  }, [treemapMonthKey]);
  const budgetTrendMonths = useMemo(() => buildMonthKeys("6m"), []);
  const budgetTrendLabels = useMemo(
    () => budgetTrendMonths.map((key) => formatMonthLabel(new Date(monthKeyToTimestamp(key)).toISOString())),
    [budgetTrendMonths],
  );
  const budgetTrendSpent = useMemo(() => {
    const map = new Map(monthlyTrend.map((row) => [row.id, row.total]));
    return budgetTrendMonths.map((key) => map.get(key) ?? 0);
  }, [budgetTrendMonths, monthlyTrend]);
  const budgetTrendCap = useMemo(() => budgetTrendMonths.map(() => budgetCap), [budgetCap, budgetTrendMonths]);
  const latestBudgetSpend = budgetTrendSpent[budgetTrendSpent.length - 1] ?? monthlyExpenseTotal;
  const cashflowIncome = useMemo(
    () =>
      incomesForCurrency
        .filter((income) => income.receivedDate.startsWith(cashflowMonthToken))
        .reduce((sum, income) => sum + income.amount, 0),
    [cashflowMonthToken, incomesForCurrency],
  );
  const cashflowExpense = useMemo(
    () =>
      expensesForCurrency
        .filter((expense) => expense.date.startsWith(cashflowMonthToken))
        .reduce((sum, expense) => sum + expense.amount, 0),
    [cashflowMonthToken, expensesForCurrency],
  );
  const cashflowInvested = useMemo(
    () =>
      investmentsForCurrency
        .filter((entry) => entry.date.startsWith(cashflowMonthToken))
        .reduce((sum, entry) => sum + entry.amount, 0),
    [cashflowMonthToken, investmentsForCurrency],
  );
  const cashflowNet = cashflowIncome - cashflowExpense - cashflowInvested;
  const comparisonExpenseSeries = useMemo(() => {
    const map = new Map(monthlyTrend.map((row) => [row.id, row.total]));
    return comparisonMonths.map((key) => map.get(key) ?? 0);
  }, [comparisonMonths, monthlyTrend]);
  const comparisonIncomeSeries = useMemo(() => {
    const map = new Map(incomeTrend.map((row) => [row.id, row.total]));
    return comparisonMonths.map((key) => map.get(key) ?? 0);
  }, [comparisonMonths, incomeTrend]);
  const liabilitiesDue = useMemo(
    () => vendorPaymentRecords.filter((payment) => payment.status === "DUE").reduce((sum, payment) => sum + payment.amount, 0),
    [vendorPaymentRecords],
  );
  const netWorth = netBalance - liabilitiesDue;
  const netCashflow = monthlyIncomeTotal - monthlyExpenseTotal;
  const runwayBase = monthlyAverage > 0 ? monthlyAverage : monthlyExpenseTotal;
  const cashRunwayMonths = runwayBase > 0 ? Math.max(0, netBalance / runwayBase) : null;
  const currentMonthKey = new Date().toISOString().slice(0, 7);
  const monthToDateInvested = useMemo(
    () =>
      investmentsForCurrency
        .filter((entry) => entry.date.startsWith(currentMonthKey))
        .reduce((sum, entry) => sum + entry.amount, 0),
    [currentMonthKey, investmentsForCurrency],
  );
  const investmentMix = useMemo(() => {
    const filtered = investmentsForCurrency.filter((entry) => {
      if (!entry.date.startsWith(investmentMixMonthToken)) return false;
      if (investmentMixFilter === "recurring") return entry.recurrence && entry.recurrence !== "NONE";
      if (investmentMixFilter === "one_time") return !entry.recurrence || entry.recurrence === "NONE";
      return true;
    });
    const totals = new Map<string, number>();
    filtered.forEach((entry) => {
      const key = entry.accountName ?? "Unassigned";
      totals.set(key, (totals.get(key) ?? 0) + entry.amount);
    });
    return Array.from(totals.entries())
      .map(([name, value]) => ({ name, value }))
      .sort((a, b) => b.value - a.value)
      .slice(0, 6);
  }, [investmentMixFilter, investmentMixMonthToken, investmentsForCurrency]);
  const baseWeekStart = useMemo(() => {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const day = today.getDay();
    const daysSinceSunday = day === 0 ? 7 : day;
    const lastSunday = new Date(today);
    lastSunday.setDate(today.getDate() - daysSinceSunday);
    const lastMonday = new Date(lastSunday);
    lastMonday.setDate(lastSunday.getDate() - 6);
    return lastMonday;
  }, []);
  const weekStart = useMemo(() => {
    const start = new Date(baseWeekStart);
    start.setDate(start.getDate() - weekOffset * 7);
    start.setHours(0, 0, 0, 0);
    return start;
  }, [baseWeekStart, weekOffset]);
  const weekEnd = useMemo(() => {
    const end = new Date(weekStart);
    end.setDate(end.getDate() + 7);
    return end;
  }, [weekStart]);
  const weekRangeLabel = useMemo(() => {
    const startLabel = weekStart.toLocaleDateString("en-IN", { month: "short", day: "numeric" });
    const endLabel = new Date(weekEnd.getTime() - 1).toLocaleDateString("en-IN", { month: "short", day: "numeric" });
    return `${startLabel} - ${endLabel}`;
  }, [weekEnd, weekStart]);
  const weeklySpend = useMemo(() => {
    const buckets = Array.from({ length: 7 }, () => 0);
    expensesForCurrency.forEach((expense) => {
      const date = new Date(expense.date);
      if (Number.isNaN(date.getTime()) || date < weekStart || date >= weekEnd) return;
      const day = (date.getDay() + 6) % 7;
      buckets[day] += expense.amount;
    });
    return buckets;
  }, [expensesForCurrency, weekEnd, weekStart]);
  const expenseCalendarData = useMemo(() => {
    if (!calendarRange) return [];
    const totals = new Map<string, number>();
    expensesForCurrency.forEach((expense) => {
      const date = new Date(expense.date);
      if (Number.isNaN(date.getTime())) return;
      if (date < calendarRange.start || date > calendarRange.end) return;
      const key = new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()))
        .toISOString()
        .slice(0, 10);
      totals.set(key, (totals.get(key) ?? 0) + expense.amount);
    });
    return Array.from(totals.entries()).map(([date, value]) => [date, value]);
  }, [calendarRange, expensesForCurrency]);
  const categorySpike = useMemo(() => {
    const now = new Date();
    const currentKey = now.toISOString().slice(0, 7);
    const prevDate = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - 1, 1));
    const prevKey = prevDate.toISOString().slice(0, 7);
    const current = new Map<string, number>();
    const previous = new Map<string, number>();
    expensesForCurrency.forEach((expense) => {
      if (expense.date.startsWith(currentKey)) {
        current.set(expense.category, (current.get(expense.category) ?? 0) + expense.amount);
      } else if (expense.date.startsWith(prevKey)) {
        previous.set(expense.category, (previous.get(expense.category) ?? 0) + expense.amount);
      }
    });
    let best: { category: string; delta: number; prev: number; current: number } | null = null;
    const categories = new Set<string>([...current.keys(), ...previous.keys()]);
    categories.forEach((category) => {
      const cur = current.get(category) ?? 0;
      const prev = previous.get(category) ?? 0;
      const delta = cur - prev;
      if (!best || delta > best.delta) {
        best = { category, delta, prev, current: cur };
      }
    });
    if (!best || best.delta <= 0) return null;
    const pct = best.prev > 0 ? (best.delta / best.prev) * 100 : null;
    return { ...best, pct };
  }, [expensesForCurrency]);
  const goalsProgress = useMemo(() => {
    const candidates = projectsData;
    const sorted = [...candidates].sort((a, b) => {
      if (goalsProgressFilter === "due") {
        const aDate = new Date(a.targetDate ?? "2999-12-31").getTime();
        const bDate = new Date(b.targetDate ?? "2999-12-31").getTime();
        return aDate - bDate;
      }
      if (goalsProgressFilter === "funded") {
        const aRatio = a.targetAmount > 0 ? a.currentAmount / a.targetAmount : 0;
        const bRatio = b.targetAmount > 0 ? b.currentAmount / b.targetAmount : 0;
        return bRatio - aRatio;
      }
      const aDate = new Date(a.startDate ?? a.targetDate ?? "1970-01-01").getTime();
      const bDate = new Date(b.startDate ?? b.targetDate ?? "1970-01-01").getTime();
      return bDate - aDate;
    });
    return sorted.slice(0, 3);
  }, [projectsData, goalsProgressFilter]);
  const displayedInsights = llmInsights.length ? llmInsights : smartInsights;
  const displayedInsightsGeneratedAt = llmInsightsGeneratedAt ?? insightsGeneratedAt;
  const netWorthByCurrency = useMemo(() => {
    const currencySet = [currencyPreferences.primary];
    if (currencyPreferences.secondary && currencyPreferences.secondary !== currencyPreferences.primary) {
      currencySet.push(currencyPreferences.secondary);
    }
    const balances = new Map<string, number>();
    accounts.forEach((account) => {
      const value = account.balance?.available ?? 0;
      balances.set(account.currency, (balances.get(account.currency) ?? 0) + value);
    });
    const liabilities = new Map<string, number>();
    allVendorPayments
      .filter((payment) => payment.status === "DUE")
      .forEach((payment) => {
        const currency = payment.accountCurrency ?? currencyPreferences.primary;
        liabilities.set(currency, (liabilities.get(currency) ?? 0) + payment.amount);
      });
    return currencySet.map((currency) => {
      const cash = balances.get(currency) ?? 0;
      const due = liabilities.get(currency) ?? 0;
      return { currency, cash, due, net: cash - due };
    });
  }, [accounts, allVendorPayments, currencyPreferences]);
  const netWorthTrends = useMemo(() => {
    const months = buildMonthKeys("6m");
    const monthLabels = months.map((key) => formatMonthLabel(new Date(monthKeyToTimestamp(key)).toISOString()));
    return netWorthByCurrency.map((entry) => {
      const flowMap = new Map<string, number>();
      ledgerEntries
        .filter((row) => row.currency === entry.currency && row.kind !== "TRANSFER")
        .forEach((row) => {
          const date = row.dateValue;
          const key = `${date.getUTCFullYear()}-${date.getUTCMonth()}`;
          const delta =
            row.kind === "INCOME"
              ? row.amount
              : row.kind === "EXPENSE" || row.kind === "INVESTMENT"
                ? -row.amount
                : 0;
          flowMap.set(key, (flowMap.get(key) ?? 0) + delta);
        });

      const values: number[] = [];
      const lastIndex = months.length - 1;
      values[lastIndex] = entry.net;
      for (let i = lastIndex - 1; i >= 0; i -= 1) {
        const nextKey = months[i + 1];
        const delta = flowMap.get(nextKey) ?? 0;
        values[i] = values[i + 1] - delta;
      }

      const prev = values.length > 1 ? values[values.length - 2] : entry.net;
      const change = entry.net - prev;
      const changePct = prev === 0 ? 0 : (change / Math.abs(prev)) * 100;
      return {
        currency: entry.currency,
        values,
        labels: monthLabels,
        change,
        changePct,
      };
    });
  }, [ledgerEntries, netWorthByCurrency]);
  const savingsRate = monthlyIncomeTotal > 0 ? (monthlyIncomeTotal - monthlyExpenseTotal) / monthlyIncomeTotal : 0;
  const forecastSpend = useMemo(() => {
    const now = new Date();
    const day = Math.max(1, now.getDate());
    const daysInMonth = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
    return (monthlyExpenseTotal / day) * daysInMonth;
  }, [monthlyExpenseTotal]);
  const forecastVariance = budgetCap - forecastSpend;
  const transactionCategories: Array<"all" | LedgerTableRow["kind"]> = [
    "all",
    "INCOME",
    "EXPENSE",
    "INVESTMENT",
    "TRANSFER",
  ];
  const filteredTransactions = ledgerEntries
    .filter((entry) => entry.currency === displayCurrency)
    .filter((entry) => {
      if (transactionsFilter !== "all" && entry.kind !== transactionsFilter) return false;
      if (selectedCategory && entry.category !== selectedCategory) return false;
      if (selectedMonth) {
        const monthKey = `${entry.dateValue.getUTCFullYear()}-${entry.dateValue.getUTCMonth()}`;
        if (monthKey !== selectedMonth) return false;
      }
      return true;
    })
    .sort((a, b) => b.dateValue.getTime() - a.dateValue.getTime());

  const chartPalette = useMemo(
    () => [
      chartTheme.primary,
      chartTheme.secondary,
      chartTheme.accent,
      chartTheme.rose,
      chartTheme.amber,
      chartTheme.indigo,
    ],
    [chartTheme],
  );
  const displayedCategoryRows = useMemo(
    () =>
      displayedCategories.map(([category, amount], index) => ({
        category,
        amount,
        color: chartPalette[index % chartPalette.length],
      })),
    [chartPalette, displayedCategories],
  );
  const formatAxisValue = useCallback(
    (value: number) => formatDisplay(value).replace(/\.00$/, ""),
    [formatDisplay],
  );
  const cashflowBridgeOption = useMemo<EChartsOption>(() => {
    const values = [cashflowIncome, -cashflowExpense, -cashflowInvested, cashflowNet];
    const colors = [
      chartTheme.secondary,
      chartTheme.accent,
      chartTheme.rose,
      "rgba(167, 139, 250, 0.95)",
    ];
    return {
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      grid: { left: 8, right: 8, top: 24, bottom: 8, containLabel: true },
      tooltip: {
        trigger: "axis",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const point = Array.isArray(params) ? params[0] : params;
          const label = point?.name ?? "";
          const value = typeof point?.value === "number" ? point.value : 0;
          return `${label}<br/>${formatDisplay(value)}`;
        },
      },
      xAxis: {
        type: "category",
        data: ["Income", "Expenses", "Investments", "Net"],
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisTick: { show: false },
        axisLabel: { color: chartTheme.text, fontSize: 11 },
      },
      yAxis: {
        type: "value",
        axisLabel: {
          color: chartTheme.text,
          formatter: (value: number) => formatAxisValue(value),
        },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          type: "bar",
          data: values.map((value, index) => ({
            value,
            itemStyle: {
              color: colors[index],
              borderRadius: value >= 0 ? [8, 8, 0, 0] : [0, 0, 8, 8],
            },
            label: {
              show: true,
              position: value >= 0 ? "top" : "bottom",
              color: chartTheme.textMuted,
              fontSize: 10,
              formatter: () => (value >= 0 ? "+" : "") + formatAxisValue(value),
            },
          })),
          barWidth: "48%",
        },
      ],
    };
  }, [
    chartTheme,
    formatAxisValue,
    formatDisplay,
    cashflowExpense,
    cashflowIncome,
    cashflowInvested,
    cashflowNet,
  ]);
  const investmentMixOption = useMemo<EChartsOption>(() => {
    return {
      color: chartPalette,
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      tooltip: {
        trigger: "item",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const value = typeof params?.value === "number" ? params.value : 0;
          return `${params?.name ?? ""}<br/>${formatDisplay(value)}`;
        },
      },
      legend: {
        bottom: 0,
        textStyle: { color: chartTheme.textMuted, fontSize: 11 },
      },
      series: [
        {
          type: "pie",
          radius: ["45%", "70%"],
          center: ["50%", "45%"],
          data: investmentMix,
          label: { show: false },
          labelLine: { show: false },
        },
      ],
    };
  }, [investmentMix, chartPalette, chartTheme, formatDisplay]);
  const budgetVsExpenseOption = useMemo<EChartsOption>(() => {
    const budgetColor = "rgba(125, 211, 252, 0.85)";
    const spentColor = "rgba(253, 164, 175, 0.85)";
    return {
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      grid: { left: 8, right: 8, top: 16, bottom: 20, containLabel: true },
      tooltip: {
        trigger: "axis",
        axisPointer: { type: "line" },
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          if (!Array.isArray(params)) return "";
          const label = params[0]?.name ?? "";
          const lines = params.map((point) => {
            const value = typeof point?.value === "number" ? point.value : 0;
            return `${point.seriesName}: ${formatDisplay(value)}`;
          });
          return `${label}<br/>${lines.join("<br/>")}`;
        },
      },
      xAxis: {
        type: "category",
        data: budgetTrendLabels,
        axisLabel: { color: chartTheme.text, fontSize: 11 },
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisTick: { show: false },
      },
      yAxis: {
        type: "value",
        axisLabel: { color: chartTheme.text, formatter: formatAxisValue },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          name: "Budget",
          type: "bar",
          barWidth: "28%",
          itemStyle: { color: budgetColor, borderRadius: [6, 6, 0, 0] },
          data: budgetTrendCap,
        },
        {
          name: "Spent",
          type: "bar",
          barWidth: "28%",
          itemStyle: { color: spentColor, borderRadius: [6, 6, 0, 0] },
          data: budgetTrendSpent,
        },
      ],
    };
  }, [budgetCap, budgetTrendCap, budgetTrendLabels, budgetTrendSpent, chartTheme, formatAxisValue, formatDisplay]);
  const weeklySpendOption = useMemo<EChartsOption>(() => {
    const labels = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
    return {
      color: ["rgba(216, 180, 254, 0.95)"],
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      grid: { left: 8, right: 8, top: 16, bottom: 8, containLabel: true },
      tooltip: {
        trigger: "axis",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const point = Array.isArray(params) ? params[0] : params;
          const label = point?.name ?? "";
          const value = typeof point?.value === "number" ? point.value : 0;
          return `${label}<br/>${formatDisplay(value)}`;
        },
      },
      xAxis: {
        type: "category",
        data: labels,
        axisLabel: { color: chartTheme.text },
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisTick: { show: false },
      },
      yAxis: {
        type: "value",
        axisLabel: { color: chartTheme.text, formatter: formatAxisValue },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          type: "bar",
          data: weeklySpend,
          barWidth: "48%",
          itemStyle: { borderRadius: [8, 8, 0, 0] },
        },
      ],
    };
  }, [chartTheme, formatAxisValue, formatDisplay, weeklySpend]);
  const categoryTreemapOption = useMemo<EChartsOption>(() => {
    const data = displayedCategoryRows
      .filter((entry) => {
        const total = treemapMonthToken
          ? expensesForCurrency
              .filter((expense) => expense.date.startsWith(treemapMonthToken))
              .filter((expense) => expense.category === entry.category)
              .reduce((sum, expense) => sum + expense.amount, 0)
          : entry.amount;
        return total > 0;
      })
      .slice(0, 8)
      .map((entry) => {
        const total = treemapMonthToken
          ? expensesForCurrency
              .filter((expense) => expense.date.startsWith(treemapMonthToken))
              .filter((expense) => expense.category === entry.category)
              .reduce((sum, expense) => sum + expense.amount, 0)
          : entry.amount;
        return {
          name: entry.category,
          value: total,
          itemStyle: { color: entry.color },
        };
      });
    return {
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      tooltip: {
        trigger: "item",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const value = typeof params?.value === "number" ? params.value : 0;
          return `${params?.name ?? ""}<br/>${formatDisplay(value)}`;
        },
      },
      series: [
        {
          type: "treemap",
          data,
          roam: false,
          nodeClick: false,
          breadcrumb: { show: false },
          label: {
            show: true,
            color: chartTheme.text,
            fontSize: 12,
          },
          itemStyle: {
            borderColor: chartTheme.surface,
            borderWidth: 1,
            gapWidth: 2,
          },
        },
      ],
    };
  }, [chartTheme, displayedCategoryRows, expensesForCurrency, formatDisplay, treemapMonthToken]);
  const expenseCalendarOption = useMemo<EChartsOption>(() => {
    if (!calendarRange) return {};
    const { startKey, endKey } = calendarRange;
    const values = expenseCalendarData.map((entry) => entry[1] as number);
    const maxValue = values.length ? Math.max(...values) : 0;
    return {
      backgroundColor: "transparent",
      tooltip: {
        position: "top",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const value = Array.isArray(params?.value) ? params.value[1] : 0;
          return `${params?.value?.[0] ?? ""}<br/>${formatDisplay(value)}`;
        },
      },
      visualMap: {
        min: 0,
        max: maxValue || 1,
        show: false,
        inRange: {
          color: ["rgba(148, 163, 184, 0.2)", "rgba(56, 189, 248, 0.8)"],
        },
      },
      calendar: {
        range: [startKey, endKey],
        cellSize: [20, 20],
        itemStyle: {
          borderColor: chartTheme.grid,
          borderWidth: 1,
        },
        splitLine: { lineStyle: { color: chartTheme.grid } },
        dayLabel: { color: chartTheme.text },
        monthLabel: { color: chartTheme.text },
        yearLabel: { show: false },
      },
      series: [
        {
          type: "heatmap",
          coordinateSystem: "calendar",
          data: expenseCalendarData,
        },
      ],
    };
  }, [calendarRange, chartTheme, expenseCalendarData, formatDisplay]);
  const trendChartOption = useMemo<EChartsOption>(() => {
    const barGradient = {
      type: "linear",
      x: 0,
      y: 0,
      x2: 0,
      y2: 1,
      colorStops: [
        { offset: 0, color: chartTheme.primary },
        { offset: 1, color: chartTheme.secondary },
      ],
    };
    return {
      color: [chartTheme.primary],
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      grid: { left: 8, right: 8, top: 16, bottom: 8, containLabel: true },
      tooltip: {
        trigger: "axis",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        extraCssText: "box-shadow: 0 20px 45px rgba(2, 6, 23, 0.45); border-radius: 12px;",
        formatter: (params) => {
          const point = Array.isArray(params) ? params[0] : params;
          const label = point?.name ?? "";
          const value = typeof point?.value === "number" ? point.value : 0;
          return `${label}<br/>${formatDisplay(value)}`;
        },
      },
      xAxis: {
        type: "category",
        data: filteredTrend.map((trend) => trend.label),
        axisTick: { show: false },
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisLabel: { color: chartTheme.text, fontSize: 11 },
      },
      yAxis: {
        type: "value",
        axisLabel: {
          color: chartTheme.text,
          fontSize: 11,
          formatter: (value: number) => formatAxisValue(value),
        },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          type: "bar",
          barWidth: "48%",
          itemStyle: {
            color: barGradient,
            borderRadius: [10, 10, 0, 0],
            shadowColor: "rgba(15, 23, 42, 0.35)",
            shadowBlur: 18,
          },
          emphasis: {
            itemStyle: { color: chartTheme.secondary },
          },
          data: filteredTrend.map((trend) => ({
            value: trend.total,
            itemStyle: {
              opacity: selectedMonth && selectedMonth !== trend.id ? 0.35 : 1,
            },
          })),
        },
      ],
    };
  }, [chartTheme, filteredTrend, formatAxisValue, formatDisplay, selectedMonth]);
  const categoryChartOption = useMemo<EChartsOption>(() => {
    return {
      color: chartPalette,
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      tooltip: {
        trigger: "item",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        extraCssText: "box-shadow: 0 20px 45px rgba(2, 6, 23, 0.45); border-radius: 12px;",
        formatter: (params) => {
          const value = typeof params?.value === "number" ? params.value : 0;
          const percent = typeof params?.percent === "number" ? params.percent : 0;
          return `${params?.name ?? ""}<br/>${formatDisplay(value)} (${percent.toFixed(1)}%)`;
        },
      },
      series: [
        {
          type: "pie",
          radius: ["44%", "74%"],
          center: ["50%", "50%"],
          label: { show: false },
          labelLine: { show: false },
          emphasis: {
            label: {
              show: true,
              fontSize: 12,
              color: chartTheme.text,
              formatter: (params) => params?.name ?? "",
            },
          },
          itemStyle: {
            borderColor: chartTheme.surface,
            borderWidth: 1,
            shadowColor: "rgba(15, 23, 42, 0.3)",
            shadowBlur: 12,
          },
          data: displayedCategoryRows.map((entry) => ({
            name: entry.category,
            value: entry.amount,
            itemStyle: {
              color: entry.color,
              opacity: selectedCategory && selectedCategory !== entry.category ? 0.35 : 1,
            },
          })),
        },
      ],
    };
  }, [chartPalette, chartTheme, displayedCategoryRows, formatDisplay, selectedCategory]);
  const comparisonChartOption = useMemo<EChartsOption>(() => {
    return {
      color: [chartTheme.secondary, chartTheme.accent],
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      legend: {
        top: 0,
        textStyle: { color: chartTheme.textMuted, fontSize: 11 },
        data: ["Income", "Expenses"],
      },
      grid: { left: 8, right: 8, top: 24, bottom: 8, containLabel: true },
      tooltip: {
        trigger: "axis",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        extraCssText: "box-shadow: 0 20px 45px rgba(2, 6, 23, 0.45); border-radius: 12px;",
      },
      xAxis: {
        type: "category",
        data: comparisonLabels,
        axisTick: { show: false },
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisLabel: { color: chartTheme.text, fontSize: 11 },
      },
      yAxis: {
        type: "value",
        axisLabel: {
          color: chartTheme.text,
          fontSize: 11,
          formatter: (value: number) => formatAxisValue(value),
        },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          name: "Income",
          type: "line",
          smooth: true,
          symbol: "circle",
          symbolSize: 6,
          lineStyle: { width: 3 },
          areaStyle: {
            opacity: 0.18,
          },
          data: comparisonIncomeSeries,
        },
        {
          name: "Expenses",
          type: "line",
          smooth: true,
          symbol: "circle",
          symbolSize: 6,
          lineStyle: { width: 3 },
          areaStyle: {
            opacity: 0.18,
          },
          data: comparisonExpenseSeries,
        },
      ],
    };
  }, [
    chartTheme,
    comparisonExpenseSeries,
    comparisonIncomeSeries,
    comparisonLabels,
    formatAxisValue,
  ]);
  const handleTrendClick = useCallback(
    (params: { dataIndex?: number }) => {
      if (typeof params?.dataIndex !== "number") return;
      const trend = filteredTrend[params.dataIndex];
      if (!trend) return;
      setSelectedMonth((prev) => (prev === trend.id ? null : trend.id));
    },
    [filteredTrend],
  );
  const handleComparisonClick = useCallback(
    (params: { dataIndex?: number }) => {
      if (typeof params?.dataIndex !== "number") return;
      const monthKey = comparisonMonths[params.dataIndex];
      if (!monthKey) return;
      setSelectedMonth((prev) => (prev === monthKey ? null : monthKey));
    },
    [comparisonMonths],
  );
  const handleCategoryClick = useCallback((params: { name?: string }) => {
    const name = typeof params?.name === "string" ? params.name : null;
    if (!name) return;
    setSelectedCategory((prev) => (prev === name ? null : name));
  }, []);

  return (
    <div className="space-y-4">
      <div
        className="fixed right-3 top-1/2 z-40 flex -translate-y-1/2 flex-col gap-2"
        onMouseEnter={() => setDockOpen(true)}
        onMouseLeave={() => setDockOpen(false)}
      >
        <button
          type="button"
          onClick={() => setDockOpen((prev) => !prev)}
          className={`inline-flex items-center gap-3 rounded-full border border-white/20 bg-slate-900/70 px-3 py-2 text-xs font-semibold uppercase tracking-[0.3em] text-white shadow-lg shadow-slate-900/40 transition ${
            dockOpen ? "border-emerald-300/60" : ""
          }`}
        >
          <Sparkles className="h-4 w-4" />
          <span className={`${dockOpen ? "block" : "hidden"}`}>Quick Actions</span>
        </button>
        <div
          className={`flex flex-col gap-2 rounded-3xl border border-white/10 bg-white/5 p-2 backdrop-blur-xl transition ${
            dockOpen ? "opacity-100" : "pointer-events-none opacity-0"
          }`}
        >
          {[
            { label: "Add income", icon: Wallet2, onClick: onAddIncomeClick },
            { label: "Add expense", icon: Sparkles, onClick: onAddExpenseClick },
            { label: "Add investment", icon: TrendingUp, onClick: onAddInvestmentClick },
            { label: "Add transfer", icon: RefreshCw, onClick: onAddTransferClick },
            { label: "Add remittance", icon: ArrowLeftRight, onClick: onAddRemittanceClick },
            { label: "Run ingestion", icon: FileUp, onClick: onAddIngestionClick },
          ].map(({ label, icon: Icon, onClick }) => (
            <button
              key={label}
              type="button"
              onClick={onClick}
              className="group inline-flex items-center gap-3 rounded-2xl border border-white/10 bg-white/10 px-3 py-2 text-xs font-semibold text-white transition hover:border-emerald-300/40 hover:bg-emerald-400/10"
            >
              <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-white/10 text-white">
                <Icon className="h-4 w-4" />
              </span>
              <span className={`${dockOpen ? "block" : "hidden"} whitespace-nowrap`}>
                {label}
              </span>
            </button>
          ))}
        </div>
      </div>
      <div className="flex items-center justify-end">
        <button
          type="button"
          onClick={() => setShowWidgetSettings(true)}
          className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-xs font-semibold uppercase tracking-[0.3em] text-white hover:border-white/60"
        >
          <Settings className="h-4 w-4" /> Customize
        </button>
      </div>

      {showWidgetSettings && (
        <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 px-4 py-6 backdrop-blur">
          <div className="w-full max-w-2xl">
            <GlassPanel
              variant="graphite"
              title="Dashboard widgets"
              subtitle="Show or hide panels on your dashboard"
              actions={
                <div className="flex flex-wrap items-center gap-2">
                  <button
                    type="button"
                    onClick={handleShowAllWidgets}
                    className="rounded-full border border-emerald-300/60 bg-emerald-400/10 px-3 py-1 text-xs font-semibold text-white hover:border-emerald-200"
                  >
                    Show all
                  </button>
                  <button
                    type="button"
                    onClick={handleHideAllWidgets}
                    className="rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs font-semibold text-white hover:border-white/40"
                  >
                    Hide all
                  </button>
                  <button
                    type="button"
                    onClick={() => setShowWidgetSettings(false)}
                    className="rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs font-semibold text-white hover:border-white/40"
                  >
                    Close
                  </button>
                </div>
              }
            >
              <div className="grid gap-3 md:grid-cols-2">
                {DASHBOARD_WIDGETS.map((widget) => (
                  <div
                    key={widget.id}
                    className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-white"
                  >
                    <span className="text-sm text-slate-100">{widget.label}</span>
                    <button
                      type="button"
                      role="switch"
                      aria-checked={isWidgetVisible(widget.id)}
                      onClick={() => toggleWidgetVisibility(widget.id)}
                      disabled={DASHBOARD_WIDGET_LOCKED.has(widget.id)}
                      className={`relative inline-flex h-6 w-11 items-center rounded-full border transition disabled:cursor-not-allowed disabled:opacity-60 ${
                        isWidgetVisible(widget.id)
                          ? "border-emerald-300/60 bg-emerald-400/30"
                          : "border-white/20 bg-white/10"
                      }`}
                    >
                      <span
                        className={`inline-block h-5 w-5 rounded-full bg-white/90 shadow transition ${
                          isWidgetVisible(widget.id) ? "translate-x-5" : "translate-x-1"
                        }`}
                      />
                    </button>
                  </div>
                ))}
              </div>
            </GlassPanel>
          </div>
        </div>
      )}
      {isWidgetVisible("overall_net_worth") && (
        <GlassPanel
          variant="cobalt"
          title="Overall net worth"
          subtitle="Multi-currency snapshot"
          actions={
            <CurrencyPillSelector
              options={currencyOptions}
              value={displayCurrency}
              onChange={onCurrencyChange}
            />
          }
        >
        <div className="grid gap-3 md:grid-cols-2">
          {netWorthByCurrency.map((entry) => {
            const trend = netWorthTrends.find((row) => row.currency === entry.currency);
            const trendValues = trend?.values?.length ? trend.values : [entry.net];
            const trendLabels = trend?.labels ?? [];
            const delta = trend?.change ?? 0;
            const deltaPct = trend?.changePct ?? 0;
            const deltaClass = delta >= 0 ? "text-emerald-200 bg-emerald-400/20" : "text-rose-200 bg-rose-400/20";
            const tickValues = trendValues.map((_, index) => index);
            const sparklineOption: EChartsOption = {
              grid: { left: 0, right: 0, top: 6, bottom: 0 },
              tooltip: {
                trigger: "axis",
                axisPointer: { type: "line", lineStyle: { color: "rgba(148, 163, 184, 0.35)" } },
                formatter: (params: Array<{ dataIndex?: number; value?: number }>) => {
                  const item = params?.[0];
                  if (!item) return "";
                  const label = trendLabels[item.dataIndex ?? 0] ?? "";
                  const value = typeof item.value === "number" ? item.value : 0;
                  return `${label}<br/>${formatCurrency(value, entry.currency)}`;
                },
              },
              xAxis: {
                type: "category",
                boundaryGap: false,
                data: tickValues,
                axisLabel: { show: false },
                axisLine: { show: false },
                axisTick: {
                  show: true,
                  length: 6,
                  lineStyle: { color: "rgba(148, 163, 184, 0.55)" },
                },
              },
              yAxis: { type: "value", show: false },
              series: [
                {
                  type: "line",
                  data: trendValues,
                  smooth: true,
                  symbol: "none",
                  lineStyle: { color: chartTheme.primary, width: 2 },
                  areaStyle: { color: "rgba(56, 189, 248, 0.15)" },
                  emphasis: { lineStyle: { width: 3 } },
                },
              ],
            };
            return (
            <div key={entry.currency} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-white">
              <div className="flex items-center justify-between">
                <p className="text-xs uppercase tracking-[0.3em] text-slate-300">{entry.currency}</p>
                <span className={`rounded-full px-3 py-1 text-[10px] uppercase tracking-[0.3em] ${deltaClass}`}>
                  {delta >= 0 ? "+" : ""}
                  {deltaPct.toFixed(1)}% · MoM
                </span>
              </div>
              <p className="mt-2 text-2xl font-semibold text-white">{formatCurrency(entry.net, entry.currency)}</p>
              <p className="text-[11px] text-slate-300">
                Cash {formatCurrency(entry.cash, entry.currency)} · Liabilities {formatCurrency(entry.due, entry.currency)}
              </p>
              <div className="mt-3">
                <EChartsChart option={sparklineOption} height={64} />
              </div>
            </div>
          )})}
        </div>
        </GlassPanel>
      )}
      {isWidgetVisible("smart_insights") && (
        <GlassPanel
          variant="midnight"
          title="Smart Insights"
          subtitle="Highlights from your spending history"
          actions={
            <div className="flex flex-col items-end gap-1 text-[11px] text-slate-200">
              <button
                type="button"
                onClick={onFetchLlmInsights}
                className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-1.5 text-[11px] font-semibold text-white hover:border-white/60"
              >
                <Sparkles className="h-3.5 w-3.5" />
                {llmInsightsStatus === "loading" ? "Generating..." : "Generate insights"}
              </button>
              <span>
                {displayedInsightsGeneratedAt
                  ? `Generated ${displayedInsightsGeneratedAt.toLocaleString()}`
                  : "Awaiting first AI run"}
              </span>
            </div>
          }
        >
          <div className="grid gap-3 md:grid-cols-2">
            {llmInsightsStatus === "error" && (
              <div className="rounded-2xl border border-rose-400/40 bg-rose-400/10 p-4 text-xs text-rose-100 md:col-span-2">
                {llmInsightsError ?? "Unable to generate insights right now."}
              </div>
            )}
            {llmInsightsWarnings.length > 0 && (
              <div className="rounded-2xl border border-amber-300/40 bg-amber-400/10 p-4 text-xs text-amber-100 md:col-span-2">
                {llmInsightsWarnings[0]}
              </div>
            )}
            {displayedInsights.length ? (
              displayedInsights.slice(0, 4).map((insight) => (
                <div key={insight.id} className="rounded-2xl border border-white/10 bg-white/5 p-4 text-sm text-white">
                  <div className="flex items-start justify-between gap-3">
                    <div className="space-y-1">
                      <p className="text-sm font-semibold text-white">{insight.title}</p>
                      <p className="text-xs text-slate-200">{insight.detail}</p>
                    </div>
                    <span
                      className={`rounded-full px-3 py-1 text-[11px] font-semibold uppercase tracking-wide ${
                        insight.severity === "warning"
                          ? "bg-amber-400/30 text-amber-100"
                          : insight.severity === "positive"
                            ? "bg-emerald-400/30 text-emerald-100"
                            : "bg-white/15 text-slate-100"
                      }`}
                    >
                      {insight.severity}
                    </span>
                  </div>
                  {insight.metric && <p className="mt-2 text-xs text-slate-300">Key metric: {insight.metric}</p>}
                </div>
              ))
            ) : (
              <div className="rounded-2xl border border-dashed border-white/10 bg-white/5 p-4 text-sm text-slate-200">
                Upload a statement or generate insights to populate this panel.
              </div>
            )}
          </div>
        </GlassPanel>
      )}

      {(isWidgetVisible("income_vs_expenses") || isWidgetVisible("expense_timeline")) && (
        <div className="grid gap-6 lg:grid-cols-2">
          {isWidgetVisible("income_vs_expenses") && (
            <GlassPanel
              variant="graphite"
              title="Income vs expenses"
              subtitle="Monthly comparison"
              actions={
                <select
                  className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
                  value={comparisonRange}
                  onChange={(event) => setComparisonRange(event.target.value as typeof comparisonRange)}
                >
                  <option value="6m">Last 6 months</option>
                  <option value="12m">Last 12 months</option>
                  <option value="ytd">Year to date</option>
                </select>
              }
            >
              <div className="space-y-3">
                <EChartsChart option={comparisonChartOption} height={240} onChartClick={handleComparisonClick} />
                <p className="text-[11px] text-slate-200">Click a month to filter recent transactions.</p>
              </div>
            </GlassPanel>
          )}
          {isWidgetVisible("expense_timeline") && (
            <GlassPanel
              variant="cobalt"
              title="Expense timeline"
              subtitle="Totals per month"
              actions={
                <select
                  className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
                  value={trendRange}
                  onChange={(event) => setTrendRange(event.target.value as typeof trendRange)}
                >
                  <option value="3m">Last 3 months</option>
                  <option value="6m">Last 6 months</option>
                </select>
              }
            >
              <div className="space-y-3">
                <EChartsChart option={trendChartOption} height={220} onChartClick={handleTrendClick} />
                <div className="flex flex-wrap items-center justify-between gap-2 text-[11px] text-slate-200">
                  <span>Click a bar to drill down into recent transactions.</span>
                  {selectedMonthLabel && (
                    <button
                      type="button"
                      onClick={() => setSelectedMonth(null)}
                      className="rounded-full border border-white/20 bg-white/10 px-3 py-1 uppercase tracking-[0.3em]"
                    >
                      Clear {selectedMonthLabel}
                    </button>
                  )}
                </div>
              </div>
            </GlassPanel>
          )}
        </div>
      )}

      {(isWidgetVisible("cashflow_bridge") || isWidgetVisible("investment_mix")) && (
        <div className="grid gap-6 lg:grid-cols-2">
          {isWidgetVisible("cashflow_bridge") && (
            <GlassPanel
              variant="aurora"
              title="Cashflow bridge"
              subtitle={`Cashflow · ${cashflowMonthLabel}`}
              actions={
                <div className="flex items-center gap-2 text-xs text-slate-200">
                  <button
                    type="button"
                    onClick={() => setCashflowMonthIndex((prev) => Math.max(0, prev - 1))}
                    disabled={cashflowMonthIndex <= 0}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Prev
                  </button>
                  <span className="text-[11px] text-slate-300">{cashflowMonthLabel}</span>
                  <button
                    type="button"
                    onClick={() => setCashflowMonthIndex((prev) => Math.min(cashflowMonths.length - 1, prev + 1))}
                    disabled={cashflowMonthIndex >= cashflowMonths.length - 1}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Next
                  </button>
                </div>
              }
            >
              <EChartsChart option={cashflowBridgeOption} height={220} />
            </GlassPanel>
          )}
          {isWidgetVisible("investment_mix") && (
            <GlassPanel
              variant="cobalt"
              title="Investment mix"
              subtitle={`Allocation · ${investmentMixMonthLabel}`}
              actions={
                <div className="flex flex-wrap items-center gap-2 text-xs text-slate-200">
                  <button
                    type="button"
                    onClick={() => setInvestmentMixMonthIndex((prev) => Math.max(0, prev - 1))}
                    disabled={investmentMixMonthIndex <= 0}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Prev
                  </button>
                  <span className="text-[11px] text-slate-300">{investmentMixMonthLabel}</span>
                  <button
                    type="button"
                    onClick={() =>
                      setInvestmentMixMonthIndex((prev) => Math.min(investmentMixMonths.length - 1, prev + 1))
                    }
                    disabled={investmentMixMonthIndex >= investmentMixMonths.length - 1}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Next
                  </button>
                  <select
                    className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
                    value={investmentMixFilter}
                    onChange={(event) => setInvestmentMixFilter(event.target.value as typeof investmentMixFilter)}
                  >
                    <option value="all">All</option>
                    <option value="one_time">One-time</option>
                    <option value="recurring">Recurring</option>
                  </select>
                </div>
              }
            >
              {investmentMix.length ? (
                <EChartsChart option={investmentMixOption} height={220} />
              ) : (
                <p className="text-xs text-slate-300">No investment data yet.</p>
              )}
            </GlassPanel>
          )}
        </div>
      )}

      {(isWidgetVisible("spending_calendar") || isWidgetVisible("category_treemap")) && (
        <div className="grid gap-6 lg:grid-cols-2">
          {isWidgetVisible("spending_calendar") && (
            <GlassPanel
              variant="midnight"
              title="Spending calendar"
              subtitle={`Calendar · ${calendarRangeLabel}`}
              actions={
                <div className="flex items-center gap-2 text-xs text-slate-200">
                  <button
                    type="button"
                    onClick={() => setCalendarMonthIndex((prev) => Math.max(0, prev - 1))}
                    disabled={calendarMonthIndex <= 0}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Prev
                  </button>
                  <span className="text-[11px] text-slate-300">{calendarMonthLabel}</span>
                  <button
                    type="button"
                    onClick={() => setCalendarMonthIndex((prev) => Math.min(calendarMonths.length - 1, prev + 1))}
                    disabled={calendarMonthIndex >= calendarMonths.length - 1}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Next
                  </button>
                </div>
              }
            >
              {expenseCalendarData.length ? (
                <EChartsChart option={expenseCalendarOption} height={260} />
              ) : (
                <p className="text-xs text-slate-300">No recent expenses to map.</p>
              )}
            </GlassPanel>
          )}
          {isWidgetVisible("category_treemap") && (
            <GlassPanel
              variant="sunset"
              title="Category treemap"
              subtitle={`Top categories · ${treemapMonthLabel}`}
              actions={
                <div className="flex items-center gap-2 text-xs text-slate-200">
                  <button
                    type="button"
                    onClick={() => setTreemapMonthIndex((prev) => Math.max(0, prev - 1))}
                    disabled={treemapMonthIndex <= 0}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Prev
                  </button>
                  <span className="text-[11px] text-slate-300">{treemapMonthLabel}</span>
                  <button
                    type="button"
                    onClick={() => setTreemapMonthIndex((prev) => Math.min(treemapMonths.length - 1, prev + 1))}
                    disabled={treemapMonthIndex >= treemapMonths.length - 1}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Next
                  </button>
                </div>
              }
            >
              {displayedCategoryRows.length ? (
                <EChartsChart option={categoryTreemapOption} height={260} />
              ) : (
                <p className="text-xs text-slate-300">No category data yet.</p>
              )}
            </GlassPanel>
          )}
        </div>
      )}

      {(isWidgetVisible("budget_vs_spend") || isWidgetVisible("weekly_spend")) && (
        <div className="grid gap-6 lg:grid-cols-2">
          {isWidgetVisible("budget_vs_spend") && (
            <GlassPanel
              variant="graphite"
              title="Budget vs spend"
              subtitle="Last 6 months"
            >
              <div className="space-y-3">
                <EChartsChart option={budgetVsExpenseOption} height={200} />
                <p className="text-[11px] text-slate-300">
                  {monthToDateRemaining >= 0
                    ? `Remaining ${formatDisplay(monthToDateRemaining)}`
                    : `Over budget by ${formatDisplay(Math.abs(monthToDateRemaining))}`}
                </p>
              </div>
            </GlassPanel>
          )}
          {isWidgetVisible("weekly_spend") && (
            <GlassPanel
              variant="aurora"
              title="Weekly spend rhythm"
              subtitle="Day-of-week distribution"
              actions={
                <div className="flex items-center gap-2 text-xs text-slate-200">
                  <button
                    type="button"
                    onClick={() => setWeekOffset((prev) => prev + 1)}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50"
                  >
                    Prev
                  </button>
                  <span className="text-[11px] text-slate-300">{weekRangeLabel}</span>
                  <button
                    type="button"
                    onClick={() => setWeekOffset((prev) => Math.max(0, prev - 1))}
                    disabled={weekOffset === 0}
                    className="rounded-full border border-white/20 bg-white/10 px-2 py-1 text-[10px] uppercase tracking-[0.2em] text-white hover:border-white/50 disabled:cursor-not-allowed disabled:opacity-40"
                  >
                    Next
                  </button>
                </div>
              }
            >
              {weeklySpend.some((value) => value > 0) ? (
                <EChartsChart option={weeklySpendOption} height={200} />
              ) : (
                <p className="text-xs text-slate-300">No spending cadence yet.</p>
              )}
            </GlassPanel>
          )}
        </div>
      )}

      {(isWidgetVisible("cash_runway") ||
        isWidgetVisible("category_spike") ||
        isWidgetVisible("moneyflow_summary")) && (
        <div className="grid gap-6 lg:grid-cols-3">
          {isWidgetVisible("cash_runway") && (
            <GlassPanel variant="midnight" title="Cash runway" subtitle="Months of coverage">
              <div className="space-y-2 text-sm text-white">
                <p className="text-3xl font-semibold text-white">
                  {cashRunwayMonths === null ? "N/A" : `${cashRunwayMonths.toFixed(1)} mo`}
                </p>
                <p className="text-[11px] text-slate-300">
                  Based on {formatDisplay(runwayBase || 0)} average spend.
                </p>
                <p className="text-xs text-slate-200">Cash balance: {formatDisplay(netBalance)}</p>
              </div>
            </GlassPanel>
          )}

          {isWidgetVisible("category_spike") && (
            <GlassPanel variant="graphite" title="Category spike" subtitle="Largest MoM increase">
              {categorySpike ? (
                <div className="space-y-2 text-sm text-white">
                  <p className="text-lg font-semibold text-white">{categorySpike.category}</p>
                  <p className="text-2xl font-semibold text-rose-200">
                    +{formatDisplay(categorySpike.delta)}
                  </p>
                  <p className="text-[11px] text-slate-300">
                    {categorySpike.pct === null ? "New this month" : `${categorySpike.pct.toFixed(1)}% vs last month`}
                  </p>
                </div>
              ) : (
                <p className="text-xs text-slate-300">No month-over-month spikes yet.</p>
              )}
            </GlassPanel>
          )}

          {isWidgetVisible("moneyflow_summary") && (
            <GlassPanel variant="aurora" title="Moneyflow" subtitle="See where cash is moving">
              <div className="space-y-3 text-sm text-white">
                <p className="text-lg font-semibold">
                  {netCashflow >= 0 ? "+" : ""}
                  {formatDisplay(netCashflow)}
                  <span className="text-xs text-slate-300"> MTD</span>
                </p>
                <p className="text-[11px] text-slate-300">Open the Sankey to trace sources and uses.</p>
                <button
                  type="button"
                  onClick={onOpenMoneyflow}
                  className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-xs font-semibold uppercase tracking-[0.3em] text-white hover:border-white/60"
                >
                  View Moneyflow
                </button>
              </div>
            </GlassPanel>
          )}
        </div>
      )}

      {(isWidgetVisible("goals_progress") || isWidgetVisible("recent_transactions")) && (
        <div className="grid gap-6 lg:grid-cols-2">
          {isWidgetVisible("goals_progress") && (
            <GlassPanel
              variant="cobalt"
              title="Goals progress"
              subtitle="Latest milestones across goals"
              actions={
                <select
                  className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
                  value={goalsProgressFilter}
                  onChange={(event) => setGoalsProgressFilter(event.target.value as typeof goalsProgressFilter)}
                >
                  <option value="recent">Recently added</option>
                  <option value="due">Due next</option>
                  <option value="funded">Highest funded</option>
                </select>
              }
            >
              <div className="space-y-3 text-sm text-white">
                {goalsProgress.length ? (
                  goalsProgress.map((goal) => {
                    const progress =
                      goal.targetAmount > 0 ? Math.min(1, goal.currentAmount / goal.targetAmount) : 0;
                    return (
                      <div key={goal.id} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                        <div className="flex items-center justify-between">
                          <p className="font-semibold text-white">{goal.name}</p>
                          <span className="text-xs text-slate-300">{Math.round(progress * 100)}%</span>
                        </div>
                        <p className="text-[11px] uppercase tracking-[0.3em] text-slate-400">
                          {formatGoalType(goal.type)}
                        </p>
                        <div className="mt-2 h-2 rounded-full bg-white/10">
                          <div
                            className="h-full rounded-full bg-gradient-to-r from-emerald-300 to-cyan-400"
                            style={{ width: `${progress * 100}%` }}
                          />
                        </div>
                        <p className="mt-2 text-[11px] text-slate-300">
                          {formatCurrency(goal.currentAmount, displayCurrency)} saved ·{" "}
                          {formatCurrency(goal.targetAmount, displayCurrency)} target
                        </p>
                      </div>
                    );
                  })
                ) : (
                  <p className="text-xs text-slate-300">No goals added yet.</p>
                )}
              </div>
            </GlassPanel>
          )}

          {isWidgetVisible("recent_transactions") && (
            <GlassPanel
              variant="sunset"
              title="Recent transactions"
              subtitle="Latest ledger entries"
              actions={
                <div className="flex flex-wrap items-center gap-2">
                  <select
                    className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
                    value={transactionsFilter}
                    onChange={(event) => setTransactionsFilter(event.target.value as typeof transactionsFilter)}
                  >
                    {transactionCategories.map((category) => {
                      const label =
                        category === "all"
                          ? "All types"
                          : category === "INCOME"
                            ? "Income"
                            : category === "EXPENSE"
                              ? "Expense"
                              : category === "INVESTMENT"
                                ? "Investment"
                                : "Transfer";
                      return (
                        <option key={category} value={category}>
                          {label}
                        </option>
                      );
                    })}
                  </select>
                  {(selectedMonthLabel || selectedCategory) && (
                    <button
                      type="button"
                      onClick={() => {
                        setSelectedMonth(null);
                        setSelectedCategory(null);
                      }}
                      className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-[11px] uppercase tracking-[0.3em] text-white"
                    >
                      Clear drill-down
                    </button>
                  )}
                </div>
              }
            >
              {(selectedMonthLabel || selectedCategory) && (
                <div className="mb-3 flex flex-wrap gap-2 text-[11px] text-slate-200">
                  {selectedMonthLabel && (
                    <span className="rounded-full border border-white/15 bg-white/10 px-2 py-1">
                      Month: {selectedMonthLabel}
                    </span>
                  )}
                  {selectedCategory && (
                    <span className="rounded-full border border-white/15 bg-white/10 px-2 py-1">
                      Category: {selectedCategory}
                    </span>
                  )}
                </div>
              )}
              <div className="space-y-2 text-sm">
                {filteredTransactions.length ? (
                  filteredTransactions.slice(0, 5).map((entry) => (
                    <div key={entry.id} className="flex items-start justify-between rounded-2xl border border-white/10 bg-white/5 px-3 py-2">
                      <div>
                        <p className="text-white">{entry.description}</p>
                        <div className="mt-1 flex flex-wrap items-center gap-2 text-xs text-slate-300">
                          <TransactionKindChip kind={entry.kind} />
                          <span>{entry.category}</span>
                          <span>· {entry.dateValue.toLocaleDateString()}</span>
                        </div>
                      </div>
                      <p className="text-sm font-semibold text-white">
                        {formatCurrency(entry.amount, entry.currency)}
                      </p>
                    </div>
                  ))
                ) : (
                  <p className="text-xs text-slate-300">No transactions match this drill-down.</p>
                )}
              </div>
            </GlassPanel>
          )}
        </div>
      )}

    </div>
  );
}

type IncomeStatCardProps = {
  label: string;
  value: string;
  accent: string;
  icon: typeof Banknote;
};

function IncomeStatCard({ label, value, accent, icon: Icon }: IncomeStatCardProps) {
  const valueClassName =
    value.length > 18 ? "text-base font-semibold leading-snug" : "text-xl font-semibold";
  return (
    <div className="flex items-center justify-between rounded-3xl border border-white/10 bg-white/5 px-4 py-3 text-white">
      <div>
        <p className="text-xs uppercase tracking-[0.3em] text-slate-300">{label}</p>
        <p className={valueClassName}>{value}</p>
      </div>
      <div className={`flex h-10 w-10 items-center justify-center rounded-2xl ${accent}`}>
        <Icon className="h-5 w-5" />
      </div>
    </div>
  );
}

function CurrencyPillSelector({
  options,
  value,
  onChange,
}: {
  options: string[];
  value: string;
  onChange: (next: string) => void;
}) {
  const visibleOptions = options.length ? options : [value || "INR"];
  return (
    <div className="inline-flex items-center gap-1 rounded-full border border-white/30 bg-white/10 p-1 text-[11px] font-semibold text-white">
      {visibleOptions.map((currency) => {
        const active = currency === value;
        return (
          <button
            key={currency}
            type="button"
            onClick={() => onChange(currency)}
            className={`rounded-full px-3 py-1 uppercase tracking-[0.2em] transition ${
              active ? "border border-emerald-300/60 bg-emerald-400/20 text-emerald-100" : "text-white/70 hover:text-white"
            }`}
          >
            {currency}
          </button>
        );
      })}
    </div>
  );
}

function TransactionKindChip({
  kind,
  size = "sm",
}: {
  kind: LedgerTableRow["kind"];
  size?: "sm" | "md";
}) {
  const sizeClass =
    size === "md" ? "px-2.5 py-1 text-[10px]" : "px-2 py-0.5 text-[9px]";
  return (
    <span
      className={`rounded-full border uppercase tracking-[0.2em] ${sizeClass} ${transactionKindStyles[kind]}`}
    >
      <span className={`mr-1 inline-block h-1.5 w-1.5 rounded-full ${transactionKindDots[kind]}`} />
      {formatLedgerKind(kind)}
    </span>
  );
}

function IncomeSection({
  incomes,
  accounts,
  categories,
  defaultCurrency,
  displayCurrency,
  currencyOptions,
  onCurrencyChange,
  onAddIncomeClick,
  onRefresh,
  onToggleRecurring,
  openAddTransferForm,
  openAddRemittanceForm,
}: {
  incomes: IncomeEntry[];
  accounts: AccountItem[];
  categories: MetadataCategory[];
  defaultCurrency: string;
  displayCurrency: string;
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  onAddIncomeClick: () => void;
  onRefresh: () => Promise<void> | void;
  onToggleRecurring: (id: string, recurrence: Recurrence) => void;
  openAddTransferForm: () => void;
  openAddRemittanceForm: () => void;
}) {
  type IncomeSortKey = "date" | "category" | "account" | "amount" | "description";
  const [search, setSearch] = useState("");
  const [categoryFilter, setCategoryFilter] = useState("all");
  const [page, setPage] = useState(1);
  const [sortState, setSortState] = useState<SortState<IncomeSortKey>>({
    key: "date",
    direction: "desc",
  });
  const rowsPerPage = 7;

  const categoryLabels = useMemo(
    () =>
      categories.reduce<Record<string, string>>((acc, category) => {
        acc[category.slug] = category.name;
        acc[category.id] = category.name;
        return acc;
      }, {}),
    [categories],
  );
  const categoryOptions = useMemo(() => {
    const active = categories.filter((category) => category.isActive !== false);
    if (active.length) {
      return ["all", ...active.map((category) => category.slug)];
    }
    return ["all", ...new Set(incomes.map((income) => income.categorySlug || income.categoryName))];
  }, [categories, incomes]);
  const filtered = useMemo(() => {
    const term = search.toLowerCase().trim();
    return incomes.filter((income) => {
      if (categoryFilter !== "all" && income.categorySlug !== categoryFilter) return false;
      if (!term) return true;
      return (
        income.description.toLowerCase().includes(term) ||
        income.categoryName.toLowerCase().includes(term) ||
        (income.accountName ?? "").toLowerCase().includes(term)
      );
    });
  }, [incomes, search, categoryFilter]);
  const sorted = useMemo(() => {
    const data = [...filtered];
    data.sort((a, b) => {
      if (sortState.key === "amount") {
        return sortState.direction === "asc" ? a.amount - b.amount : b.amount - a.amount;
      }
      if (sortState.key === "date") {
        const aTime = new Date(a.receivedDate).getTime();
        const bTime = new Date(b.receivedDate).getTime();
        return sortState.direction === "asc" ? aTime - bTime : bTime - aTime;
      }
      const aValue =
        sortState.key === "category"
          ? a.categoryName
          : sortState.key === "account"
            ? a.accountName ?? ""
            : sortState.key === "description"
              ? a.description
              : "";
      const bValue =
        sortState.key === "category"
          ? b.categoryName
          : sortState.key === "account"
            ? b.accountName ?? ""
            : sortState.key === "description"
              ? b.description
              : "";
      return sortState.direction === "asc"
        ? aValue.localeCompare(bValue)
        : bValue.localeCompare(aValue);
    });
    return data;
  }, [filtered, sortState]);
  const totalPages = Math.max(1, Math.ceil(sorted.length / rowsPerPage));
  const currentPage = Math.min(page, totalPages);
  const startIndex = (currentPage - 1) * rowsPerPage;
  const currentRows = sorted.slice(startIndex, startIndex + rowsPerPage);

  const [chartTheme, setChartTheme] = useState({
    text: "rgba(246, 251, 255, 0.95)",
    textMuted: "rgba(181, 198, 255, 0.75)",
    primary: "rgba(56, 189, 248, 0.95)",
    secondary: "rgba(52, 211, 153, 0.95)",
    accent: "rgba(248, 113, 113, 0.95)",
    rose: "rgba(236, 72, 153, 0.9)",
    amber: "rgba(251, 191, 36, 0.9)",
    indigo: "rgba(129, 140, 248, 0.9)",
    grid: "rgba(148, 163, 184, 0.2)",
    surface: "rgba(255, 255, 255, 0.08)",
    tooltipBg: "rgba(6, 12, 31, 0.92)",
    tooltipText: "rgba(248, 250, 252, 0.95)",
  });
  useEffect(() => {
    const styles = getComputedStyle(document.documentElement);
    const readVar = (name: string, fallback: string) => {
      const value = styles.getPropertyValue(name).trim();
      return value || fallback;
    };
    setChartTheme({
      text: readVar("--chart-text", chartTheme.text),
      textMuted: readVar("--chart-text-muted", chartTheme.textMuted),
      primary: readVar("--chart-primary", chartTheme.primary),
      secondary: readVar("--chart-secondary", chartTheme.secondary),
      accent: readVar("--chart-accent", chartTheme.accent),
      rose: readVar("--chart-rose", chartTheme.rose),
      amber: readVar("--chart-amber", chartTheme.amber),
      indigo: readVar("--chart-indigo", chartTheme.indigo),
      grid: readVar("--chart-grid", chartTheme.grid),
      surface: readVar("--chart-surface", chartTheme.surface),
      tooltipBg: readVar("--chart-tooltip-bg", chartTheme.tooltipBg),
      tooltipText: readVar("--chart-tooltip-text", chartTheme.tooltipText),
    });
  }, [displayCurrency]);

  const totalIncome = useMemo(() => incomes.reduce((sum, income) => sum + income.amount, 0), [incomes]);
  const currentMonthKey = new Date().toISOString().slice(0, 7);
  const monthToDateIncome = useMemo(
    () =>
      incomes
        .filter((income) => income.receivedDate.startsWith(currentMonthKey))
        .reduce((sum, income) => sum + income.amount, 0),
    [currentMonthKey, incomes],
  );
  const salaryTotal = useMemo(
    () =>
      incomes
        .filter(
          (income) =>
            income.categorySlug.includes("wages") ||
            income.categoryName.toLowerCase().includes("salary") ||
            income.categoryName.toLowerCase().includes("wage"),
        )
        .reduce((sum, income) => sum + income.amount, 0),
    [incomes],
  );
  const bonusTotal = useMemo(
    () =>
      incomes
        .filter((income) => income.categorySlug.includes("bonus") || income.categoryName.toLowerCase().includes("bonus"))
        .reduce((sum, income) => sum + income.amount, 0),
    [incomes],
  );
  const otherTotal = totalIncome - salaryTotal - bonusTotal;
  const recurringIncome = useMemo(
    () =>
      incomes
        .filter((income) => income.recurrence && income.recurrence !== "NONE")
        .reduce((sum, income) => sum + income.amount, 0),
    [incomes],
  );
  const oneOffIncome = totalIncome - recurringIncome;
  const latestIncome = useMemo(
    () =>
      [...incomes].sort((a, b) => new Date(b.receivedDate).getTime() - new Date(a.receivedDate).getTime())[0] ??
      null,
    [incomes],
  );
  const savingsTotal = useMemo(
    () =>
      accounts.reduce((sum, account) => sum + (account.balance?.available ?? 0), 0),
    [accounts],
  );
  const savingsWithBalances = useMemo(
    () => accounts.filter((account) => typeof account.balance?.available === "number"),
    [accounts],
  );
  const topSavingsAccounts = useMemo(
    () =>
      [...savingsWithBalances]
        .sort((a, b) => (b.balance?.available ?? 0) - (a.balance?.available ?? 0))
        .slice(0, 3),
    [savingsWithBalances],
  );
  const topIncomeCategory = useMemo(() => {
    const tally = incomes.reduce<Record<string, number>>((acc, income) => {
      const key = income.categoryName ?? "Other";
      acc[key] = (acc[key] ?? 0) + income.amount;
      return acc;
    }, {});
    const sorted = Object.entries(tally).sort((a, b) => b[1] - a[1]);
    return sorted[0]?.[0] ?? "—";
  }, [incomes]);
  const incomeTrend = useMemo(
    () => groupAmountsByMonth(incomes, (income) => income.receivedDate, (income) => income.amount),
    [incomes],
  );
  const incomeMonths = useMemo(() => buildMonthKeys("6m"), []);
  const incomeLabels = useMemo(
    () => incomeMonths.map((key) => formatMonthLabel(new Date(monthKeyToTimestamp(key)).toISOString())),
    [incomeMonths],
  );
  const incomeSeries = useMemo(() => {
    const map = new Map(incomeTrend.map((row) => [row.id, row.total]));
    return incomeMonths.map((key) => map.get(key) ?? 0);
  }, [incomeMonths, incomeTrend]);
  const incomeByCategory = useMemo(() => {
    const totals = new Map<string, number>();
    incomes.forEach((income) => {
      const key = income.categoryName ?? "Other";
      totals.set(key, (totals.get(key) ?? 0) + income.amount);
    });
    return Array.from(totals.entries())
      .map(([name, value]) => ({ name, value }))
      .sort((a, b) => b.value - a.value);
  }, [incomes]);
  const chartPalette = useMemo(
    () => [
      chartTheme.primary,
      chartTheme.secondary,
      chartTheme.accent,
      chartTheme.rose,
      chartTheme.amber,
      chartTheme.indigo,
    ],
    [chartTheme],
  );
  const formatAxisValue = useCallback(
    (value: number) => formatCurrency(value, displayCurrency).replace(/\.00$/, ""),
    [displayCurrency],
  );
  const incomeTrendOption = useMemo<EChartsOption>(
    () => ({
      color: [chartTheme.primary, chartTheme.secondary],
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      grid: { left: 8, right: 8, top: 24, bottom: 24, containLabel: true },
      tooltip: {
        trigger: "axis",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const item = Array.isArray(params) ? params[0] : params;
          const label = item?.name ?? "";
          const value = typeof item?.value === "number" ? item.value : 0;
          return `${label}<br/>${formatCurrency(value, displayCurrency)}`;
        },
      },
      xAxis: {
        type: "category",
        data: incomeLabels,
        axisLabel: { color: chartTheme.textMuted },
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisTick: { show: false },
      },
      yAxis: {
        type: "value",
        axisLabel: { color: chartTheme.textMuted, formatter: formatAxisValue },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          type: "bar",
          name: "Income",
          data: incomeSeries,
          barWidth: "45%",
          itemStyle: { borderRadius: [6, 6, 0, 0] },
        },
        {
          type: "line",
          name: "Trend",
          data: incomeSeries,
          smooth: true,
          symbol: "circle",
          symbolSize: 6,
          lineStyle: { width: 2 },
        },
      ],
    }),
    [chartTheme, displayCurrency, formatAxisValue, incomeLabels, incomeSeries],
  );
  const incomeMixOption = useMemo<EChartsOption>(
    () => ({
      color: chartPalette,
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      tooltip: {
        trigger: "item",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const value = typeof params?.value === "number" ? params.value : 0;
          return `${params?.name ?? ""}<br/>${formatCurrency(value, displayCurrency)}`;
        },
      },
      legend: {
        bottom: 0,
        textStyle: { color: chartTheme.textMuted, fontSize: 11 },
      },
      series: [
        {
          type: "pie",
          radius: ["45%", "70%"],
          center: ["50%", "45%"],
          data: incomeByCategory.slice(0, 6),
          label: {
            color: chartTheme.textMuted,
            formatter: "{b} • {d}%",
          },
          labelLine: { lineStyle: { color: chartTheme.grid } },
        },
      ],
    }),
    [chartPalette, chartTheme, displayCurrency, incomeByCategory],
  );
  const savingsAccounts = useMemo(
    () => accounts.filter((account) => account.category === "SAVINGS" || account.category === "DEPOSIT"),
    [accounts],
  );
  const recentDeposits = useMemo(
    () =>
      [...incomes]
        .sort((a, b) => new Date(b.receivedDate).getTime() - new Date(a.receivedDate).getTime())
        .slice(0, 4),
    [incomes],
  );

  const handleSort = (key: IncomeSortKey) => {
    setSortState((prev) =>
      prev.key === key
        ? { key, direction: prev.direction === "asc" ? "desc" : "asc" }
        : { key, direction: "asc" },
    );
    setPage(1);
  };

  const handleSearch = (value: string) => {
    setSearch(value);
    setPage(1);
  };

  return (
    <div className="space-y-6">
      <GlassPanel
        variant="aurora"
        title="Income overview"
        subtitle="Salary, bonus, and other intake feeding your savings accounts"
        actions={
          <div className="flex flex-wrap items-center gap-2 text-xs">
            <CurrencyPillSelector
              options={currencyOptions}
              value={displayCurrency}
              onChange={onCurrencyChange}
            />
            <button
              type="button"
              onClick={onAddIncomeClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-2 text-white hover:border-white/60"
            >
              <Sparkles className="h-4 w-4" /> + Income
            </button>
            <button
              type="button"
              onClick={openAddTransferForm}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-2 text-white hover:border-white/60"
            >
              <RefreshCw className="h-4 w-4" /> + Transfer
            </button>
            <button
              type="button"
              onClick={openAddRemittanceForm}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-2 text-white hover:border-white/60"
            >
              <ArrowLeftRight className="h-4 w-4" /> + Remittance
            </button>
          </div>
        }
      >
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <IncomeStatCard
            label="Month-to-date"
            value={formatCurrency(monthToDateIncome, displayCurrency)}
            accent="bg-emerald-500/20 text-emerald-200"
            icon={TrendingUp}
          />
          <IncomeStatCard
            label="Recurring income"
            value={formatCurrency(recurringIncome, displayCurrency)}
            accent="bg-indigo-500/20 text-indigo-200"
            icon={RefreshCw}
          />
          <IncomeStatCard
            label="One-time income"
            value={formatCurrency(oneOffIncome, displayCurrency)}
            accent="bg-cyan-500/20 text-cyan-100"
            icon={Sparkles}
          />
          <IncomeStatCard
            label="Top category"
            value={topIncomeCategory}
            accent="bg-white/10 text-white"
            icon={ClipboardList}
          />
        </div>
        {latestIncome && (
          <p className="mt-3 text-xs text-slate-200">
            Last deposit · {formatDate(latestIncome.receivedDate)} · {latestIncome.description}
          </p>
        )}
      </GlassPanel>

      <div className="grid gap-6 lg:grid-cols-2">
        <GlassPanel variant="graphite" title="Income cadence" subtitle="Monthly inflows">
          <EChartsChart option={incomeTrendOption} height={240} />
        </GlassPanel>
        <GlassPanel variant="rose" title="Income mix" subtitle="Top categories by total">
          {incomeByCategory.length ? (
            <EChartsChart option={incomeMixOption} height={240} />
          ) : (
            <p className="text-sm text-slate-200">No income data yet.</p>
          )}
        </GlassPanel>
      </div>

      <div className="grid gap-6 lg:grid-cols-3">
        <GlassPanel
          variant="midnight"
          className="lg:col-span-3"
          title="Savings & deposits"
          subtitle="Compact summary"
        >
          <div className="grid gap-3 text-sm text-white md:grid-cols-3">
            <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
              <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Total on hand</p>
              <p className="mt-2 text-xl font-semibold text-emerald-200">
                {formatCurrency(savingsTotal, displayCurrency)}
              </p>
              <p className="text-[11px] text-slate-300">Accounts: {savingsAccounts.length}</p>
            </div>
            <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
              <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Latest deposit</p>
              {latestIncome ? (
                <>
                  <p className="mt-2 text-base font-semibold text-white">{latestIncome.description}</p>
                  <p className="text-[11px] text-slate-300">{formatDate(latestIncome.receivedDate)}</p>
                  <p className="text-sm font-semibold text-emerald-200">
                    {formatCurrency(latestIncome.amount, latestIncome.currency ?? displayCurrency)}
                  </p>
                </>
              ) : (
                <p className="mt-2 text-sm text-slate-200">No deposits yet.</p>
              )}
            </div>
            <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
              <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Top accounts</p>
              {topSavingsAccounts.length ? (
                <div className="mt-2 space-y-2 text-sm">
                  {topSavingsAccounts.map((account) => (
                    <div key={account.id} className="flex items-center justify-between">
                      <span className="truncate text-slate-200">{account.name}</span>
                      <span className="font-semibold text-white">
                        {formatCurrency(account.balance?.available ?? 0, account.currency)}
                      </span>
                    </div>
                  ))}
                </div>
              ) : (
                <p className="mt-2 text-sm text-slate-200">No balances yet.</p>
              )}
            </div>
          </div>
        </GlassPanel>

        <GlassPanel
          variant="sunset"
          className="lg:col-span-3"
          title="Income ledger"
          subtitle="Salary, bonus, and other intake"
          actions={
            <button
              type="button"
              onClick={onAddIncomeClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
            >
              <Sparkles className="h-4 w-4" /> Log income
            </button>
          }
        >
          <div className="mb-4 flex flex-wrap gap-3 text-xs text-slate-200">
            <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
              <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Category</span>
              <select
                className="bg-transparent text-white focus:outline-none"
                value={categoryFilter}
                onChange={(event) => {
                  setCategoryFilter(event.target.value);
                  setPage(1);
                }}
              >
                {categoryOptions.map((category) => (
                  <option key={category} value={category}>
                    {category === "all" ? "All" : categoryLabels[category] ?? category}
                  </option>
                ))}
              </select>
            </label>
          </div>
          <TableToolbar
            search={search}
            onSearch={handleSearch}
            page={currentPage}
            totalPages={totalPages}
            onPrev={() => setPage((prev) => Math.max(1, prev - 1))}
            onNext={() => setPage((prev) => Math.min(totalPages, prev + 1))}
            placeholder="Search salary, bonus, notes"
          />
          <div className="overflow-auto rounded-2xl border border-white/5">
            <table className="w-full min-w-[720px] text-left text-sm text-slate-200">
              <thead className="sticky top-0 bg-[color:var(--table-head-bg)] backdrop-blur">
                <tr className="table-head text-xs uppercase tracking-wider">
                  <th className="px-3 py-2">
                    <SortableHeader label="Date" sortKey="date" sortState={sortState} onSort={handleSort} />
                  </th>
                  <th className="px-3 py-2">
                    <SortableHeader label="Description" sortKey="description" sortState={sortState} onSort={handleSort} />
                  </th>
                  <th className="px-3 py-2">
                    <SortableHeader label="Category" sortKey="category" sortState={sortState} onSort={handleSort} />
                  </th>
              <th className="px-3 py-2">
                <SortableHeader label="Account" sortKey="account" sortState={sortState} onSort={handleSort} />
              </th>
              <th className="px-3 py-2 text-right">
                <SortableHeader label="Amount" sortKey="amount" sortState={sortState} onSort={handleSort} />
              </th>
              <th className="px-3 py-2">Notes</th>
              <th className="px-3 py-2 text-center">Recurring</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-200/60 dark:divide-white/5">
            {currentRows.map((income) => (
              <tr key={income.id}>
                    <td className="px-3 py-3">{formatDate(income.receivedDate)}</td>
                    <td className="px-3 py-3">
                      <div className="flex flex-col gap-1">
                        <span className="font-medium text-white">{income.description}</span>
                        <TransactionKindChip kind="INCOME" />
                      </div>
                    </td>
                    <td className="px-3 py-3">{income.categoryName}</td>
                    <td className="px-3 py-3">{income.accountName ?? "—"}</td>
                  <td className="px-3 py-3 text-right">
                    {formatCurrency(income.amount, income.currency ?? defaultCurrency)}
                  </td>
                  <td className="px-3 py-3 text-xs text-slate-300">{income.notes ?? "—"}</td>
                  <td className="px-3 py-3 text-center">
                    <select
                      value={income.recurrence ?? "NONE"}
                      onChange={(event) => onToggleRecurring(income.id, event.target.value as Recurrence)}
                      className="rounded-full border border-white/20 bg-white/5 px-2 py-1 text-xs text-white"
                    >
                      {recurrenceOptions.map((option) => (
                        <option key={option} value={option}>
                          {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\b\w/g, (c) => c.toUpperCase())}
                        </option>
                      ))}
                    </select>
                  </td>
              </tr>
            ))}
                {!currentRows.length && (
                  <tr>
                    <td className="px-3 py-4 text-sm text-slate-200" colSpan={6}>
                      No income entries yet. Log your first salary, bonus, or passive intake.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </GlassPanel>
      </div>
    </div>
  );
}


function InvestmentSection({
  accounts,
  goals,
  onAddInvestmentClick,
  investmentEntries,
  displayCurrency,
  displayTheme,
  currencyOptions,
  onCurrencyChange,
  onToggleRecurring,
}: {
  accounts: AccountItem[];
  goals: GoalItem[];
  onAddInvestmentClick: () => void;
  investmentEntries: InvestmentEntry[];
  displayCurrency: string;
  displayTheme: "dark" | "light";
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  onToggleRecurring: (id: string, recurrence: Recurrence) => void;
}) {
  const [chartTheme, setChartTheme] = useState({
    text: "rgba(246, 251, 255, 0.95)",
    textMuted: "rgba(181, 198, 255, 0.75)",
    primary: "rgba(56, 189, 248, 0.95)",
    secondary: "rgba(52, 211, 153, 0.95)",
    accent: "rgba(248, 113, 113, 0.95)",
    rose: "rgba(236, 72, 153, 0.9)",
    amber: "rgba(251, 191, 36, 0.9)",
    indigo: "rgba(129, 140, 248, 0.9)",
    grid: "rgba(148, 163, 184, 0.2)",
    surface: "rgba(255, 255, 255, 0.08)",
    tooltipBg: "rgba(6, 12, 31, 0.92)",
    tooltipText: "rgba(248, 250, 252, 0.95)",
  });
  useEffect(() => {
    const styles = getComputedStyle(document.documentElement);
    const readVar = (name: string, fallback: string) => {
      const value = styles.getPropertyValue(name).trim();
      return value || fallback;
    };
    setChartTheme({
      text: readVar("--chart-text", chartTheme.text),
      textMuted: readVar("--chart-text-muted", chartTheme.textMuted),
      primary: readVar("--chart-primary", chartTheme.primary),
      secondary: readVar("--chart-secondary", chartTheme.secondary),
      accent: readVar("--chart-accent", chartTheme.accent),
      rose: readVar("--chart-rose", chartTheme.rose),
      amber: readVar("--chart-amber", chartTheme.amber),
      indigo: readVar("--chart-indigo", chartTheme.indigo),
      grid: readVar("--chart-grid", chartTheme.grid),
      surface: readVar("--chart-surface", chartTheme.surface),
      tooltipBg: readVar("--chart-tooltip-bg", chartTheme.tooltipBg),
      tooltipText: readVar("--chart-tooltip-text", chartTheme.tooltipText),
    });
  }, [displayTheme]);
  const investmentGoals = useMemo(
    () => goals.filter((goal) => goal.type === "INVESTMENT"),
    [goals],
  );
  const totalTargets = investmentGoals.reduce((sum, goal) => sum + goal.targetAmount, 0);
  const totalInvested = investmentEntries.reduce((sum, entry) => sum + entry.amount, 0);
  const currentMonthKey = new Date().toISOString().slice(0, 7);
  const monthToDateInvested = investmentEntries
    .filter((entry) => entry.date.startsWith(currentMonthKey))
    .reduce((sum, entry) => sum + entry.amount, 0);
  const investmentCount = investmentEntries.length;
  const topAccount = useMemo(() => {
    const tally = investmentEntries.reduce<Record<string, number>>((acc, entry) => {
      const key = entry.accountName || "Unassigned";
      acc[key] = (acc[key] ?? 0) + entry.amount;
      return acc;
    }, {});
    const sorted = Object.entries(tally).sort((a, b) => b[1] - a[1]);
    return sorted[0]?.[0] ?? "—";
  }, [investmentEntries]);
  const lastInvestmentDate = useMemo(() => {
    if (!investmentEntries.length) return "—";
    const latest = [...investmentEntries].sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime())[0];
    return latest ? formatDate(latest.date) : "—";
  }, [investmentEntries]);

  const [investmentRange, setInvestmentRange] = useState<"6m" | "12m" | "ytd">("6m");
  const [selectedInvestmentMonthKey, setSelectedInvestmentMonthKey] = useState<string | null>(null);
  const displayInvestmentEntries = useMemo(() => {
    const entries = investmentEntries.map((entry) => {
      const account = accounts.find((acct) => acct.id === entry.accountId);
      return account
        ? { ...entry, accountName: account.name, currency: account.currency }
        : entry;
    });
    if (!selectedInvestmentMonthKey) return entries;
    return entries.filter((entry) => {
      const date = new Date(entry.date);
      if (Number.isNaN(date.getTime())) return false;
      const monthKey = `${date.getUTCFullYear()}-${date.getUTCMonth()}`;
      return monthKey === selectedInvestmentMonthKey;
    });
  }, [accounts, investmentEntries, selectedInvestmentMonthKey]);
  const monthlyInvestmentTrend = useMemo(
    () => groupAmountsByMonth(investmentEntries, (entry) => entry.date, (entry) => entry.amount),
    [investmentEntries],
  );
  const investmentMonths = useMemo(() => buildMonthKeys(investmentRange), [investmentRange]);
  const investmentLabels = useMemo(
    () => investmentMonths.map((key) => formatMonthLabel(new Date(monthKeyToTimestamp(key)).toISOString())),
    [investmentMonths],
  );
  const monthlyInvestedSeries = useMemo(() => {
    const map = new Map(monthlyInvestmentTrend.map((row) => [row.id, row.total]));
    return investmentMonths.map((key) => map.get(key) ?? 0);
  }, [investmentMonths, monthlyInvestmentTrend]);
  const cumulativeInvestedSeries = useMemo(() => {
    let running = 0;
    return monthlyInvestedSeries.map((value) => {
      running += value;
      return running;
    });
  }, [monthlyInvestedSeries]);
  const allocationByAccount = useMemo(() => {
    const totals = new Map<string, number>();
    displayInvestmentEntries.forEach((entry) => {
      const name = entry.accountName || "Unassigned";
      totals.set(name, (totals.get(name) ?? 0) + entry.amount);
    });
    return Array.from(totals.entries())
      .map(([name, value]) => ({ name, value }))
      .sort((a, b) => b.value - a.value);
  }, [displayInvestmentEntries]);
  const allocationTotal = useMemo(
    () => allocationByAccount.reduce((sum, item) => sum + item.value, 0),
    [allocationByAccount],
  );
  const chartPalette = useMemo(
    () => [
      chartTheme.primary,
      chartTheme.secondary,
      chartTheme.accent,
      chartTheme.rose,
      chartTheme.amber,
      chartTheme.indigo,
    ],
    [chartTheme],
  );
  const formatAxisValue = useCallback(
    (value: number) => formatCurrency(value, displayCurrency).replace(/\.00$/, ""),
    [displayCurrency],
  );
  const investmentTrendOption = useMemo<EChartsOption>(
    () => ({
      color: [chartTheme.primary, chartTheme.secondary],
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      grid: { left: 8, right: 8, top: 24, bottom: 24, containLabel: true },
      tooltip: {
        trigger: "axis",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const items = Array.isArray(params) ? params : [params];
          const label = items[0]?.name ?? "";
          const value = typeof items[0]?.value === "number" ? items[0].value : 0;
          return `${label}<br/>${formatCurrency(value, displayCurrency)}`;
        },
      },
      xAxis: {
        type: "category",
        data: investmentLabels,
        axisLabel: { color: chartTheme.textMuted },
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisTick: { show: false },
      },
      yAxis: {
        type: "value",
        axisLabel: { color: chartTheme.textMuted, formatter: formatAxisValue },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          type: "bar",
          name: "Invested",
          data: monthlyInvestedSeries,
          barWidth: "45%",
          itemStyle: { borderRadius: [6, 6, 0, 0] },
        },
        {
          type: "line",
          name: "Trend",
          data: monthlyInvestedSeries,
          smooth: true,
          symbol: "circle",
          symbolSize: 6,
          lineStyle: { width: 2 },
        },
      ],
    }),
    [chartTheme, displayCurrency, formatAxisValue, investmentLabels, monthlyInvestedSeries],
  );
  const cumulativeOption = useMemo<EChartsOption>(
    () => ({
      color: [chartTheme.secondary],
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      grid: { left: 8, right: 8, top: 24, bottom: 24, containLabel: true },
      tooltip: {
        trigger: "axis",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const item = Array.isArray(params) ? params[0] : params;
          const label = item?.name ?? "";
          const value = typeof item?.value === "number" ? item.value : 0;
          return `${label}<br/>${formatCurrency(value, displayCurrency)}`;
        },
      },
      xAxis: {
        type: "category",
        data: investmentLabels,
        axisLabel: { color: chartTheme.textMuted },
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisTick: { show: false },
      },
      yAxis: {
        type: "value",
        axisLabel: { color: chartTheme.textMuted, formatter: formatAxisValue },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          type: "line",
          data: cumulativeInvestedSeries,
          smooth: true,
          symbol: "none",
          areaStyle: { opacity: 0.2 },
          lineStyle: { width: 2 },
        },
      ],
    }),
    [chartTheme, displayCurrency, formatAxisValue, investmentLabels, cumulativeInvestedSeries],
  );
  const allocationOption = useMemo<EChartsOption>(
    () => ({
      color: chartPalette,
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      tooltip: {
        trigger: "item",
        backgroundColor: chartTheme.tooltipBg,
        borderColor: chartTheme.grid,
        textStyle: { color: chartTheme.tooltipText, fontSize: 12 },
        formatter: (params) => {
          const value = typeof params?.value === "number" ? params.value : 0;
          return `${params?.name ?? ""}<br/>${formatCurrency(value, displayCurrency)}`;
        },
      },
      series: [
        {
          type: "pie",
          radius: ["58%", "88%"],
          center: ["50%", "50%"],
          data: allocationByAccount,
          label: { show: false },
          labelLine: { show: false },
        },
      ],
    }),
    [allocationByAccount, chartPalette, chartTheme, displayCurrency],
  );
  const handleInvestmentMonthClick = useCallback(
    (params: { dataIndex?: number }) => {
      const index = typeof params?.dataIndex === "number" ? params.dataIndex : -1;
      if (index < 0 || index >= investmentMonths.length) return;
      const monthKey = investmentMonths[index];
      setSelectedInvestmentMonthKey((prev) => (prev === monthKey ? null : monthKey));
    },
    [investmentMonths],
  );

  return (
    <div className="space-y-6">
      <GlassPanel
        variant="rose"
        title="Investments overview"
        subtitle="Accounts dedicated to long-term growth"
        actions={
          <div className="flex flex-wrap items-center gap-2 text-xs">
            <CurrencyPillSelector
              options={currencyOptions}
              value={displayCurrency}
              onChange={onCurrencyChange}
            />
            <button
              type="button"
              onClick={onAddInvestmentClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
            >
              <Sparkles className="h-4 w-4" /> + Investment
            </button>
          </div>
        }
      >
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <IncomeStatCard
            label="Invested (tracked)"
            value={formatCurrency(totalInvested, displayCurrency)}
            accent="bg-emerald-500/20 text-emerald-100"
            icon={PiggyBank}
          />
          <IncomeStatCard
            label="Month-to-date"
            value={formatCurrency(monthToDateInvested, displayCurrency)}
            accent="bg-cyan-500/20 text-cyan-100"
            icon={TrendingUp}
          />
          <IncomeStatCard
            label="Top account"
            value={topAccount}
            accent="bg-indigo-500/20 text-indigo-200"
            icon={Wallet2}
          />
          <IncomeStatCard
            label="Last investment"
            value={lastInvestmentDate}
            accent="bg-white/10 text-white"
            icon={Calendar}
          />
        </div>
        {investmentGoals.length > 0 && (
          <p className="mt-3 text-xs text-slate-200">
            Targeting {formatINR(totalTargets)} across {investmentGoals.length} goals.
          </p>
        )}
      </GlassPanel>

      <div className="grid gap-6 lg:grid-cols-2">
        <GlassPanel
          variant="graphite"
          title="Investment cadence"
          subtitle="Monthly contributions"
          actions={
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={investmentRange}
              onChange={(event) => setInvestmentRange(event.target.value as typeof investmentRange)}
            >
              <option value="6m">Last 6 months</option>
              <option value="12m">Last 12 months</option>
              <option value="ytd">Year to date</option>
            </select>
          }
        >
          <div className="space-y-2">
            <EChartsChart option={investmentTrendOption} height={240} onChartClick={handleInvestmentMonthClick} />
            <div className="flex flex-wrap items-center justify-between gap-2 text-[11px] text-slate-200">
              <span>Click a month to filter the log.</span>
              {selectedInvestmentMonthKey && (
                <button
                  type="button"
                  onClick={() => setSelectedInvestmentMonthKey(null)}
                  className="rounded-full border border-white/20 bg-white/10 px-3 py-1 uppercase tracking-[0.3em]"
                >
                  Clear {formatMonthLabel(new Date(monthKeyToTimestamp(selectedInvestmentMonthKey)).toISOString())}
                </button>
              )}
            </div>
          </div>
        </GlassPanel>
        <GlassPanel
          variant="aurora"
          title="Cumulative invested"
          subtitle="Running total over time"
          actions={
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={investmentRange}
              onChange={(event) => setInvestmentRange(event.target.value as typeof investmentRange)}
            >
              <option value="6m">Last 6 months</option>
              <option value="12m">Last 12 months</option>
              <option value="ytd">Year to date</option>
            </select>
          }
        >
          <EChartsChart option={cumulativeOption} height={240} onChartClick={handleInvestmentMonthClick} />
        </GlassPanel>
      </div>

      <GlassPanel variant="cobalt" title="Allocation by account" subtitle="Where contributions are landing">
        {allocationByAccount.length ? (
          <div className="flex w-full flex-col gap-4 md:flex-row md:items-start md:gap-6">
            <div className="flex items-center justify-center md:w-[320px] md:flex-shrink-0">
              <EChartsChart option={allocationOption} height={260} />
            </div>
            <div className="flex w-full flex-col gap-3 text-sm text-slate-200 md:min-w-0 md:flex-1">
              {allocationByAccount.map((row, index) => {
                const percent = allocationTotal > 0 ? Math.round((row.value / allocationTotal) * 100) : 0;
                return (
                  <div key={row.name} className="flex w-full items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-3 py-2">
                    <div className="flex items-center gap-2">
                      <span
                        className="h-3 w-3 rounded-full ring-2 ring-white/20"
                        style={{ backgroundColor: chartPalette[index % chartPalette.length] }}
                      />
                      <div>
                        <p className="text-white">{row.name}</p>
                        <p className="text-[11px] text-slate-300">{percent}% of total</p>
                      </div>
                    </div>
                    <span className="text-sm font-semibold text-white">{formatCurrency(row.value, displayCurrency)}</span>
                  </div>
                );
              })}
            </div>
          </div>
        ) : (
          <p className="text-sm text-slate-200">No investments logged yet.</p>
        )}
      </GlassPanel>

      <GlassPanel variant="cobalt" title="Investment log" subtitle="Contributions and tracked purchases">
        <div className="overflow-auto rounded-2xl border border-white/5">
          <table className="w-full min-w-[840px] text-left text-sm text-slate-200">
            <thead className="sticky top-0 bg-[color:var(--table-head-bg)] backdrop-blur">
              <tr className="table-head text-xs uppercase tracking-wider">
                <th className="px-3 py-2">Date</th>
                <th className="px-3 py-2">Account</th>
                <th className="px-3 py-2">Description</th>
                <th className="px-3 py-2">Amount</th>
                <th className="px-3 py-2">Note</th>
                <th className="px-3 py-2 text-center">Recurring</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-200/60 dark:divide-white/5">
              {displayInvestmentEntries.map((entry) => (
                <tr key={entry.id}>
                  <td className="px-3 py-3">{formatDate(entry.date)}</td>
                  <td className="px-3 py-3 font-medium text-white">{entry.accountName}</td>
                  <td className="px-3 py-3 text-xs text-slate-200">
                    <div className="flex flex-col gap-1">
                      <span>{entry.description}</span>
                      <TransactionKindChip kind="INVESTMENT" />
                    </div>
                  </td>
                  <td className="px-3 py-3 text-right">{formatCurrency(entry.amount, entry.currency)}</td>
                  <td className="px-3 py-3 text-xs text-slate-300">{entry.note ?? "—"}</td>
                  <td className="px-3 py-3 text-center">
                    <select
                      value={entry.recurrence ?? "NONE"}
                      onChange={(event) => onToggleRecurring(entry.id, event.target.value as Recurrence)}
                      className="rounded-full border border-white/20 bg-white/5 px-2 py-1 text-xs text-white"
                    >
                      {recurrenceOptions.map((option) => (
                        <option key={option} value={option}>
                          {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\\b\\w/g, (c) => c.toUpperCase())}
                        </option>
                      ))}
                    </select>
                  </td>
                </tr>
              ))}
              {!displayInvestmentEntries.length && (
                <tr>
                  <td className="px-3 py-4 text-sm text-slate-200" colSpan={4}>
                    Add your first investment to start tracking contributions.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </GlassPanel>
    </div>
  );
}

function AddInvestmentForm({
  accounts,
  onSubmit,
  onSubmitted,
}: {
  accounts: AccountItem[];
  onSubmit: (payload: {
    date: string;
    accountId: string | null;
    amount: number;
    note?: string;
    description?: string;
    recurrence?: Recurrence;
    recurrenceEndDate?: string | null;
    recurrenceCount?: number | null;
  }) => void;
  onSubmitted?: () => void;
}) {
  const today = new Date().toISOString().slice(0, 10);
  const [form, setForm] = useState({
    date: today,
    accountId: accounts[0]?.id ?? "",
    amount: "",
    note: "",
    description: "",
    recurrence: "NONE" as Recurrence,
    recurrenceEndDate: "",
    recurrenceCount: "",
  });
  const [showRecurrence, setShowRecurrence] = useState(false);
  const [descriptionTouched, setDescriptionTouched] = useState(false);
  useEffect(() => {
    if (!accounts.length) return;
    let cancelled = false;
    Promise.resolve().then(() => {
      if (cancelled) return;
      setForm((prev) => ({
        ...prev,
        accountId: accounts.find((account) => account.id === prev.accountId)?.id ?? accounts[0]?.id ?? "",
      }));
    });
    return () => {
      cancelled = true;
    };
  }, [accounts]);

  const handleChange = (event: ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) => {
    const { name, value } = event.target;
    const nextValue = value;
    if (name === "description") setDescriptionTouched(true);
    if (name === "recurrence") setShowRecurrence(true);
    setForm((prev) => ({ ...prev, [name]: nextValue }));
  };

  const descriptionSuggestion = useMemo(() => {
    const account = accounts.find((acct) => acct.id === form.accountId);
    const parts = [account?.name ?? "Investment", form.amount ? formatCurrency(Number(form.amount), account?.currency ?? "INR") : ""]
      .filter(Boolean)
      .join(" · ");
    return parts;
  }, [accounts, form.accountId, form.amount]);

  const handleSubmit = (event: FormEvent) => {
    event.preventDefault();
    const amountValue = Number(form.amount);
    if (!Number.isFinite(amountValue) || amountValue <= 0) return;
    onSubmit({
      date: form.date,
      accountId: form.accountId || null,
      amount: amountValue,
      note: form.note,
      description: descriptionTouched ? form.description : descriptionSuggestion || undefined,
      recurrence: form.recurrence,
      recurrenceEndDate: form.recurrenceEndDate || undefined,
      recurrenceCount: form.recurrenceCount ? Number(form.recurrenceCount) : undefined,
    });
    setForm((prev) => ({
      ...prev,
      amount: "",
      note: "",
      description: "",
      recurrence: "NONE",
      recurrenceEndDate: "",
      recurrenceCount: "",
    }));
    setShowRecurrence(false);
    setDescriptionTouched(false);
    onSubmitted?.();
  };

  return (
    <form className="grid gap-4 text-sm text-white" onSubmit={handleSubmit}>
      <div className="grid gap-3 md:grid-cols-3">
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Date</span>
          <input
            type="date"
            name="date"
            value={form.date}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            required
          />
        </label>
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Account</span>
          <select
            name="accountId"
            value={form.accountId}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          >
            {accounts.map((account) => (
              <option key={account.id} value={account.id}>
                {account.name} · {account.currency}
              </option>
            ))}
            <option value="">Unassigned</option>
          </select>
        </label>
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Amount</span>
          <input
            type="number"
            name="amount"
            value={form.amount}
            onChange={handleChange}
            min="0"
            step="1"
            inputMode="decimal"
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            required
          />
        </label>
      </div>
      <label className="flex flex-col gap-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Description</span>
        <input
          type="text"
          name="description"
          value={descriptionTouched ? form.description : descriptionSuggestion}
          onChange={handleChange}
          className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          placeholder="Auto-filled from account/amount — you can edit"
        />
      </label>
      <label className="flex flex-col gap-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Note</span>
        <textarea
          name="note"
          value={form.note}
          onChange={handleChange}
          rows={3}
          className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          placeholder="e.g., SIP contribution or ETF buy"
        />
      </label>
      <div className="flex flex-col gap-2 rounded-2xl border border-white/15 bg-white/5 px-3 py-3">
        <div className="flex items-center justify-between">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Recurrence</span>
          <button
            type="button"
            onClick={() =>
              setShowRecurrence((prev) => {
                const next = !prev;
                if (!next) {
                  setForm((f) => ({ ...f, recurrence: "NONE", recurrenceEndDate: "", recurrenceCount: "" }));
                }
                return next;
              })
            }
            className={`inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-semibold transition ${
              showRecurrence
                ? "border-emerald-300 bg-emerald-400/20 text-white shadow-[0_0_20px_rgba(52,211,153,0.35)]"
                : "border-white/20 bg-white/5 text-slate-300 hover:border-white/40"
            }`}
          >
            {showRecurrence ? "Hide options" : "Recurring"}
          </button>
        </div>
        {showRecurrence && (
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1 md:col-span-2">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Cadence</span>
              <select
                name="recurrence"
                value={form.recurrence}
                onChange={handleChange}
                className="w-full rounded-full border border-white/20 bg-white/10 px-3 py-2 text-xs text-white"
              >
                {recurrenceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\b\w/g, (c) => c.toUpperCase())}
                  </option>
                ))}
              </select>
            </label>
            {form.recurrence !== "NONE" && (
              <>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End after</span>
                  <input
                    type="number"
                    name="recurrenceCount"
                    value={form.recurrenceCount}
                    onChange={handleChange}
                    min="1"
                    step="1"
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="e.g., 6 occurrences"
                  />
                </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End on</span>
                  <input
                    type="date"
                    name="recurrenceEndDate"
                    value={form.recurrenceEndDate}
                    onChange={handleChange}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                  />
                </label>
              </>
            )}
          </div>
        )}
      </div>
      <div className="flex justify-end">
        <button
          type="submit"
          className="inline-flex items-center gap-2 rounded-full border border-white/25 bg-white/10 px-4 py-2 text-sm font-semibold text-white shadow-[0_8px_24px_rgba(0,0,0,0.35)] transition hover:border-white/50 hover:bg-white/15 disabled:cursor-not-allowed disabled:opacity-60"
          disabled={!accounts.length}
        >
          Save investment
        </button>
      </div>
    </form>
  );
}

function ExpensesSection({
  expenses,
  expenseCategories,
  onAddExpenseClick,
  onAttach,
  displayCurrency,
  displayTheme,
  currencyOptions,
  onCurrencyChange,
  onToggleRecurring,
}: {
  expenses: ExpenseEntry[];
  expenseCategories: MetadataCategory[];
  onAddExpenseClick: () => void;
  onAttach: (expenseId: string, file: File) => void;
  displayCurrency: string;
  displayTheme: "dark" | "light";
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  onToggleRecurring: (id: string, recurrence: Recurrence) => void;
}) {
  const [search, setSearch] = useState("");
  const [page, setPage] = useState(1);
  const [categoryFilter, setCategoryFilter] = useState("all");
  const [monthFilter, setMonthFilter] = useState(() => new Date().toISOString().slice(0, 7));
  const [accountFilter, setAccountFilter] = useState("all");
  const [chartCategoryFilter, setChartCategoryFilter] = useState<"all" | "top3">("all");
  const [budgetMonth, setBudgetMonth] = useState(() => new Date().toISOString().slice(0, 7));
  const [budgetRows, setBudgetRows] = useState<MonthlyBudgetEntry[]>([]);
  const [budgetDrafts, setBudgetDrafts] = useState<Record<string, string>>({});
  const [savingBudgets, setSavingBudgets] = useState(false);
  const [showBudget, setShowBudget] = useState(false);
  useEffect(() => {
    const controller = new AbortController();
    const loadBudgets = async () => {
      try {
        const params = new URLSearchParams({ month: budgetMonth, currency: displayCurrency });
        const response = await fetch(`/api/budgets?${params.toString()}`, { signal: controller.signal });
        if (!response.ok) {
          throw new Error("Failed to load budgets");
        }
        const data = await response.json();
        setBudgetRows(Array.isArray(data?.budgets) ? data.budgets : []);
      } catch (error) {
        if (controller.signal.aborted) return;
        console.error("Failed to load budgets", error);
      }
    };
    loadBudgets();
    return () => controller.abort();
  }, [budgetMonth, displayCurrency]);

  useEffect(() => {
    setBudgetDrafts({});
  }, [budgetMonth, displayCurrency]);
  type ExpenseSortKey =
    | "date"
    | "description"
    | "category"
    | "amount"
    | "goal"
    | "notes"
    | "attachment";
  const [sortState, setSortState] = useState<SortState<ExpenseSortKey>>({
    key: "date",
    direction: "desc",
  });
  const [uploadingId, setUploadingId] = useState<string | null>(null);
  const rowsPerPage = 8;
  const [chartTheme, setChartTheme] = useState({
    text: "rgba(246, 251, 255, 0.95)",
    textMuted: "rgba(181, 198, 255, 0.75)",
    primary: "rgba(56, 189, 248, 0.95)",
    secondary: "rgba(52, 211, 153, 0.95)",
    accent: "rgba(248, 113, 113, 0.95)",
    rose: "rgba(236, 72, 153, 0.9)",
    amber: "rgba(251, 191, 36, 0.9)",
    indigo: "rgba(129, 140, 248, 0.9)",
    grid: "rgba(148, 163, 184, 0.2)",
    surface: "rgba(255, 255, 255, 0.08)",
    tooltipBg: "rgba(6, 12, 31, 0.92)",
    tooltipText: "rgba(248, 250, 252, 0.95)",
  });
  useEffect(() => {
    const styles = getComputedStyle(document.documentElement);
    const readVar = (name: string, fallback: string) => {
      const value = styles.getPropertyValue(name).trim();
      return value || fallback;
    };
    setChartTheme({
      text: readVar("--chart-text", chartTheme.text),
      textMuted: readVar("--chart-text-muted", chartTheme.textMuted),
      primary: readVar("--chart-primary", chartTheme.primary),
      secondary: readVar("--chart-secondary", chartTheme.secondary),
      accent: readVar("--chart-accent", chartTheme.accent),
      rose: readVar("--chart-rose", chartTheme.rose),
      amber: readVar("--chart-amber", chartTheme.amber),
      indigo: readVar("--chart-indigo", chartTheme.indigo),
      grid: readVar("--chart-grid", chartTheme.grid),
      surface: readVar("--chart-surface", chartTheme.surface),
      tooltipBg: readVar("--chart-tooltip-bg", chartTheme.tooltipBg),
      tooltipText: readVar("--chart-tooltip-text", chartTheme.tooltipText),
    });
  }, [displayTheme]);

  const totalSpend = useMemo(() => expenses.reduce((sum, expense) => sum + expense.amount, 0), [expenses]);
  const avgTicket = useMemo(() => (expenses.length ? totalSpend / expenses.length : 0), [expenses, totalSpend]);
  const lastExpense = useMemo(
    () =>
      [...expenses].sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime())[0] ?? null,
    [expenses],
  );
  const topSubGroup = useMemo(() => {
    const tally = expenses.reduce<Record<string, number>>((acc, expense) => {
      acc[expense.category] = (acc[expense.category] ?? 0) + expense.amount;
      return acc;
    }, {});
    const sorted = Object.entries(tally).sort((a, b) => b[1] - a[1]);
    return sorted[0]?.[0] ?? "—";
  }, [expenses]);

  const categoryOptions = useMemo(
    () => {
      const active = expenseCategories.filter((category) => category.isActive !== false);
      if (active.length) {
        return ["all", ...Array.from(new Set(active.map((category) => category.name)))];
      }
      return ["all", ...new Set(expenses.map((expense) => expense.category))];
    },
    [expenseCategories, expenses],
  );
  const monthOptions = useMemo(() => {
    const options = new Map<string, string>();
    expenses.forEach((expense) => {
      if (!expense.date) return;
      const yearMonth = expense.date.slice(0, 7);
      const [year, month] = yearMonth.split("-").map(Number);
      if (!year || !month) return;
      if (!options.has(yearMonth)) {
        const label = new Date(year, month - 1, 1).toLocaleString("en-US", {
          month: "short",
          year: "numeric",
        });
        options.set(yearMonth, label);
      }
    });
    return [
      { value: "all", label: "All months" },
      ...Array.from(options.entries())
        .sort(([a], [b]) => b.localeCompare(a))
        .map(([value, label]) => ({ value, label })),
    ];
  }, [expenses]);
  const budgetMonthOptions = useMemo(() => {
    const now = new Date();
    return Array.from({ length: 15 }, (_, index) => {
      const date = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - 11 + index, 1));
      const value = date.toISOString().slice(0, 7);
      const label = date.toLocaleString("en-US", { month: "short", year: "numeric" });
      return { value, label };
    });
  }, []);
  const accountOptions = useMemo(() => {
    const names = new Set<string>();
    let hasUnassigned = false;
    expenses.forEach((expense) => {
      const name = expense.accountName?.trim();
      if (name) {
        names.add(name);
      } else {
        hasUnassigned = true;
      }
    });
    const sorted = Array.from(names).sort((a, b) => a.localeCompare(b));
    return [
      { value: "all", label: "All accounts" },
      ...(hasUnassigned ? [{ value: "unassigned", label: "Unassigned" }] : []),
      ...sorted.map((name) => ({ value: name, label: name })),
    ];
  }, [expenses]);
  const activeExpenseCategories = useMemo(
    () => expenseCategories.filter((category) => category.isActive !== false),
    [expenseCategories],
  );
  const groupOptions = useMemo(() => {
    const groups = new Set<string>();
    activeExpenseCategories.forEach((category) => {
      groups.add(category.group ?? deriveCategoryGroup(category.slug));
    });
    return Array.from(groups).sort((a, b) => a.localeCompare(b));
  }, [activeExpenseCategories]);
  const budgetsByGroup = useMemo(() => {
    const map = new Map<string, MonthlyBudgetEntry>();
    budgetRows.forEach((row) => {
      map.set(row.group, row);
    });
    return map;
  }, [budgetRows]);
  const categoryGroupByName = useMemo(() => {
    const map = new Map<string, string>();
    activeExpenseCategories.forEach((category) => {
      map.set(category.name, category.group ?? deriveCategoryGroup(category.slug));
    });
    return map;
  }, [activeExpenseCategories]);
  const spendByGroup = useMemo(() => {
    const totals: Record<string, number> = {};
    expenses.forEach((expense) => {
      if (expense.date.slice(0, 7) !== budgetMonth) return;
      const group = categoryGroupByName.get(expense.category) ?? "Other";
      totals[group] = (totals[group] ?? 0) + expense.amount;
    });
    return totals;
  }, [budgetMonth, categoryGroupByName, expenses]);
  const groupedBudgetRows = useMemo(() => {
    const rows = groupOptions.map((group) => {
      const budgetValue = budgetsByGroup.get(group)?.amount ?? 0;
      const spent = spendByGroup[group] ?? 0;
      return { group, budgetValue, spent };
    });
    const visible = rows.filter((row) => row.budgetValue > 0 || row.spent > 0);
    const sorted = visible.sort((a, b) => b.spent - a.spent);
    return chartCategoryFilter === "top3" ? sorted.slice(0, 3) : sorted;
  }, [budgetsByGroup, chartCategoryFilter, groupOptions, spendByGroup]);
  const spentForBudgetMonth = useMemo(
    () =>
      expenses.reduce((sum, expense) => {
        if (expense.date.slice(0, 7) !== budgetMonth) return sum;
        return sum + expense.amount;
      }, 0),
    [budgetMonth, expenses],
  );
  const budgetTotalForMonth = useMemo(
    () =>
      budgetRows
        .filter((row) => row.currency === displayCurrency)
        .reduce((sum, row) => sum + row.amount, 0),
    [budgetRows, displayCurrency],
  );
  const budgetRemaining = budgetTotalForMonth - spentForBudgetMonth;
  const budgetProgress =
    budgetTotalForMonth > 0 ? Math.min(100, (spentForBudgetMonth / budgetTotalForMonth) * 100) : 0;
  const budgetProgressWidth = budgetTotalForMonth > 0 ? budgetProgress : 100;
  const budgetProgressTone = budgetTotalForMonth > 0 ? "from-sky-300 to-rose-300" : "from-white/40 to-white/20";
  const filtered = useMemo(() => {
    const term = search.toLowerCase().trim();
    return expenses.filter((expense) => {
      if (categoryFilter !== "all" && expense.category !== categoryFilter) return false;
      if (monthFilter !== "all" && expense.date.slice(0, 7) !== monthFilter) return false;
      if (accountFilter !== "all") {
        const name = expense.accountName?.trim() ?? "";
        if (accountFilter === "unassigned") {
          if (name) return false;
        } else if (name !== accountFilter) {
          return false;
        }
      }
      if (!term) return true;
      return (
        expense.description.toLowerCase().includes(term) ||
        expense.category.toLowerCase().includes(term) ||
        expense.goal?.toLowerCase().includes(term)
      );
    });
  }, [expenses, search, categoryFilter, monthFilter, accountFilter]);

  const sorted = useMemo(() => {
    const data = [...filtered];
    data.sort((a, b) => {
      const key = sortState.key;
      if (key === "amount") {
        return sortState.direction === "asc" ? a.amount - b.amount : b.amount - a.amount;
      }
      if (key === "date") {
        const aTime = new Date(a.date).getTime();
        const bTime = new Date(b.date).getTime();
        return sortState.direction === "asc" ? aTime - bTime : bTime - aTime;
      }
      if (key === "attachment") {
        const aName = a.attachment?.name ?? "";
        const bName = b.attachment?.name ?? "";
        return sortState.direction === "asc" ? aName.localeCompare(bName) : bName.localeCompare(aName);
      }
      const aValue = String(a[key] ?? "");
      const bValue = String(b[key] ?? "");
      return sortState.direction === "asc"
        ? aValue.localeCompare(bValue)
        : bValue.localeCompare(aValue);
    });
    return data;
  }, [filtered, sortState]);

  const totalPages = Math.max(1, Math.ceil(sorted.length / rowsPerPage));
  const currentPage = Math.min(page, totalPages);
  const startIndex = (currentPage - 1) * rowsPerPage;
  const currentRows = sorted.slice(startIndex, startIndex + rowsPerPage);

  const handleSearch = (value: string) => {
    setSearch(value);
    setPage(1);
  };

  const handleSort = (key: ExpenseSortKey) => {
    setSortState((prev) =>
      prev.key === key ? { key, direction: prev.direction === "asc" ? "desc" : "asc" } : { key, direction: "asc" },
    );
    setPage(1);
  };

  const handleAttachmentUpload = async (event: ChangeEvent<HTMLInputElement>, expenseId: string) => {
    const file = event.target.files?.[0];
    event.target.value = "";
    if (!file) return;
    setUploadingId(expenseId);
    try {
      await onAttach(expenseId, file);
    } finally {
      setUploadingId(null);
    }
  };

  const handleBudgetDraftChange = (group: string, value: string) => {
    setBudgetDrafts((prev) => ({ ...prev, [group]: value }));
  };

  const handleSaveBudget = async (group: string) => {
    const raw = budgetDrafts[group] ?? "";
    const amount = Number(raw);
    if (!Number.isFinite(amount) || amount <= 0) return;
    try {
      const response = await fetch("/api/budgets", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          group,
          month: budgetMonth,
          amount,
          currency: displayCurrency,
        }),
      });
      const responseText = await response.text();
      const data = responseText ? JSON.parse(responseText) : null;
      console.info("Budget save response", { status: response.status, responseText, data });
      if (!response.ok) {
        console.error("Failed to save budget", { status: response.status, responseText, data });
        throw new Error(data?.error ?? responseText ?? "Failed to save budget");
      }
      if (data?.budget) {
        setBudgetRows((prev) => {
          const next = prev.filter(
            (row) => row.group !== data.budget.group || row.currency !== data.budget.currency,
          );
          return [...next, data.budget];
        });
      }
    } catch (error) {
      console.error("Failed to save budget", error);
    }
  };

  const handleClearBudget = async (group: string) => {
    const existing = budgetsByGroup.get(group);
    if (!existing) {
      setBudgetDrafts((prev) => ({ ...prev, [group]: "" }));
      return;
    }
    try {
      const response = await fetch("/api/budgets", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          group,
          month: budgetMonth,
          amount: 0,
          currency: displayCurrency,
        }),
      });
      const responseText = await response.text();
      const data = responseText ? JSON.parse(responseText) : null;
      if (!response.ok) throw new Error("Failed to clear budget");
      if (data?.budget) {
        setBudgetRows((prev) => {
          const next = prev.filter(
            (row) => row.group !== data.budget.group || row.currency !== data.budget.currency,
          );
          return [...next, data.budget];
        });
      }
      setBudgetDrafts((prev) => ({ ...prev, [group]: "" }));
    } catch (error) {
      console.error("Failed to clear budget", error);
    }
  };

  const handleSaveAllBudgets = async () => {
    const groupsToSave = Object.entries(budgetDrafts)
      .filter(([, value]) => Number(value) > 0)
      .map(([group]) => group);
    if (!groupsToSave.length) return;
    setSavingBudgets(true);
    try {
      await Promise.all(groupsToSave.map((group) => handleSaveBudget(group)));
    } finally {
      setSavingBudgets(false);
    }
  };

  const handleClearAllBudgets = async () => {
    const groups = new Set<string>([
      ...Array.from(budgetsByGroup.keys()),
      ...Object.keys(budgetDrafts),
    ]);
    if (!groups.size) return;
    setSavingBudgets(true);
    try {
      await Promise.all(Array.from(groups).map((group) => handleClearBudget(group)));
    } finally {
      setSavingBudgets(false);
    }
  };

  return (
    <div className="space-y-4">
      <GlassPanel
        variant="sunset"
        title="Expenses overview"
        subtitle="Personal spending snapshot"
        actions={
          <div className="flex flex-wrap items-center gap-2 text-xs">
            <CurrencyPillSelector
              options={currencyOptions}
              value={displayCurrency}
              onChange={onCurrencyChange}
            />
            <button
              type="button"
              onClick={() => setShowBudget(true)}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
            >
              <Target className="h-4 w-4" /> Budget
            </button>
            <button
              type="button"
              onClick={onAddExpenseClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
            >
              <Sparkles className="h-4 w-4" /> + Expense
            </button>
          </div>
        }
      >
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <IncomeStatCard
            label="Total spend"
            value={formatCurrency(totalSpend, displayCurrency)}
            accent="bg-rose-500/20 text-rose-100"
            icon={Wallet2}
          />
          <IncomeStatCard
            label="Top sub-group"
            value={topSubGroup}
            accent="bg-indigo-500/20 text-indigo-200"
            icon={ClipboardList}
          />
          <IncomeStatCard
            label="Avg ticket"
            value={formatCurrency(avgTicket, displayCurrency)}
            accent="bg-cyan-500/20 text-cyan-100"
            icon={BarChart2}
          />
          <IncomeStatCard
            label="Budget vs spent"
            value={
              budgetTotalForMonth > 0
                ? `${budgetRemaining >= 0 ? "Remaining" : "Over"} ${(
                    (Math.abs(budgetRemaining) / budgetTotalForMonth) *
                    100
                  ).toFixed(0)}%`
                : "Set budgets"
            }
            accent="bg-white/10 text-white"
            icon={ListChecks}
          />
        </div>
        {lastExpense && (
          <p className="mt-3 text-xs text-slate-200">
            Last entry · {formatDate(lastExpense.date)} · {lastExpense.description}
          </p>
        )}
      </GlassPanel>

      {showBudget && (
        <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 px-4 py-6 backdrop-blur">
          <div className="w-full max-w-4xl">
            <GlassPanel
              variant="graphite"
              title="Monthly budgets"
              subtitle="Per-group targets"
              actions={
                <div className="flex items-center gap-2">
                  <label className="flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white">
                    <span className="uppercase tracking-[0.3em] text-[10px] text-slate-300">Month</span>
                    <select
                      value={budgetMonth}
                      onChange={(event) => setBudgetMonth(event.target.value)}
                      className="bg-transparent text-white focus:outline-none"
                    >
                      {budgetMonthOptions.map((option) => (
                        <option key={option.value} value={option.value}>
                          {option.label}
                        </option>
                      ))}
                    </select>
                  </label>
                  <button
                    type="button"
                    onClick={handleClearAllBudgets}
                    disabled={savingBudgets}
                    className="rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs font-semibold text-white hover:border-white/40 disabled:opacity-60"
                  >
                    Clear
                  </button>
                  <button
                    type="button"
                    onClick={handleSaveAllBudgets}
                    disabled={savingBudgets}
                    className="rounded-full border border-emerald-300/60 bg-emerald-400/10 px-3 py-1 text-xs font-semibold text-white shadow-[0_0_20px_rgba(52,211,153,0.25)] transition hover:border-emerald-200 hover:bg-emerald-400/20 disabled:opacity-60"
                  >
                    Save
                  </button>
                  <button
                    type="button"
                    onClick={() => setShowBudget(false)}
                    className="rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs font-semibold text-white hover:border-white/40"
                  >
                    Close
                  </button>
                </div>
              }
            >
              <div className="max-h-[70vh] space-y-4 overflow-y-auto pr-1">
                <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                  <div className="flex flex-wrap items-center justify-between gap-3">
                    <div>
                      <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Budget cashflow</p>
                      <p className="text-lg font-semibold text-white">
                        {formatCurrency(spentForBudgetMonth, displayCurrency)}
                      </p>
                      <p className="text-[11px] text-slate-300">
                        {budgetTotalForMonth > 0
                          ? `of ${formatCurrency(budgetTotalForMonth, displayCurrency)} budget · ${budgetProgress.toFixed(0)}% used`
                          : "Set budgets to track monthly cashflow"}
                      </p>
                    </div>
                    {budgetTotalForMonth > 0 && (
                      <span
                        className={`rounded-full px-3 py-1 text-xs font-semibold ${
                          budgetRemaining >= 0 ? "bg-sky-400/20 text-sky-100" : "bg-amber-400/20 text-amber-100"
                        }`}
                      >
                        {budgetRemaining >= 0 ? "Remaining" : "Over"}{" "}
                        {formatCurrency(Math.abs(budgetRemaining), displayCurrency)}
                      </span>
                    )}
                  </div>
                  <div className="mt-3 h-2 rounded-full bg-white/10">
                    <div
                      className={`h-full rounded-full bg-gradient-to-r ${budgetProgressTone}`}
                      style={{ width: `${budgetProgressWidth}%` }}
                    />
                  </div>
                </div>
                {groupOptions.length ? (
                  groupOptions.map((group) => {
                    const budget = budgetsByGroup.get(group);
                    const spent = spendByGroup[group] ?? 0;
                    const budgetValue = budget?.amount ?? 0;
                    const remaining = budgetValue - spent;
                    const percent = budgetValue > 0 ? Math.min(100, (spent / budgetValue) * 100) : 0;
                    const draftValue = budgetDrafts[group] ?? (budgetValue > 0 ? String(budgetValue) : "");
                    return (
                      <div key={group} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                        <div className="flex flex-wrap items-start justify-between gap-3">
                          <div>
                            <div className="flex flex-wrap items-center gap-2">
                              <p className="text-sm font-semibold text-white">{group}</p>
                              <TransactionKindChip kind="EXPENSE" />
                            </div>
                            <p className="text-[11px] text-slate-300">
                              Spent {formatCurrency(spent, displayCurrency)} ·{" "}
                              {budgetValue > 0 ? `${percent.toFixed(0)}% used` : "No budget yet"}
                            </p>
                          </div>
                          <div className="flex flex-wrap items-center gap-2">
                            <input
                              type="number"
                              min="0"
                              step="0.01"
                              inputMode="decimal"
                              placeholder="0.00"
                              value={draftValue}
                              onChange={(event) => handleBudgetDraftChange(group, event.target.value)}
                              className="w-28 rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white focus:outline-none"
                            />
                          </div>
                        </div>
                        <div className="mt-2 flex items-center justify-between text-[11px] text-slate-200">
                          <span>
                            Budget {formatCurrency(budgetValue, displayCurrency)}
                          </span>
                          <span className={remaining >= 0 ? "text-sky-200" : "text-amber-200"}>
                            {remaining >= 0 ? "Remaining" : "Over"} {formatCurrency(Math.abs(remaining), displayCurrency)}
                          </span>
                        </div>
                      </div>
                    );
                  })
                ) : (
                  <p className="text-xs text-slate-300">No expense groups available.</p>
                )}
              </div>
            </GlassPanel>
          </div>
        </div>
      )}

      <GlassPanel
        variant="cobalt"
        title="Expense category breakdown"
        subtitle="Budget vs spend by group"
        actions={
          <select
            className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
            value={chartCategoryFilter}
            onChange={(event) => setChartCategoryFilter(event.target.value as typeof chartCategoryFilter)}
          >
            <option value="all">All</option>
            <option value="top3">Top 3</option>
          </select>
        }
      >
        <div className="space-y-3">
          <div className="rounded-2xl border border-white/10 bg-white/5 px-3 py-2.5">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Budget cashflow</p>
                <p className="text-base font-semibold text-white">
                  {formatCurrency(spentForBudgetMonth, displayCurrency)}
                </p>
                <p className="text-[11px] text-slate-300">
                  {budgetTotalForMonth > 0
                    ? `of ${formatCurrency(budgetTotalForMonth, displayCurrency)} budget · ${budgetProgress.toFixed(0)}% used`
                    : "Set budgets to track monthly cashflow"}
                </p>
              </div>
              {budgetTotalForMonth > 0 && (
                <span className={`rounded-full px-3 py-1 text-xs font-semibold ${
                  budgetRemaining >= 0 ? "bg-sky-400/20 text-sky-100" : "bg-amber-400/20 text-amber-100"
                }`}
                >
                  {budgetRemaining >= 0 ? "Remaining" : "Over"} {formatCurrency(Math.abs(budgetRemaining), displayCurrency)}
                </span>
              )}
            </div>
            <div className="mt-2 h-1.5 rounded-full bg-white/10">
              <div
                className={`h-full rounded-full bg-gradient-to-r ${budgetProgressTone}`}
                style={{ width: `${budgetProgressWidth}%` }}
              />
            </div>
          </div>
          <div className="grid gap-3 text-sm text-white lg:grid-cols-2">
            {groupedBudgetRows.length ? (
              groupedBudgetRows.map((row) => {
                const maxValue = Math.max(row.budgetValue, row.spent, 1);
                const budgetWidth = (row.budgetValue / maxValue) * 100;
                const spentWidth = (row.spent / maxValue) * 100;
                return (
                  <div key={row.group} className="rounded-2xl border border-white/10 bg-white/5 px-3 py-2">
                    <div className="flex items-center justify-between gap-3">
                      <div className="flex items-center gap-2">
                        <p className="font-semibold">{row.group}</p>
                        <TransactionKindChip kind="EXPENSE" />
                      </div>
                      <p className="text-xs text-slate-200">
                        {formatCurrency(row.spent, displayCurrency)} spent
                      </p>
                    </div>
                    <div className="mt-2 space-y-1.5 text-[11px] text-slate-300">
                      <div className="flex items-center gap-3">
                        <span className="w-12 uppercase tracking-[0.2em]">Budget</span>
                        <div className="h-1.5 flex-1 rounded-full bg-white/10">
                          <div
                            className="h-full rounded-full bg-sky-300/70"
                            style={{ width: `${budgetWidth}%` }}
                          />
                        </div>
                        <span className="w-14 text-right text-slate-200">
                          {formatCurrency(row.budgetValue, displayCurrency)}
                        </span>
                      </div>
                      <div className="flex items-center gap-3">
                        <span className="w-12 uppercase tracking-[0.2em]">Spent</span>
                        <div className="h-1.5 flex-1 rounded-full bg-white/10">
                          <div
                            className="h-full rounded-full bg-rose-300/70"
                            style={{ width: `${spentWidth}%` }}
                          />
                        </div>
                        <span className="w-14 text-right text-slate-200">
                          {formatCurrency(row.spent, displayCurrency)}
                        </span>
                      </div>
                    </div>
                  </div>
                );
              })
            ) : (
              <p className="text-xs text-slate-300">No budgets or spend for this month.</p>
            )}
          </div>
        </div>
      </GlassPanel>

      <GlassPanel variant="cobalt" title="Expenses" subtitle="Track every personal spend">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-3 text-sm text-slate-200">
          <p>Logged expenses: {expenses.length}</p>
          <button
            type="button"
            onClick={onAddExpenseClick}
            className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
          >
            <Sparkles className="h-4 w-4" /> + Expense
          </button>
        </div>
        <div className="mb-4 flex flex-wrap gap-3 text-xs text-slate-200">
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Month</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={monthFilter}
              onChange={(event) => {
                setMonthFilter(event.target.value);
                setPage(1);
              }}
            >
              {monthOptions.map((option) => (
                <option key={option.value} value={option.value} className="bg-slate-900">
                  {option.label}
                </option>
              ))}
            </select>
          </label>
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Category</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={categoryFilter}
              onChange={(event) => {
                setCategoryFilter(event.target.value);
                setPage(1);
              }}
            >
              {categoryOptions.map((category) => (
                <option key={category} value={category}>
                  {category === "all" ? "All" : category}
                </option>
              ))}
            </select>
          </label>
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Account</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={accountFilter}
              onChange={(event) => {
                setAccountFilter(event.target.value);
                setPage(1);
              }}
            >
              {accountOptions.map((option) => (
                <option key={option.value} value={option.value} className="bg-slate-900">
                  {option.label}
                </option>
              ))}
            </select>
          </label>
        </div>
        <TableToolbar
          search={search}
          onSearch={handleSearch}
          page={currentPage}
          totalPages={totalPages}
          onPrev={() => setPage((prev) => Math.max(1, prev - 1))}
          onNext={() => setPage((prev) => Math.min(totalPages, prev + 1))}
          placeholder="Search description, payer, project"
        />
        <div className="overflow-auto rounded-2xl border border-white/5">
          <table className="w-full min-w-[720px] text-left text-sm text-slate-200">
            <thead className="sticky top-0 bg-[color:var(--table-head-bg)] backdrop-blur">
              <tr className="table-head text-xs uppercase tracking-wider">
                <th className="px-3 py-2">
                  <SortableHeader label="Date" sortKey="date" sortState={sortState} onSort={handleSort} />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Description"
                    sortKey="description"
                    sortState={sortState}
                    onSort={handleSort}
                  />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Category"
                    sortKey="category"
                    sortState={sortState}
                    onSort={handleSort}
                  />
                </th>
                <th className="px-3 py-2 text-right">
                  <SortableHeader label="Amount" sortKey="amount" sortState={sortState} onSort={handleSort} />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader label="Goal" sortKey="goal" sortState={sortState} onSort={handleSort} />
                </th>
              <th className="px-3 py-2">
                <SortableHeader label="Notes" sortKey="notes" sortState={sortState} onSort={handleSort} />
              </th>
              <th className="px-3 py-2">
                <SortableHeader label="Attachment" sortKey="attachment" sortState={sortState} onSort={handleSort} />
              </th>
              <th className="px-3 py-2 text-center">Recurring</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-200/60 dark:divide-white/5">
            {currentRows.map((expense) => (
              <tr key={expense.id}>
                  <td className="px-3 py-3">{formatDate(expense.date)}</td>
                  <td className="px-3 py-3">
                    <div className="flex flex-col gap-1">
                      <span className="font-medium text-white">{expense.description}</span>
                      <TransactionKindChip kind="EXPENSE" />
                    </div>
                  </td>
                  <td className="px-3 py-3">{expense.category}</td>
                  <td className="px-3 py-3 text-right">{formatCurrency(expense.amount, displayCurrency)}</td>
                  <td className="px-3 py-3 text-xs text-slate-300">{expense.goal ?? "—"}</td>
                  <td className="px-3 py-3 text-xs text-slate-300">{expense.notes ?? "—"}</td>
                <td className="px-3 py-3 text-xs text-slate-300">
                  {expense.attachment ? (
                    <a
                      href={expense.attachment.url}
                      target="_blank"
                      rel="noreferrer"
                      className="text-cyan-300 underline-offset-2 hover:underline"
                    >
                      {expense.attachment.name}
                    </a>
                  ) : (
                    <div className="flex items-center gap-2">
                      <label className="inline-flex cursor-pointer items-center gap-2 rounded-full border border-white/20 bg-white/5 px-3 py-1 text-[11px] uppercase tracking-[0.2em] text-slate-200 hover:border-white/40">
                        <FileUp className="h-3.5 w-3.5" />
                        {uploadingId === expense.id ? "Attaching…" : "Attach"}
                        <input
                          type="file"
                          className="hidden"
                          onChange={(event) => void handleAttachmentUpload(event, expense.id)}
                          disabled={uploadingId === expense.id}
                        />
                      </label>
                    </div>
                  )}
                </td>
                <td className="px-3 py-3 text-center">
                  <select
                    value={expense.recurrence ?? "NONE"}
                    onChange={(event) => onToggleRecurring(expense.id, event.target.value as Recurrence)}
                    className="rounded-full border border-white/20 bg-white/5 px-2 py-1 text-xs text-white"
                  >
                    {recurrenceOptions.map((option) => (
                      <option key={option} value={option}>
                        {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\b\w/g, (c) => c.toUpperCase())}
                      </option>
                    ))}
                  </select>
                </td>
              </tr>
            ))}
            </tbody>
          </table>
        </div>
      </GlassPanel>
    </div>
  );
}

/* Payments section removed (not relevant for personal expenses app).
function PaymentsSection({
  transfers,
  vendorPayments,
  onAddPaymentClick,
}: {
  transfers: TransferRecord[];
  vendorPayments: VendorPaymentRecord[];
  onAddPaymentClick: () => void;
}) {
  type TransferSortKey = keyof TransferRecord;
  type VendorSortKey = "dueDate" | "vendor" | "service" | "amount" | "status" | "from";
  const TRANSFER_PAGE_SIZE = 6;
  const VENDOR_PAGE_SIZE = 5;
  const [search, setSearch] = useState("");
  const [sortState, setSortState] = useState<SortState<TransferSortKey>>({
    key: "date",
    direction: "desc",
  });
  const [page, setPage] = useState(1);
  const [fromFilter, setFromFilter] = useState("all");
  const [toFilter, setToFilter] = useState("all");
  const fromOptions = useMemo(
    () => ["all", ...new Set(transfers.map((transfer) => transfer.from))],
    [transfers],
  );
  const toOptions = useMemo(
    () => ["all", ...new Set(transfers.map((transfer) => transfer.to))],
    [transfers],
  );
  const [vendorSearch, setVendorSearch] = useState("");
  const [vendorStatusFilter, setVendorStatusFilter] = useState("all");
  const [vendorPage, setVendorPage] = useState(1);
  const [vendorSortState, setVendorSortState] = useState<SortState<VendorSortKey>>({
    key: "dueDate",
    direction: "asc",
  });
  const vendorStatusOptions = useMemo(
    () => ["all", ...new Set(vendorPayments.map((payment) => payment.status))],
    [vendorPayments],
  );

  const filtered = useMemo(() => {
    const term = search.toLowerCase().trim();
    return transfers.filter((transfer) => {
      if (fromFilter !== "all" && transfer.from !== fromFilter) return false;
      if (toFilter !== "all" && transfer.to !== toFilter) return false;
      if (!term) return true;
      const dateLabel = formatMonthLabel(transfer.date).toLowerCase();
      const recordedLabel = formatDate(transfer.recordedOn).toLowerCase();
      return (
        dateLabel.includes(term) ||
        recordedLabel.includes(term) ||
        transfer.from.toLowerCase().includes(term) ||
        transfer.to.toLowerCase().includes(term)
      );
    });
  }, [search, fromFilter, toFilter, transfers]);

  const sorted = useMemo(() => {
    const data = [...filtered];
    data.sort((a, b) => {
      if (sortState.key === "amount") {
        return sortState.direction === "asc" ? a.amount - b.amount : b.amount - a.amount;
      }
      if (sortState.key === "date" || sortState.key === "recordedOn") {
        const aTime = new Date(a[sortState.key]).getTime();
        const bTime = new Date(b[sortState.key]).getTime();
        return sortState.direction === "asc" ? aTime - bTime : bTime - aTime;
      }
      const aVal = String(a[sortState.key] ?? "");
      const bVal = String(b[sortState.key] ?? "");
      return sortState.direction === "asc"
        ? aVal.localeCompare(bVal)
        : bVal.localeCompare(aVal);
    });
    return data;
  }, [filtered, sortState]);

  const vendorFiltered = useMemo(() => {
    const term = vendorSearch.toLowerCase().trim();
    return vendorPayments.filter((payment) => {
      if (vendorStatusFilter !== "all" && payment.status !== vendorStatusFilter) return false;
      if (!term) return true;
      return (
        payment.vendor.toLowerCase().includes(term) ||
        payment.service.toLowerCase().includes(term) ||
        payment.method.toLowerCase().includes(term) ||
        payment.reference.toLowerCase().includes(term) ||
        payment.from.toLowerCase().includes(term)
      );
    });
  }, [vendorSearch, vendorStatusFilter, vendorPayments]);

  const vendorSorted = useMemo(() => {
    const data = [...vendorFiltered];
    data.sort((a, b) => {
      const key = vendorSortState.key;
      if (key === "amount") {
        return vendorSortState.direction === "asc" ? a.amount - b.amount : b.amount - a.amount;
      }
      if (key === "dueDate") {
        const aTime = new Date(a.dueDate).getTime();
        const bTime = new Date(b.dueDate).getTime();
        return vendorSortState.direction === "asc" ? aTime - bTime : bTime - aTime;
      }
      return vendorSortState.direction === "asc"
        ? String(a[key]).localeCompare(String(b[key]))
        : String(b[key]).localeCompare(String(a[key]));
    });
    return data;
  }, [vendorFiltered, vendorSortState]);

  const totalPages = Math.max(1, Math.ceil(sorted.length / TRANSFER_PAGE_SIZE));
  const currentPage = Math.min(page, totalPages);
  const start = (currentPage - 1) * TRANSFER_PAGE_SIZE;
  const currentRows = sorted.slice(start, start + TRANSFER_PAGE_SIZE);
  const vendorTotalPages = Math.max(1, Math.ceil(vendorSorted.length / VENDOR_PAGE_SIZE));
  const vendorCurrentPage = Math.min(vendorPage, vendorTotalPages);
  const vendorStart = (vendorCurrentPage - 1) * VENDOR_PAGE_SIZE;
  const vendorRows = vendorSorted.slice(vendorStart, vendorStart + VENDOR_PAGE_SIZE);

  const handleSort = (key: TransferSortKey) => {
    setSortState((prev) =>
      prev.key === key
        ? { key, direction: prev.direction === "asc" ? "desc" : "asc" }
        : { key, direction: "asc" },
    );
    setPage(1);
  };

  const handleSearch = (value: string) => {
    setSearch(value);
    setPage(1);
  };

  const handleVendorSort = (key: VendorSortKey) => {
    setVendorSortState((prev) =>
      prev.key === key
        ? { key, direction: prev.direction === "asc" ? "desc" : "asc" }
        : { key, direction: "asc" },
    );
    setVendorPage(1);
  };

  const handleVendorSearch = (value: string) => {
    setVendorSearch(value);
    setVendorPage(1);
  };

  return (
    <div className="space-y-6">
      <GlassPanel variant="sunset" title="Payments Between Floors" subtitle="Keeps Final Balance sheet in sync">
        <div className="mb-3 flex flex-wrap items-center justify-between gap-3 text-xs text-slate-200">
          <div className="flex flex-wrap gap-3">
            <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
              <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">From</span>
              <select
                className="bg-transparent text-white focus:outline-none"
                value={fromFilter}
                onChange={(event) => {
                  setFromFilter(event.target.value);
                  setPage(1);
                }}
              >
                {fromOptions.map((option) => (
                  <option key={option} value={option}>
                    {option === "all" ? "All" : option}
                  </option>
                ))}
              </select>
            </label>
            <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
              <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">To</span>
              <select
                className="bg-transparent text-white focus:outline-none"
                value={toFilter}
                onChange={(event) => {
                  setToFilter(event.target.value);
                  setPage(1);
                }}
              >
                {toOptions.map((option) => (
                  <option key={option} value={option}>
                    {option === "all" ? "All" : option}
                  </option>
                ))}
              </select>
            </label>
          </div>
          <button
            type="button"
            onClick={onAddPaymentClick}
            className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
          >
            <Wallet2 className="h-4 w-4" /> + Payment
          </button>
        </div>
        <TableToolbar
          search={search}
          onSearch={handleSearch}
          page={currentPage}
          totalPages={totalPages}
          onPrev={() => setPage((prev) => Math.max(1, prev - 1))}
          onNext={() => setPage((prev) => Math.min(totalPages, prev + 1))}
          placeholder="Search date, payer or receiver"
        />
        <div className="overflow-x-auto rounded-2xl border border-white/5">
          <table className="w-full min-w-[600px] text-left text-sm text-slate-200">
            <thead className="sticky top-0 bg-[color:var(--table-head-bg)] backdrop-blur">
              <tr className="text-xs uppercase tracking-wider text-slate-400">
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Date"
                    sortKey="date"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as TransferSortKey)}
                  />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="From"
                    sortKey="from"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as TransferSortKey)}
                  />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="To"
                    sortKey="to"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as TransferSortKey)}
                  />
                </th>
                <th className="px-3 py-2 text-right">
                  <SortableHeader
                    label="Amount"
                    sortKey="amount"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as TransferSortKey)}
                  />
                </th>
                <th className="px-3 py-2">Recorded On</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-200/60 dark:divide-white/5">
              {currentRows.map((payment) => (
                <tr key={payment.id}>
                  <td className="px-3 py-3 font-medium text-white">{formatMonthLabel(payment.date)}</td>
                  <td className="px-3 py-3">{payment.from}</td>
                  <td className="px-3 py-3">{payment.to}</td>
                  <td className="px-3 py-3 text-right">{formatINR(payment.amount)}</td>
                  <td className="px-3 py-3 text-xs text-slate-300">{formatDate(payment.recordedOn)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <div className="mt-3 flex items-center gap-2 text-xs text-slate-300">
          <Info className="h-4 w-4" /> Auto-reminds every 30 days or when imbalance is &gt; ₹5,000.
        </div>
      </GlassPanel>

      <GlassPanel variant="graphite" title="Payments to Vendors" subtitle="Track AMC, cleaning and utility payouts">
        <div className="mb-3 flex flex-wrap items-center justify-between gap-3 text-xs text-slate-200">
          <div className="flex flex-wrap gap-3">
            <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
              <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Status</span>
              <select
                className="bg-transparent text-white focus:outline-none"
                value={vendorStatusFilter}
                onChange={(event) => {
                  setVendorStatusFilter(event.target.value);
                  setVendorPage(1);
                }}
              >
                {vendorStatusOptions.map((option) => (
                  <option key={option} value={option}>
                    {option === "all" ? "All" : option}
                  </option>
                ))}
              </select>
            </label>
          </div>
          <button
            type="button"
            onClick={onAddPaymentClick}
            className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
          >
            <Wallet2 className="h-4 w-4" /> + Payment
          </button>
        </div>
        <TableToolbar
          search={vendorSearch}
          onSearch={handleVendorSearch}
          page={vendorCurrentPage}
          totalPages={vendorTotalPages}
          onPrev={() => setVendorPage((prev) => Math.max(1, prev - 1))}
          onNext={() => setVendorPage((prev) => Math.min(vendorTotalPages, prev + 1))}
          placeholder="Search vendor, service, reference"
        />
        <div className="overflow-x-auto rounded-2xl border border-white/5">
            <table className="w-full min-w-[650px] text-left text-sm text-slate-200">
              <thead className="sticky top-0 bg-[color:var(--table-head-bg)] backdrop-blur">
                <tr className="text-xs uppercase tracking-wider text-slate-400">
                  <th className="px-3 py-2">
                    <SortableHeader
                      label="Due"
                      sortKey="dueDate"
                      sortState={vendorSortState}
                      onSort={(key) => handleVendorSort(key as VendorSortKey)}
                    />
                  </th>
                  <th className="px-3 py-2">
                    <SortableHeader
                      label="Vendor"
                      sortKey="vendor"
                      sortState={vendorSortState}
                      onSort={(key) => handleVendorSort(key as VendorSortKey)}
                    />
                  </th>
                  <th className="px-3 py-2">
                    <SortableHeader
                      label="From"
                      sortKey="from"
                      sortState={vendorSortState}
                      onSort={(key) => handleVendorSort(key as VendorSortKey)}
                    />
                  </th>
                  <th className="px-3 py-2">
                    <SortableHeader
                      label="Service"
                      sortKey="service"
                      sortState={vendorSortState}
                    onSort={(key) => handleVendorSort(key as VendorSortKey)}
                  />
                </th>
                <th className="px-3 py-2 text-right">
                  <SortableHeader
                    label="Amount"
                    sortKey="amount"
                    sortState={vendorSortState}
                    onSort={(key) => handleVendorSort(key as VendorSortKey)}
                  />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Status"
                    sortKey="status"
                    sortState={vendorSortState}
                    onSort={(key) => handleVendorSort(key as VendorSortKey)}
                  />
                </th>
              </tr>
            </thead>
              <tbody className="divide-y divide-slate-200/60 dark:divide-white/5">
                {vendorRows.map((payment) => (
                  <tr key={payment.id}>
                    <td className="px-3 py-3 font-medium text-white">{formatDate(payment.dueDate)}</td>
                    <td className="px-3 py-3">
                      <p className="font-medium text-white">{payment.vendor}</p>
                      <p className="text-xs text-slate-400">
                        {payment.method} • {payment.reference}
                      </p>
                    </td>
                    <td className="px-3 py-3 text-sm text-slate-200">{payment.from}</td>
                    <td className="px-3 py-3 text-sm">
                      <p>{payment.service}</p>
                      <p className="text-xs text-slate-400">Invoice {formatDate(payment.invoiceDate)}</p>
                    </td>
                  <td className="px-3 py-3 text-right text-white">{formatINR(payment.amount)}</td>
                  <td className="px-3 py-3">
                    <StatusBadge label={payment.status} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <div className="mt-3 flex items-center gap-2 text-xs text-slate-300">
          <Info className="h-4 w-4" /> Includes AMC, utilities and upkeep vendors with reminders 5 days before due.
        </div>
      </GlassPanel>
    </div>
  );
}
*/

function LedgerSection({
  entries,
  onAddExpenseClick,
  onAddIncomeClick,
  onAddInvestmentClick,
  onAddTransferClick,
  onAddRemittanceClick,
  onAddIngestionClick,
  onEditEntry,
  onDeleteEntry,
  currencyOptions,
  displayCurrency,
  onCurrencyChange,
}: {
  entries: LedgerTableRow[];
  onAddExpenseClick: () => void;
  onAddIncomeClick: () => void;
  onAddInvestmentClick: () => void;
  onAddTransferClick: () => void;
  onAddRemittanceClick: () => void;
  onAddIngestionClick: () => void;
  onEditEntry: (entry: LedgerTableRow) => void;
  onDeleteEntry: (entry: LedgerTableRow) => void;
  currencyOptions: string[];
  displayCurrency: string;
  onCurrencyChange: (currency: string) => void;
}) {
  type LedgerSortKey =
    | "dateValue"
    | "description"
    | "category"
    | "paidBy"
    | "currency"
    | "amount";
  const [search, setSearch] = useState("");
  const [sortState, setSortState] = useState<SortState<LedgerSortKey>>({
    key: "dateValue",
    direction: "desc",
  });
  const [page, setPage] = useState(1);
  const [categoryFilter, setCategoryFilter] = useState("all");
  const [paidByFilter, setPaidByFilter] = useState("all");
  const [kindFilter, setKindFilter] = useState<"all" | LedgerTableRow["kind"]>("all");
  const [monthFilter, setMonthFilter] = useState("all");
  const [pendingDelete, setPendingDelete] = useState<LedgerTableRow | null>(null);
  const categoryOptions = useMemo(
    () => ["all", ...new Set(entries.map((entry) => entry.category))],
    [entries],
  );
  const paidByOptions = useMemo(
    () => ["all", ...new Set(entries.map((entry) => entry.paidBy))],
    [entries],
  );
  const kindOptions = useMemo(
    () => ["all", ...new Set(entries.map((entry) => entry.kind))] as const,
    [entries],
  );
  const monthOptions = useMemo(() => {
    const options = new Map<string, string>();
    entries.forEach((entry) => {
      const year = entry.dateValue.getFullYear();
      const monthIndex = entry.dateValue.getMonth();
      const key = `${year}-${String(monthIndex + 1).padStart(2, "0")}`;
      if (!options.has(key)) {
        const label = new Date(year, monthIndex, 1).toLocaleString("en-US", {
          month: "short",
          year: "numeric",
        });
        options.set(key, label);
      }
    });
    return [
      { value: "all", label: "All months" },
      ...Array.from(options.entries())
        .sort(([a], [b]) => b.localeCompare(a))
        .map(([value, label]) => ({ value, label })),
    ];
  }, [entries]);

  const filtered = useMemo(() => {
    const term = search.toLowerCase().trim();
    return entries.filter((entry) => {
      if (kindFilter !== "all" && entry.kind !== kindFilter) return false;
      if (monthFilter !== "all") {
        const entryKey = `${entry.dateValue.getFullYear()}-${String(entry.dateValue.getMonth() + 1).padStart(2, "0")}`;
        if (entryKey !== monthFilter) return false;
      }
      if (categoryFilter !== "all" && entry.category !== categoryFilter) return false;
      if (paidByFilter !== "all" && entry.paidBy !== paidByFilter) return false;
      if (!term) return true;
      return (
        entry.description.toLowerCase().includes(term) ||
        entry.category.toLowerCase().includes(term) ||
        entry.notes?.toLowerCase().includes(term) ||
        entry.paidBy.toLowerCase().includes(term)
      );
    });
  }, [entries, search, kindFilter, monthFilter, categoryFilter, paidByFilter]);

  const sorted = useMemo(() => {
    const data = [...filtered];
    data.sort((a, b) => {
      const key = sortState.key;
      if (key === "dateValue") {
        return sortState.direction === "asc"
          ? a.dateValue.getTime() - b.dateValue.getTime()
          : b.dateValue.getTime() - a.dateValue.getTime();
      }
      if (key === "amount") {
        return sortState.direction === "asc" ? a[key] - b[key] : b[key] - a[key];
      }
      return sortState.direction === "asc"
        ? String(a[key]).localeCompare(String(b[key]))
        : String(b[key]).localeCompare(String(a[key]));
    });
    return data;
  }, [filtered, sortState]);

  const totalPages = Math.max(1, Math.ceil(sorted.length / PAGE_SIZE));
  const currentPage = Math.min(page, totalPages);
  const start = (currentPage - 1) * PAGE_SIZE;
  const currentRows = sorted.slice(start, start + PAGE_SIZE);

  const handleSort = (key: LedgerSortKey) => {
    setSortState((prev) =>
      prev.key === key
        ? { key, direction: prev.direction === "asc" ? "desc" : "asc" }
        : { key, direction: "asc" },
    );
    setPage(1);
  };

  const handleSearch = (value: string) => {
    setSearch(value);
    setPage(1);
  };

  return (
    <GlassPanel
      variant="midnight"
      title="Ledger"
      subtitle="Personal expense log with account and currency context"
      actions={
        <div className="flex items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1 text-xs text-white">
          <span className="uppercase tracking-[0.3em] text-[10px] text-slate-300">Currency</span>
          <CurrencyPillSelector options={currencyOptions} value={displayCurrency} onChange={onCurrencyChange} />
        </div>
      }
      className="flex min-h-[70vh] flex-col"
    >
      <div className="flex h-full flex-col">
        <div className="mb-4 flex flex-col gap-2 text-xs text-slate-200">
          <div className="flex flex-wrap items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1">
            <span className="text-[11px] uppercase tracking-[0.3em] text-slate-400">Quick actions</span>
            <span className="hidden h-4 w-px bg-white/15 sm:inline-block" />
            <button
              type="button"
              onClick={onAddExpenseClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-white hover:border-white/50"
            >
              <ClipboardList className="h-3.5 w-3.5" /> + Expense
            </button>
            <button
              type="button"
              onClick={onAddIncomeClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-white hover:border-white/50"
            >
              <PiggyBank className="h-3.5 w-3.5" /> + Income
            </button>
            <button
              type="button"
              onClick={onAddInvestmentClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-white hover:border-white/50"
            >
              <TrendingUp className="h-3.5 w-3.5" /> + Investment
            </button>
            <button
              type="button"
              onClick={onAddTransferClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-white hover:border-white/50"
            >
              <ArrowLeftRight className="h-3.5 w-3.5" /> + Transfer
            </button>
            <button
              type="button"
              onClick={onAddRemittanceClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-white hover:border-white/50"
            >
              <ArrowLeftRight className="h-3.5 w-3.5" /> + Remittance
            </button>
            <button
              type="button"
              onClick={onAddIngestionClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-white hover:border-white/50"
            >
              <FileUp className="h-3.5 w-3.5" /> Ingestion
            </button>
          </div>
        </div>
        <div className="mb-3 flex flex-wrap gap-3 text-xs text-slate-200">
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Type</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={kindFilter}
              onChange={(event) => {
                setKindFilter(event.target.value as typeof kindFilter);
                setPage(1);
              }}
            >
              {kindOptions.map((option) => (
                <option key={option} value={option} className="bg-slate-900">
                  {option === "all" ? "All" : option}
                </option>
              ))}
            </select>
          </label>
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Month</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={monthFilter}
              onChange={(event) => {
                setMonthFilter(event.target.value);
                setPage(1);
              }}
            >
              {monthOptions.map((option) => (
                <option key={option.value} value={option.value} className="bg-slate-900">
                  {option.label}
                </option>
              ))}
            </select>
          </label>
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Category</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={categoryFilter}
              onChange={(event) => {
                setCategoryFilter(event.target.value);
                setPage(1);
              }}
            >
              {categoryOptions.map((option) => (
                <option key={option} value={option}>
                  {option === "all" ? "All" : option}
                </option>
              ))}
            </select>
          </label>
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Account</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={paidByFilter}
              onChange={(event) => {
                setPaidByFilter(event.target.value);
                setPage(1);
              }}
            >
              {paidByOptions.map((option) => (
                <option key={option} value={option}>
                  {option === "all" ? "All" : option}
                </option>
              ))}
            </select>
          </label>
        </div>
        <TableToolbar
          search={search}
          onSearch={handleSearch}
          page={currentPage}
          totalPages={totalPages}
          onPrev={() => setPage((prev) => Math.max(1, prev - 1))}
          onNext={() => setPage((prev) => Math.min(totalPages, prev + 1))}
          placeholder="Search description or category"
        />
        <div className="mb-2 flex flex-wrap items-center gap-2 text-[11px] uppercase tracking-[0.3em] text-slate-400">
          <span className="rounded-full border border-emerald-400/40 bg-emerald-500/10 px-2 py-0.5 text-emerald-200">
            Transfer In
          </span>
          <span className="rounded-full border border-rose-400/40 bg-rose-500/10 px-2 py-0.5 text-rose-200">
            Transfer Out
          </span>
        </div>
        <div className="flex-1 min-h-0 overflow-auto rounded-2xl border border-white/5">
          <table className="w-full min-w-[840px] text-left text-sm text-slate-200">
            <thead className="sticky top-0 bg-[color:var(--table-head-bg)] backdrop-blur">
              <tr className="text-xs uppercase tracking-wider text-slate-400">
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Date"
                    sortKey="dateValue"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as LedgerSortKey)}
                  />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Description"
                    sortKey="description"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as LedgerSortKey)}
                  />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Category"
                    sortKey="category"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as LedgerSortKey)}
                  />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Account"
                    sortKey="paidBy"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as LedgerSortKey)}
                  />
                </th>
                <th className="px-3 py-2">
                  <SortableHeader
                    label="Currency"
                    sortKey="currency"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as LedgerSortKey)}
                  />
                </th>
                <th className="px-3 py-2 text-right">
                  <SortableHeader
                    label="Amount"
                    sortKey="amount"
                    sortState={sortState}
                    onSort={(key) => handleSort(key as LedgerSortKey)}
                  />
                </th>
                <th className="px-3 py-2">Notes</th>
                <th className="px-3 py-2 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-200/60 dark:divide-white/5">
              {currentRows.map((entry) => {
                const canEdit = entry.kind !== "TRANSFER";
                const transferDirection =
                  entry.kind === "TRANSFER" ? (entry.amount < 0 ? "Out" : "In") : null;
                const transferBadgeClass =
                  transferDirection === "Out"
                    ? "border-rose-400/40 bg-rose-500/10 text-rose-200"
                    : "border-emerald-400/40 bg-emerald-500/10 text-emerald-200";
                return (
                  <tr key={entry.id}>
                    <td className="px-3 py-3 text-white">{entry.dateLabel}</td>
                    <td className="px-3 py-3">{entry.description}</td>
                    <td className="px-3 py-3 text-slate-100">
                      <div className="flex flex-col gap-1">
                        <span>{entry.category}</span>
                        <div className="flex items-center gap-2">
                          <TransactionKindChip kind={entry.kind} />
                          {transferDirection ? (
                            <span
                              className={`rounded-full border px-2 py-0.5 text-[9px] font-semibold uppercase tracking-[0.2em] ${transferBadgeClass}`}
                            >
                              {transferDirection}
                            </span>
                          ) : null}
                        </div>
                      </div>
                    </td>
                    <td className="px-3 py-3">{entry.paidBy}</td>
                    <td className="px-3 py-3 text-xs font-semibold text-slate-200">{entry.currency}</td>
                    <td
                      className={`px-3 py-3 text-right ${
                        entry.kind === "TRANSFER"
                          ? entry.amount < 0
                            ? "text-rose-200"
                            : "text-emerald-200"
                          : ""
                      }`}
                    >
                      {formatCurrency(entry.amount, entry.currency)}
                    </td>
                    <td className="px-3 py-3 text-xs text-slate-300">{entry.notes}</td>
                    <td className="px-3 py-3 text-right">
                      <div className="relative inline-flex items-center gap-2">
                        <button
                          type="button"
                          onClick={() => {
                            if (canEdit) onEditEntry(entry);
                          }}
                          disabled={!canEdit}
                          className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs font-semibold text-white hover:border-white/40 disabled:cursor-not-allowed disabled:opacity-50"
                        >
                          {canEdit ? "Edit" : "Read-only"}
                        </button>
                        <button
                          type="button"
                          onClick={() => {
                            if (canEdit) setPendingDelete(entry);
                          }}
                          disabled={!canEdit}
                          className="inline-flex items-center justify-center rounded-full border border-rose-400/40 bg-rose-500/10 p-2 text-rose-100 hover:border-rose-300/60 disabled:cursor-not-allowed disabled:opacity-40"
                          >
                          <Trash2 className="h-3.5 w-3.5" />
                        </button>
                        {pendingDelete?.id === entry.id && (
                          <div className="absolute right-0 top-10 z-10 w-44 rounded-2xl border border-white/10 bg-slate-950/95 p-3 text-xs text-white shadow-xl">
                            <p className="text-[11px] uppercase tracking-[0.3em] text-slate-400">Delete entry</p>
                            <p className="mt-1 text-xs text-slate-300">This cannot be undone.</p>
                            <div className="mt-3 flex items-center gap-2">
                              <button
                                type="button"
                                onClick={() => setPendingDelete(null)}
                                className="flex-1 rounded-full border border-white/20 bg-white/5 px-3 py-1 text-[10px] uppercase tracking-[0.3em] text-slate-200"
                              >
                                Cancel
                              </button>
                              <button
                                type="button"
                                onClick={() => {
                                  const toDelete = pendingDelete;
                                  setPendingDelete(null);
                                  if (toDelete) onDeleteEntry(toDelete);
                                }}
                                className="flex-1 rounded-full border border-rose-400/40 bg-rose-500/10 px-3 py-1 text-[10px] uppercase tracking-[0.3em] text-rose-100"
                              >
                                Delete
                              </button>
                            </div>
                          </div>
                        )}
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>
    </GlassPanel>
  );
}

function MoneyflowSection({
  entries,
  displayCurrency,
  selectedMonth,
  onMonthChange,
  currencyOptions,
  onCurrencyChange,
  storageKey,
}: {
  entries: LedgerTableRow[];
  displayCurrency: string;
  selectedMonth: string;
  onMonthChange: (value: string) => void;
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  storageKey: (key: string) => string;
}) {
  const [includeTransfers, setIncludeTransfers] = useState(false);
  const [includeInvestments, setIncludeInvestments] = useState(true);
  useEffect(() => {
    const storedTransfers = window.localStorage.getItem(storageKey("moneyflow-include-transfers"));
    const storedInvestments = window.localStorage.getItem(storageKey("moneyflow-include-investments"));
    if (storedTransfers === "true" || storedTransfers === "false") {
      setIncludeTransfers(storedTransfers === "true");
    }
    if (storedInvestments === "true" || storedInvestments === "false") {
      setIncludeInvestments(storedInvestments === "true");
    }
  }, [storageKey]);

  useEffect(() => {
    window.localStorage.setItem(storageKey("moneyflow-include-transfers"), String(includeTransfers));
  }, [includeTransfers, storageKey]);

  useEffect(() => {
    window.localStorage.setItem(storageKey("moneyflow-include-investments"), String(includeInvestments));
  }, [includeInvestments, storageKey]);
  const monthOptions = useMemo(() => {
    const options = new Map<string, string>();
    entries.forEach((entry) => {
      const year = entry.dateValue.getFullYear();
      const monthIndex = entry.dateValue.getMonth();
      const key = `${year}-${String(monthIndex + 1).padStart(2, "0")}`;
      if (!options.has(key)) {
        const label = new Date(year, monthIndex, 1).toLocaleString("en-US", {
          month: "short",
          year: "numeric",
        });
        options.set(key, label);
      }
    });
    const sorted = Array.from(options.entries())
      .sort(([a], [b]) => b.localeCompare(a))
      .map(([value, label]) => ({ value, label }));
    return sorted;
  }, [entries]);

  useEffect(() => {
    if (!monthOptions.length) return;
    if (!monthOptions.some((option) => option.value === selectedMonth)) {
      onMonthChange(monthOptions[0].value);
    }
  }, [monthOptions, onMonthChange, selectedMonth]);

  const filtered = useMemo(() => {
    return entries.filter((entry) => {
      if (!includeTransfers && entry.kind === "TRANSFER") return false;
      if (!includeInvestments && entry.kind === "INVESTMENT") return false;
      const entryKey = `${entry.dateValue.getFullYear()}-${String(entry.dateValue.getMonth() + 1).padStart(2, "0")}`;
      return entryKey === selectedMonth;
    });
  }, [entries, includeInvestments, includeTransfers, selectedMonth]);

  const { links, nodes, totalIn, totalOut } = useMemo(() => {
    const incomeMap = new Map<string, number>();
    const outMap = new Map<string, number>();
    let inflow = 0;
    let outflow = 0;

    filtered.forEach((entry) => {
      if (entry.kind === "INCOME") {
        const next = (incomeMap.get(entry.category) ?? 0) + Math.abs(entry.amount);
        incomeMap.set(entry.category, next);
        inflow += Math.abs(entry.amount);
      }
      if (entry.kind === "EXPENSE" || entry.kind === "INVESTMENT") {
        const next = (outMap.get(entry.category) ?? 0) + Math.abs(entry.amount);
        outMap.set(entry.category, next);
        outflow += Math.abs(entry.amount);
      }
    });

    const nextLinks: { source: string; target: string; value: number }[] = [];
    incomeMap.forEach((value, category) => {
      if (value > 0) nextLinks.push({ source: category, target: "Cash", value });
    });
    outMap.forEach((value, category) => {
      if (value > 0) nextLinks.push({ source: "Cash", target: category, value });
    });

    const nodeNames = new Set<string>();
    nextLinks.forEach((link) => {
      nodeNames.add(link.source);
      nodeNames.add(link.target);
    });

    return {
      links: nextLinks,
      nodes: Array.from(nodeNames).map((name) => ({ name })),
      totalIn: inflow,
      totalOut: outflow,
    };
  }, [filtered]);

  const sankeyOption = useMemo<EChartsOption>(() => {
    return {
      tooltip: {
        trigger: "item",
        formatter: (params: { data?: { source?: string; target?: string; value?: number } }) => {
          if (!params?.data) return "";
          const { source, target, value } = params.data;
          if (!source || !target || typeof value !== "number") return "";
          return `${source} → ${target}<br/>${formatCurrency(value, displayCurrency)}`;
        },
      },
      series: [
        {
          type: "sankey",
          data: nodes,
          links,
          emphasis: { focus: "adjacency" },
          nodeGap: 12,
          nodeWidth: 14,
          lineStyle: { color: "source", opacity: 0.6, curveness: 0.5 },
          label: { color: "rgba(226,232,240,0.9)", fontSize: 12 },
        },
      ],
    };
  }, [displayCurrency, links, nodes]);

  return (
    <GlassPanel
      variant="graphite"
      title="Moneyflow"
      subtitle="Sankey view of monthly cash flow"
      actions={
        <div className="flex flex-wrap items-center gap-2 text-xs text-slate-200">
          <CurrencyPillSelector
            options={currencyOptions}
            value={displayCurrency}
            onChange={onCurrencyChange}
          />
          <div className="flex items-center gap-2">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Month</span>
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={selectedMonth}
              onChange={(event) => onMonthChange(event.target.value)}
            >
              {monthOptions.map((option) => (
                <option key={option.value} value={option.value} className="bg-slate-900">
                  {option.label}
                </option>
              ))}
            </select>
          </div>
          <div className="flex items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1">
            <button
              type="button"
              role="switch"
              aria-checked={includeTransfers}
              onClick={() => setIncludeTransfers((prev) => !prev)}
              className={`relative inline-flex h-6 w-11 items-center rounded-full border transition ${
                includeTransfers
                  ? "border-emerald-300/60 bg-emerald-400/30"
                  : "border-white/20 bg-white/10"
              }`}
            >
              <span
                className={`inline-block h-5 w-5 rounded-full bg-white/90 shadow transition ${
                  includeTransfers ? "translate-x-5" : "translate-x-1"
                }`}
              />
            </button>
            <span className="text-xs">Transfers</span>
          </div>
          <div className="flex items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1">
            <button
              type="button"
              role="switch"
              aria-checked={includeInvestments}
              onClick={() => setIncludeInvestments((prev) => !prev)}
              className={`relative inline-flex h-6 w-11 items-center rounded-full border transition ${
                includeInvestments
                  ? "border-emerald-300/60 bg-emerald-400/30"
                  : "border-white/20 bg-white/10"
              }`}
            >
              <span
                className={`inline-block h-5 w-5 rounded-full bg-white/90 shadow transition ${
                  includeInvestments ? "translate-x-5" : "translate-x-1"
                }`}
              />
            </button>
            <span className="text-xs">Investments</span>
          </div>
        </div>
      }
    >
      <div className="mb-4 grid gap-3 md:grid-cols-3">
        <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-slate-200">
          <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Total inflow</p>
          <p className="mt-2 text-xl font-semibold text-emerald-200">
            {formatCurrency(totalIn, displayCurrency)}
          </p>
        </div>
        <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-slate-200">
          <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Total outflow</p>
          <p className="mt-2 text-xl font-semibold text-rose-200">
            {formatCurrency(totalOut, displayCurrency)}
          </p>
        </div>
        <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-slate-200">
          <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Net</p>
          <p className="mt-2 text-xl font-semibold text-white">
            {formatCurrency(totalIn - totalOut, displayCurrency)}
          </p>
        </div>
      </div>
      {links.length ? (
        <EChartsChart option={sankeyOption} height={420} />
      ) : (
        <p className="rounded-2xl border border-dashed border-white/15 bg-white/5 px-4 py-8 text-center text-xs uppercase tracking-[0.3em] text-slate-400">
          No cash flow data for this month.
        </p>
      )}
    </GlassPanel>
  );
}

function EditLedgerDialog({
  entry,
  saving,
  onClose,
  onSave,
}: {
  entry: LedgerTableRow;
  saving: boolean;
  onClose: () => void;
  onSave: (updates: {
    entryType: "EXPENSE" | "INCOME" | "INVESTMENT";
    date: string;
    description: string;
    category: string;
    amount: number;
    notes: string | null;
  }) => Promise<void> | void;
}) {
  const [form, setForm] = useState({
    entryType: entry.kind === "TRANSFER" ? "EXPENSE" : entry.kind,
    date: entry.dateValue.toISOString().slice(0, 10),
    description: entry.description,
    category: entry.category,
    amount: String(entry.amount),
    notes: entry.notes ?? "",
  });

  const canSave =
    form.date.trim().length > 0 &&
    form.description.trim().length > 0 &&
    form.category.trim().length > 0 &&
    Number.isFinite(Number(form.amount)) &&
    Number(form.amount) > 0;

  const handleSubmit = async (event: FormEvent) => {
    event.preventDefault();
    if (!canSave) return;
    await onSave({
      entryType: form.entryType,
      date: form.date,
      description: form.description.trim(),
      category: form.category.trim(),
      amount: Number(form.amount),
      notes: form.notes.trim().length ? form.notes.trim() : null,
    });
  };

  return (
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="modal-card w-full max-w-xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">Ledger</p>
            <p className="text-2xl font-semibold text-white">Edit transaction</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            disabled={saving}
            className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200 disabled:opacity-50"
          >
            Close
          </button>
        </div>

        <form className="space-y-3 text-sm text-white" onSubmit={handleSubmit}>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Type</span>
            <select
              value={form.entryType}
              onChange={(event) =>
                setForm((prev) => ({ ...prev, entryType: event.target.value as typeof prev.entryType }))
              }
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            >
              <option value="EXPENSE" className="bg-slate-900">
                Expense
              </option>
              <option value="INCOME" className="bg-slate-900">
                Income
              </option>
              <option value="INVESTMENT" className="bg-slate-900">
                Investment
              </option>
            </select>
            <p className="text-[11px] text-slate-400">
              Conversion to income/investment works for statement-backed expense rows.
            </p>
          </label>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Date</span>
              <input
                type="date"
                value={form.date}
                onChange={(event) => setForm((prev) => ({ ...prev, date: event.target.value }))}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Amount ({entry.currency})</span>
              <input
                inputMode="decimal"
                value={form.amount}
                onChange={(event) => setForm((prev) => ({ ...prev, amount: event.target.value }))}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              />
            </label>
          </div>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Description</span>
            <input
              value={form.description}
              onChange={(event) => setForm((prev) => ({ ...prev, description: event.target.value }))}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            />
          </label>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Category</span>
            <input
              value={form.category}
              onChange={(event) => setForm((prev) => ({ ...prev, category: event.target.value }))}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            />
          </label>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Notes</span>
            <textarea
              rows={3}
              value={form.notes}
              onChange={(event) => setForm((prev) => ({ ...prev, notes: event.target.value }))}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            />
          </label>
          <div className="flex items-center justify-end gap-2 pt-2">
            <button
              type="button"
              onClick={onClose}
              disabled={saving}
              className="rounded-full border border-white/20 bg-white/5 px-4 py-2 text-xs font-semibold text-white disabled:opacity-50"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={!canSave || saving}
              className="rounded-full border border-emerald-300/60 bg-emerald-400/10 px-4 py-2 text-xs font-semibold text-white shadow-[0_0_20px_rgba(52,211,153,0.35)] transition hover:border-emerald-200 hover:bg-emerald-400/20 disabled:opacity-50"
            >
              {saving ? "Saving…" : "Save"}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

type IngestionDialogProps = {
  form: IngestionFormState;
  setForm: (updater: (prev: IngestionFormState) => IngestionFormState) => void;
  currencyOptions: string[];
  canSubmit: boolean;
  submitting: boolean;
  warnings: string[];
  onSubmit: () => void;
  onClose: () => void;
};

function IngestionDialog({
  form,
  setForm,
  currencyOptions,
  canSubmit,
  submitting,
  warnings,
  onSubmit,
  onClose,
}: IngestionDialogProps) {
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
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 px-4 py-6 backdrop-blur">
      <div className="w-full max-w-3xl">
        <GlassPanel
          variant="graphite"
          title="AI ingestion (beta)"
          subtitle="Paste CSV/text/PDF statements to classify with the LLM and create accounts"
          actions={
            <button
              type="button"
              onClick={onClose}
              className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
            >
              Close
            </button>
          }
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
      </div>
    </div>
  );
}

function GoalsSection({
  goals,
  onAddGoalClick,
  onEditProject,
  currencyOptions,
  displayCurrency,
  onCurrencyChange,
}: {
  goals: GoalItem[];
  onAddGoalClick: () => void;
  onEditProject: (goal: GoalItem) => void;
  currencyOptions: string[];
  displayCurrency: string;
  onCurrencyChange: (currency: string) => void;
}) {
  const [statusFilter, setStatusFilter] = useState<GoalItem["status"] | "all">("all");
  const [categoryFilter, setCategoryFilter] = useState("all");
  const categoryOptions = useMemo(
    () => ["all", ...new Set((goals || []).map((goal) => goal.type))],
    [goals],
  );
  const filteredGoals = useMemo(
    () =>
      (goals || []).filter((goal) => {
        if (statusFilter !== "all" && goal.status !== statusFilter) return false;
        if (categoryFilter !== "all" && goal.type !== categoryFilter) return false;
        return true;
      }),
    [goals, statusFilter, categoryFilter],
  );
  const hasGoals = goals.length > 0;
  const totalTargetAmount = useMemo(
    () => (goals || []).reduce((sum, goal) => sum + goal.targetAmount, 0),
    [goals],
  );
  const totalCurrentAmount = useMemo(
    () => (goals || []).reduce((sum, goal) => sum + goal.currentAmount, 0),
    [goals],
  );
  const achievedCount = useMemo(
    () => (goals || []).filter((goal) => goal.status === "ACHIEVED").length,
    [goals],
  );
  const activeCount = useMemo(
    () => (goals || []).filter((goal) => goal.status === "IN_PROGRESS").length,
    [goals],
  );
  const upcomingCount = useMemo(
    () => (goals || []).filter((goal) => goal.status === "NOT_STARTED").length,
    [goals],
  );
  const averageProgress = totalTargetAmount > 0 ? (totalCurrentAmount / totalTargetAmount) * 100 : 0;

  return (
    <div className="space-y-6">
      <GlassPanel
        variant="aurora"
        title="Goals overview"
        subtitle="Funding, progress, and pipeline at a glance"
        actions={
          <CurrencyPillSelector
            options={currencyOptions}
            value={displayCurrency}
            onChange={onCurrencyChange}
          />
        }
      >
        <div className="grid gap-3 md:grid-cols-3">
          <div className="rounded-2xl border border-white/10 bg-white/5 p-3 text-sm text-slate-200">
            <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Overall funding</p>
            <p className="text-2xl font-semibold text-white">
              {formatCurrency(totalCurrentAmount, displayCurrency)}
            </p>
            <GoalFundingBar
              current={totalCurrentAmount}
              target={totalTargetAmount || totalCurrentAmount || 1}
              currency={displayCurrency}
            />
          </div>
          <div className="rounded-2xl border border-white/10 bg-white/5 p-3 text-sm text-slate-200">
            <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Average progress</p>
            <div className="mt-2 flex items-center gap-3">
              <GoalProgressChart progress={averageProgress} size={72} />
              <div>
                <p className="text-lg font-semibold text-white">{averageProgress.toFixed(0)}%</p>
                <p className="text-xs text-slate-400">
                  {achievedCount} achieved · {activeCount} in progress
                </p>
              </div>
            </div>
          </div>
          <div className="rounded-2xl border border-white/10 bg-white/5 p-3 text-sm text-slate-200">
            <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Pipeline</p>
            <div className="mt-2 space-y-1 text-xs text-slate-300">
              <GoalPipelineRow label="Upcoming" value={upcomingCount} tone="muted" />
              <GoalPipelineRow label="Active" value={activeCount} tone="accent" />
              <GoalPipelineRow label="Achieved" value={achievedCount} tone="positive" />
            </div>
          </div>
        </div>
      </GlassPanel>

      <GlassPanel
        variant="midnight"
        title="Goals"
        subtitle="Active goals and milestones"
        actions={
          <button
            type="button"
            onClick={onAddGoalClick}
            className="rounded-full border border-white/30 px-4 py-1 text-xs uppercase tracking-[0.3em] text-white"
          >
            Add goal
          </button>
        }
      >
        <div className="mb-4 flex flex-wrap gap-3 text-xs text-slate-200">
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Goal status</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={statusFilter}
              onChange={(event) => setStatusFilter(event.target.value as typeof statusFilter)}
            >
              <option value="all">All</option>
              {GOAL_STATUS_OPTIONS.map((status) => (
                <option key={status} value={status}>
                  {formatGoalStatus(status)}
                </option>
              ))}
            </select>
          </label>
          <label className="flex items-center gap-2 rounded-full border border-white/10 bg-white/5 px-3 py-1.5">
            <span className="uppercase tracking-[0.3em] text-[10px] text-slate-400">Goal type</span>
            <select
              className="bg-transparent text-white focus:outline-none"
              value={categoryFilter}
              onChange={(event) => setCategoryFilter(event.target.value)}
            >
              {categoryOptions.map((option) => (
                <option key={option} value={option}>
                  {option === "all" ? "All" : formatGoalType(option as GoalItem["type"])}
                </option>
              ))}
            </select>
          </label>
        </div>
        {filteredGoals.length === 0 ? (
          <div className="rounded-2xl border border-dashed border-white/15 bg-white/5 px-4 py-6 text-center text-xs uppercase tracking-[0.3em] text-slate-400">
            {hasGoals ? (
              <p>No goals match the selected filters</p>
            ) : (
              <>
                <p>No {displayCurrency} goals yet</p>
                <button
                  type="button"
                  onClick={onAddGoalClick}
                  className="mt-3 rounded-full border border-white/30 px-4 py-1 text-[10px] uppercase tracking-[0.3em] text-white hover:border-white/60"
                >
                  Add goal
                </button>
              </>
            )}
          </div>
        ) : (
          <div className="grid gap-4 md:grid-cols-2">
            {filteredGoals.map((goal) => {
              const derivedProgress =
                goal.targetAmount > 0 ? (goal.currentAmount / goal.targetAmount) * 100 : goal.progress;
              const progress = Number.isFinite(derivedProgress) ? derivedProgress : goal.progress;
              const remaining = Math.max(goal.targetAmount - goal.currentAmount, 0);
              return (
                <div key={goal.id} className="rounded-2xl border border-white/15 bg-white/5 px-4 py-4 text-sm text-slate-100">
                  <div className="flex flex-wrap items-center gap-4">
                    <GoalProgressChart progress={progress} />
                    <div className="flex-1 space-y-1">
                      <div className="flex items-start justify-between gap-2">
                        <div>
                          <p className="text-base font-semibold text-white">{goal.name}</p>
                          <p className="text-xs uppercase tracking-[0.3em] text-slate-400">
                            {formatGoalType(goal.type)}
                          </p>
                        </div>
                        <button
                          type="button"
                          onClick={() => onEditProject(goal)}
                          className="rounded-full border border-white/30 px-3 py-1 text-[10px] uppercase tracking-[0.3em] text-white hover:border-white/60"
                        >
                          Edit
                        </button>
                      </div>
                      <div className="-mt-1 inline-flex">
                        <StatusBadge label={goal.status} />
                      </div>
                      {goal.notes && <p className="text-xs text-slate-300">{goal.notes}</p>}
                    </div>
                  </div>
                  <div className="mt-4 space-y-3">
                    <GoalFundingBar
                      current={goal.currentAmount}
                      target={goal.targetAmount || 1}
                      currency={displayCurrency}
                    />
                    <div className="grid gap-3 text-xs text-slate-300 sm:grid-cols-2">
                      <div>
                        <p className="text-slate-400">Target amount</p>
                        <p className="text-white">{formatCurrency(goal.targetAmount, displayCurrency)}</p>
                      </div>
                      <div>
                        <p className="text-slate-400">Remaining</p>
                        <p className="text-white">{formatCurrency(remaining, displayCurrency)}</p>
                      </div>
                      {goal.targetDate && (
                        <div>
                          <p className="text-slate-400">Target date</p>
                          <p className="text-white">{goal.targetDate}</p>
                        </div>
                      )}
                      <div>
                        <p className="text-slate-400">Priority</p>
                        <p className="text-white">{formatGoalPriority(goal.priority)}</p>
                      </div>
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        )}
      </GlassPanel>
    </div>
  );
}

function GoalPipelineRow({
  label,
  value,
  tone,
}: {
  label: string;
  value: number;
  tone: "muted" | "accent" | "positive";
}) {
  const toneClass =
    tone === "positive"
      ? "text-emerald-200"
      : tone === "accent"
        ? "text-cyan-200"
        : "text-slate-300";
  return (
    <div className={`flex items-center justify-between rounded-xl border border-white/5 bg-white/5 px-3 py-2 ${toneClass}`}>
      <span className="text-[11px] uppercase tracking-[0.3em]">{label}</span>
      <span className="text-sm font-semibold text-white">{value}</span>
    </div>
  );
}

function GoalProgressChart({ progress, size = 80 }: { progress: number; size?: number }) {
  const normalized = Math.max(0, Math.min(progress, 100));
  const [theme, setTheme] = useState({
    primary: "rgba(52, 211, 153, 0.95)",
    secondary: "rgba(34, 211, 238, 0.9)",
    surface: "rgba(255, 255, 255, 0.12)",
    text: "rgba(248, 250, 252, 0.95)",
  });

  useEffect(() => {
    const styles = getComputedStyle(document.documentElement);
    const readVar = (name: string, fallback: string) => {
      const value = styles.getPropertyValue(name).trim();
      return value || fallback;
    };
    setTheme({
      primary: readVar("--chart-secondary", theme.primary),
      secondary: readVar("--chart-primary", theme.secondary),
      surface: readVar("--chart-surface", theme.surface),
      text: readVar("--chart-text", theme.text),
    });
  }, []);

  const option = useMemo<EChartsOption>(
    () => ({
      backgroundColor: "transparent",
      tooltip: { show: false },
      series: [
        {
          type: "pie",
          radius: ["72%", "90%"],
          center: ["50%", "50%"],
          silent: true,
          label: { show: false },
          labelLine: { show: false },
          data: [
            {
              value: normalized,
              itemStyle: {
                color: {
                  type: "linear",
                  x: 0,
                  y: 0,
                  x2: 1,
                  y2: 1,
                  colorStops: [
                    { offset: 0, color: theme.primary },
                    { offset: 1, color: theme.secondary },
                  ],
                },
              },
            },
            {
              value: Math.max(0, 100 - normalized),
              itemStyle: { color: theme.surface },
            },
          ],
        },
      ],
      graphic: [
        {
          type: "text",
          left: "center",
          top: "center",
          style: {
            text: `${normalized.toFixed(0)}%`,
            fill: theme.text,
            fontSize: Math.max(12, size * 0.24),
            fontWeight: 600,
          },
        },
      ],
    }),
    [normalized, size, theme],
  );

  return (
    <div style={{ width: size, height: size }}>
      <EChartsChart option={option} height={size} />
    </div>
  );
}

function GoalFundingBar({
  current,
  target,
  currency,
}: {
  current: number;
  target: number;
  currency: string;
}) {
  const safeTarget = target <= 0 ? current || 1 : target;
  const ratio = Math.max(0, Math.min(current / safeTarget, 1));
  return (
    <div>
      <div className="flex items-center justify-between text-[11px] text-slate-300">
        <span>Saved</span>
        <span className="font-semibold text-white">{formatCurrency(current, currency)}</span>
      </div>
      <div className="mt-1 h-2 rounded-full bg-white/10">
        <div
          className="h-full rounded-full bg-gradient-to-r from-emerald-300 to-cyan-400"
          style={{ width: `${ratio * 100}%` }}
        />
      </div>
      <p className="mt-1 text-[11px] text-slate-400">Target · {formatCurrency(target, currency)}</p>
    </div>
  );
}

function AddExpenseDialog({
  addExpenseProps,
  displayCurrency,
  currencyOptions,
  onCurrencyChange,
  onClose,
}: {
  addExpenseProps: AddExpenseFormProps;
  displayCurrency: string;
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  onClose: () => void;
}) {
  const options = currencyOptions.length ? currencyOptions : [displayCurrency || "INR"];
  return (
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="modal-card w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">New expense</p>
            <p className="text-2xl font-semibold text-white">Log a personal cost</p>
          </div>
          <div className="flex items-center gap-2">
            <label className="flex items-center gap-2 rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs text-white">
              <span className="uppercase tracking-[0.3em] text-[10px] text-slate-300">Currency</span>
              <select
                value={displayCurrency}
                onChange={(event) => onCurrencyChange(event.target.value)}
                className="bg-transparent text-white focus:outline-none"
              >
                {options.map((currency) => (
                  <option key={currency} value={currency} className="bg-slate-900">
                    {currency}
                  </option>
                ))}
              </select>
            </label>
            <button
              type="button"
              onClick={onClose}
              className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
            >
              Close
            </button>
          </div>
        </div>
        <AddExpenseForm {...addExpenseProps} onSubmitted={onClose} />
      </div>
    </div>
  );
}

type AddTransferDialogProps = {
  accounts: AccountItem[];
  displayCurrency: string;
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  onClose: () => void;
  onSubmit: (payload: {
    fromAccountId: string;
    toAccountId: string;
    amount: number;
    date: string;
    reference?: string;
    recurrence?: Recurrence;
    recurrenceEndDate?: string | null;
    recurrenceCount?: number | null;
  }) => Promise<void> | void;
};

function AddTransferDialog({
  accounts,
  displayCurrency,
  currencyOptions,
  onCurrencyChange,
  onClose,
  onSubmit,
}: AddTransferDialogProps) {
  const options = currencyOptions.length ? currencyOptions : [displayCurrency || "INR"];
  const today = new Date().toISOString().slice(0, 10);
  const [form, setForm] = useState({
    fromAccountId: accounts[0]?.id ?? "",
    toAccountId: accounts[1]?.id ?? accounts[0]?.id ?? "",
    amount: "",
    date: today,
    reference: "",
    recurrence: "NONE" as Recurrence,
    recurrenceCount: "",
    recurrenceEndDate: "",
  });
  const [showRecurrence, setShowRecurrence] = useState(false);
  useEffect(() => {
    if (!accounts.length) return;
    const nextFrom = accounts.find((acct) => acct.id === form.fromAccountId)?.id ?? accounts[0]?.id ?? "";
    const nextTo =
      accounts.find((acct) => acct.id === form.toAccountId)?.id ??
      accounts.find((acct) => acct.id !== nextFrom)?.id ??
      accounts[0]?.id ??
      "";
    setForm((prev) => ({
      ...prev,
      fromAccountId: nextFrom,
      toAccountId: nextTo,
    }));
  }, [accounts, form.fromAccountId, form.toAccountId]);

  const handleChange = (event: ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) => {
    const { name, value } = event.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleSubmit = async (event: FormEvent) => {
    event.preventDefault();
    const amount = Number(form.amount);
    if (!Number.isFinite(amount) || amount <= 0) return;
    await onSubmit({
      fromAccountId: form.fromAccountId,
      toAccountId: form.toAccountId,
      amount,
      date: form.date,
      reference: form.reference || undefined,
      recurrence: form.recurrence,
      recurrenceCount: form.recurrenceCount ? Number(form.recurrenceCount) : undefined,
      recurrenceEndDate: form.recurrenceEndDate || undefined,
    });
    onClose();
  };

  const filteredToAccounts = accounts.filter((acct) => acct.id !== form.fromAccountId);

  return (
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="modal-card w-full max-w-xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">Transfer</p>
            <p className="text-2xl font-semibold text-white">Move funds between accounts</p>
          </div>
          <div className="flex items-center gap-2">
            <label className="flex items-center gap-2 rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs text-white">
              <span className="uppercase tracking-[0.3em] text-[10px] text-slate-300">Currency</span>
              <select
                value={displayCurrency}
                onChange={(event) => onCurrencyChange(event.target.value)}
                className="bg-transparent text-white focus:outline-none"
              >
                {options.map((currency) => (
                  <option key={currency} value={currency} className="bg-slate-900">
                    {currency}
                  </option>
                ))}
              </select>
            </label>
            <button
              type="button"
              onClick={onClose}
              className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
            >
              Close
            </button>
          </div>
        </div>
        <form className="space-y-3 text-sm text-white" onSubmit={handleSubmit}>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">From account</span>
              <select
                name="fromAccountId"
                value={form.fromAccountId}
                onChange={handleChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              >
                {accounts.map((account) => (
                  <option key={account.id} value={account.id}>
                    {account.name} · {account.currency}
                  </option>
                ))}
              </select>
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">To account</span>
              <select
                name="toAccountId"
                value={form.toAccountId}
                onChange={handleChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              >
                {filteredToAccounts.length
                  ? filteredToAccounts.map((account) => (
                      <option key={account.id} value={account.id}>
                        {account.name} · {account.currency}
                      </option>
                    ))
                  : accounts.map((account) => (
                      <option key={account.id} value={account.id}>
                        {account.name} · {account.currency}
                      </option>
                    ))}
              </select>
            </label>
          </div>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Amount</span>
              <input
                type="number"
                name="amount"
                value={form.amount}
                onChange={handleChange}
                min="0"
                step="0.01"
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                required
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Date</span>
              <input
                type="date"
                name="date"
                value={form.date}
                onChange={handleChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                required
              />
            </label>
          </div>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Reference</span>
            <input
              type="text"
              name="reference"
              value={form.reference}
              onChange={handleChange}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              placeholder="Optional note"
            />
          </label>
          <div className="flex flex-col gap-2 rounded-2xl border border-white/15 bg-white/5 px-3 py-3">
            <div className="flex items-center justify-between">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Recurrence</span>
              <button
                type="button"
                onClick={() =>
                  setShowRecurrence((prev) => {
                    const next = !prev;
                    if (!next) {
                      setForm((f) => ({
                        ...f,
                        recurrence: "NONE",
                        recurrenceCount: "",
                        recurrenceEndDate: "",
                      }));
                    }
                    return next;
                  })
                }
                className={`inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-semibold ${
                  showRecurrence ? "border-white/70 bg-white/15 text-white" : "border-white/20 bg-white/5 text-slate-300"
                }`}
              >
                {showRecurrence ? "Hide options" : "Recurring"}
              </button>
            </div>
            {showRecurrence && (
              <div className="grid gap-3 md:grid-cols-2">
                <label className="flex flex-col gap-1 md:col-span-2">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Cadence</span>
                  <select
                    name="recurrence"
                    value={form.recurrence}
                    onChange={handleChange}
                    className="rounded-full border border-white/20 bg-white/10 px-3 py-2 text-xs text-white"
                  >
                    {recurrenceOptions.map((option) => (
                      <option key={option} value={option}>
                        {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\\b\\w/g, (c) => c.toUpperCase())}
                      </option>
                    ))}
                  </select>
                </label>
                {form.recurrence !== "NONE" && (
                  <>
                    <label className="flex flex-col gap-1">
                      <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End after</span>
                      <input
                        type="number"
                        name="recurrenceCount"
                        value={form.recurrenceCount}
                        onChange={handleChange}
                        min="1"
                        step="1"
                        className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                        placeholder="e.g., 6 occurrences"
                      />
                    </label>
                    <label className="flex flex-col gap-1">
                      <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End on</span>
                      <input
                        type="date"
                        name="recurrenceEndDate"
                        value={form.recurrenceEndDate}
                        onChange={handleChange}
                        className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                      />
                    </label>
                  </>
                )}
              </div>
            )}
          </div>
          <div className="flex justify-end">
            <button
              type="submit"
              disabled={!accounts.length}
              className="inline-flex items-center gap-2 rounded-full border border-white/25 bg-white/10 px-4 py-2 text-sm font-semibold text-white shadow-[0_8px_24px_rgba(0,0,0,0.35)] transition hover:border-white/50 hover:bg-white/15 disabled:cursor-not-allowed disabled:opacity-60"
            >
              Save transfer
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

type AddRemittanceDialogProps = {
  accounts: AccountItem[];
  onClose: () => void;
  onSubmit: (payload: {
    fromAccountId: string;
    toAccountId: string;
    debitAmount: number;
    creditAmount: number;
    date: string;
    reference?: string;
    recurrence?: Recurrence;
    recurrenceEndDate?: string | null;
    recurrenceCount?: number | null;
  }) => Promise<void> | void;
};

function AddRemittanceDialog({ accounts, onClose, onSubmit }: AddRemittanceDialogProps) {
  const { notifyError } = useToast();
  const getErrorMessage = (error: unknown) => {
    if (error instanceof Error) return error.message;
    if (typeof error === "string") return error;
    return "Unexpected error. Please try again.";
  };
  const savingsAccounts = useMemo(
    () => accounts.filter((account) => account.category === "SAVINGS"),
    [accounts],
  );
  const today = new Date().toISOString().slice(0, 10);
  const [form, setForm] = useState({
    fromAccountId: savingsAccounts[0]?.id ?? "",
    toAccountId: "",
    debitAmount: "",
    creditAmount: "",
    rate: "",
    date: today,
    reference: "",
    recurrence: "NONE" as Recurrence,
    recurrenceCount: "",
    recurrenceEndDate: "",
  });
  const [showRecurrence, setShowRecurrence] = useState(false);
  const [fetchingRate, setFetchingRate] = useState(false);
  const [rateError, setRateError] = useState<string | null>(null);
  const [rateUpdatedAt, setRateUpdatedAt] = useState<Date | null>(null);
  const [rateNowTick, setRateNowTick] = useState(0);

  useEffect(() => {
    if (!savingsAccounts.length) return;
    const nextFrom = savingsAccounts.find((acct) => acct.id === form.fromAccountId)?.id ?? savingsAccounts[0]?.id ?? "";
    const fromCurrency = savingsAccounts.find((acct) => acct.id === nextFrom)?.currency;
    const eligibleTo = savingsAccounts.filter(
      (acct) => acct.id !== nextFrom && acct.currency !== fromCurrency,
    );
    const nextTo = eligibleTo.find((acct) => acct.id === form.toAccountId)?.id ?? eligibleTo[0]?.id ?? "";
    setForm((prev) => ({
      ...prev,
      fromAccountId: nextFrom,
      toAccountId: nextTo,
    }));
  }, [savingsAccounts, form.fromAccountId, form.toAccountId]);

  useEffect(() => {
    if (!rateUpdatedAt) return;
    const elapsed = Date.now() - rateUpdatedAt.getTime();
    const remaining = 60000 - elapsed;
    if (remaining <= 0) {
      setRateNowTick((tick) => tick + 1);
      return;
    }
    const timeoutId = window.setTimeout(() => setRateNowTick((tick) => tick + 1), remaining);
    return () => window.clearTimeout(timeoutId);
  }, [rateUpdatedAt]);

  const fromAccount = savingsAccounts.find((acct) => acct.id === form.fromAccountId) ?? null;
  const toAccount = savingsAccounts.find((acct) => acct.id === form.toAccountId) ?? null;
  const toAccounts = useMemo(() => {
    if (!fromAccount) return [];
    return savingsAccounts.filter((acct) => acct.id !== fromAccount.id && acct.currency !== fromAccount.currency);
  }, [fromAccount, savingsAccounts]);
  const rateUpdatedLabel = rateUpdatedAt
    ? Date.now() - rateUpdatedAt.getTime() < 60000
      ? "Updated just now"
      : `Updated ${rateUpdatedAt.toLocaleTimeString()}`
    : null;

  const handleFieldChange = (event: ChangeEvent<HTMLInputElement | HTMLSelectElement>) => {
    const { name, value } = event.target;
    setForm((prev) => {
      const next = { ...prev, [name]: value };
      const debit = Number(name === "debitAmount" ? value : next.debitAmount);
      const credit = Number(name === "creditAmount" ? value : next.creditAmount);
      const rate = Number(name === "rate" ? value : next.rate);
      if (name === "debitAmount" && Number.isFinite(debit) && Number.isFinite(rate) && rate > 0) {
        next.creditAmount = (debit * rate).toFixed(2);
      }
      if (name === "rate" && Number.isFinite(rate) && Number.isFinite(debit) && debit > 0) {
        next.creditAmount = (debit * rate).toFixed(2);
      }
      if (name === "creditAmount" && Number.isFinite(credit) && Number.isFinite(debit) && debit > 0) {
        next.rate = (credit / debit).toFixed(4);
      }
      return next;
    });
  };

  const fetchRate = async () => {
    if (!fromAccount || !toAccount) return;
    setFetchingRate(true);
    setRateError(null);
    try {
      const rateValue = await (async () => {
        let lastError: Error | null = null;
        try {
          const url = new URL("https://api.frankfurter.app/latest");
          url.searchParams.set("from", fromAccount.currency);
          url.searchParams.set("to", toAccount.currency);
          const response = await fetch(url.toString());
          if (!response.ok) {
            throw new Error(`Rate request failed (${response.status})`);
          }
          const payload = await response.json().catch(() => null);
          if (payload?.rates?.[toAccount.currency]) return payload.rates[toAccount.currency];
        } catch (error) {
          lastError = error instanceof Error ? error : new Error("Rate request failed");
        }

        try {
          const response = await fetch(`https://open.er-api.com/v6/latest/${fromAccount.currency}`);
          if (!response.ok) {
            throw new Error(`Rate request failed (${response.status})`);
          }
          const payload = await response.json().catch(() => null);
          if (payload?.rates?.[toAccount.currency]) return payload.rates[toAccount.currency];
        } catch (error) {
          lastError = error instanceof Error ? error : new Error("Rate request failed");
        }

        if (lastError) throw lastError;
        return null;
      })();
      if (!rateValue) throw new Error("Rate unavailable");
      setForm((prev) => {
        const debit = Number(prev.debitAmount);
        const next = { ...prev, rate: Number(rateValue).toFixed(4) };
        if (Number.isFinite(debit) && debit > 0) {
          next.creditAmount = (debit * rateValue).toFixed(2);
        }
        return next;
      });
      setRateUpdatedAt(new Date());
    } catch (error) {
      notifyError("Unable to fetch rate", error);
      setRateError(getErrorMessage(error));
    } finally {
      setFetchingRate(false);
    }
  };

  const handleSubmit = async (event: FormEvent) => {
    event.preventDefault();
    const debitAmount = Number(form.debitAmount);
    const creditAmount = Number(form.creditAmount);
    if (
      !fromAccount ||
      !toAccount ||
      fromAccount.currency === toAccount.currency ||
      !Number.isFinite(debitAmount) ||
      !Number.isFinite(creditAmount) ||
      debitAmount <= 0 ||
      creditAmount <= 0
    )
      return;
    await onSubmit({
      fromAccountId: form.fromAccountId,
      toAccountId: form.toAccountId,
      debitAmount,
      creditAmount,
      date: form.date,
      reference: form.reference || undefined,
      recurrence: form.recurrence,
      recurrenceCount: form.recurrenceCount ? Number(form.recurrenceCount) : undefined,
      recurrenceEndDate: form.recurrenceEndDate || undefined,
    });
    onClose();
  };

  const canSubmit =
    Boolean(fromAccount && toAccount) &&
    fromAccount?.currency !== toAccount?.currency &&
    Number(form.debitAmount) > 0 &&
    Number(form.creditAmount) > 0;

  return (
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="modal-card w-full max-w-xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">Remittance</p>
            <p className="text-2xl font-semibold text-white">Move money across currencies</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
          >
            Close
          </button>
        </div>
        <form className="space-y-3 text-sm text-white" onSubmit={handleSubmit}>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">From account</span>
              <select
                name="fromAccountId"
                value={form.fromAccountId}
                onChange={handleFieldChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              >
                {savingsAccounts.map((account) => (
                  <option key={account.id} value={account.id}>
                    {account.name} · {account.currency}
                  </option>
                ))}
              </select>
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">To account</span>
              <select
                name="toAccountId"
                value={form.toAccountId}
                onChange={handleFieldChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              >
                {toAccounts.length ? (
                  toAccounts.map((account) => (
                    <option key={account.id} value={account.id}>
                      {account.name} · {account.currency}
                    </option>
                  ))
                ) : (
                  <option value="">No matching currency account</option>
                )}
              </select>
            </label>
          </div>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">
                Debit amount {fromAccount ? `(${fromAccount.currency})` : ""}
              </span>
              <input
                type="number"
                name="debitAmount"
                value={form.debitAmount}
                onChange={handleFieldChange}
                min="0"
                step="0.01"
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                required
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">
                Credit amount {toAccount ? `(${toAccount.currency})` : ""}
              </span>
              <input
                type="number"
                name="creditAmount"
                value={form.creditAmount}
                onChange={handleFieldChange}
                min="0"
                step="0.01"
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                required
              />
            </label>
          </div>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">
                Exchange rate {fromAccount && toAccount ? `(${fromAccount.currency} → ${toAccount.currency})` : ""}
              </span>
              <input
                type="number"
                name="rate"
                value={form.rate}
                onChange={handleFieldChange}
                min="0"
                step="0.0001"
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              />
              {rateUpdatedLabel ? (
                <span className="text-[11px] uppercase tracking-[0.3em] text-slate-400">{rateUpdatedLabel}</span>
              ) : null}
            </label>
            <div className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Rate helper</span>
              <button
                type="button"
                onClick={fetchRate}
                disabled={fetchingRate || !fromAccount || !toAccount}
                className="inline-flex items-center justify-center rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-xs font-semibold text-white transition hover:border-white/40 disabled:cursor-not-allowed disabled:opacity-60"
              >
                {fetchingRate ? "Fetching…" : "Fetch rate"}
              </button>
              {rateError ? <p className="text-xs text-rose-200">{rateError}</p> : null}
            </div>
          </div>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Date</span>
              <input
                type="date"
                name="date"
                value={form.date}
                onChange={handleFieldChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                required
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Reference</span>
              <input
                type="text"
                name="reference"
                value={form.reference}
                onChange={handleFieldChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                placeholder="Optional note"
              />
            </label>
          </div>
          <div className="flex flex-col gap-2 rounded-2xl border border-white/15 bg-white/5 px-3 py-3">
            <div className="flex items-center justify-between">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Recurrence</span>
              <button
                type="button"
                onClick={() =>
                  setShowRecurrence((prev) => {
                    const next = !prev;
                    if (!next) {
                      setForm((f) => ({
                        ...f,
                        recurrence: "NONE",
                        recurrenceCount: "",
                        recurrenceEndDate: "",
                      }));
                    }
                    return next;
                  })
                }
                className={`inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-semibold ${
                  showRecurrence ? "border-white/70 bg-white/15 text-white" : "border-white/20 bg-white/5 text-slate-300"
                }`}
              >
                {showRecurrence ? "Hide options" : "Recurring"}
              </button>
            </div>
            {showRecurrence && (
              <div className="grid gap-3 md:grid-cols-2">
                <label className="flex flex-col gap-1 md:col-span-2">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Cadence</span>
                  <select
                    name="recurrence"
                    value={form.recurrence}
                    onChange={handleFieldChange}
                    className="rounded-full border border-white/20 bg-white/10 px-3 py-2 text-xs text-white"
                  >
                    {recurrenceOptions.map((option) => (
                      <option key={option} value={option}>
                        {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\\b\\w/g, (c) => c.toUpperCase())}
                      </option>
                    ))}
                  </select>
                </label>
                {form.recurrence !== "NONE" && (
                  <>
                    <label className="flex flex-col gap-1">
                      <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End after</span>
                      <input
                        type="number"
                        name="recurrenceCount"
                        value={form.recurrenceCount}
                        onChange={handleFieldChange}
                        min="1"
                        step="1"
                        className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                        placeholder="e.g., 6 occurrences"
                      />
                    </label>
                    <label className="flex flex-col gap-1">
                      <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End on</span>
                      <input
                        type="date"
                        name="recurrenceEndDate"
                        value={form.recurrenceEndDate}
                        onChange={handleFieldChange}
                        className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                      />
                    </label>
                  </>
                )}
              </div>
            )}
          </div>
          <div className="flex justify-end">
            <button
              type="submit"
              disabled={!canSubmit}
              className="inline-flex items-center gap-2 rounded-full border border-white/25 bg-white/10 px-4 py-2 text-sm font-semibold text-white shadow-[0_8px_24px_rgba(0,0,0,0.35)] transition hover:border-white/50 hover:bg-white/15 disabled:cursor-not-allowed disabled:opacity-60"
            >
              Save remittance
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

type AddIncomeDialogProps = {
  categories: MetadataCategory[];
  accounts: AccountItem[];
  displayCurrency: string;
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  onClose: () => void;
  onSubmit: (payload: IncomeFormData) => Promise<void> | void;
};

function AddIncomeDialog({
  categories,
  accounts,
  displayCurrency,
  currencyOptions,
  onCurrencyChange,
  onClose,
  onSubmit,
}: AddIncomeDialogProps) {
  const options = currencyOptions.length ? currencyOptions : [displayCurrency || "INR"];
  return (
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="modal-card w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">New income</p>
            <p className="text-2xl font-semibold text-white">Log salary, bonus, or passive intake</p>
          </div>
          <div className="flex items-center gap-2">
            <label className="flex items-center gap-2 rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs text-white">
              <span className="uppercase tracking-[0.3em] text-[10px] text-slate-300">Currency</span>
              <select
                value={displayCurrency}
                onChange={(event) => onCurrencyChange(event.target.value)}
                className="bg-transparent text-white focus:outline-none"
              >
                {options.map((currency) => (
                  <option key={currency} value={currency} className="bg-slate-900">
                    {currency}
                  </option>
                ))}
              </select>
            </label>
            <button
              type="button"
              onClick={onClose}
              className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
            >
              Close
            </button>
          </div>
        </div>
        <AddIncomeForm
          categories={categories}
          accounts={accounts}
          displayCurrency={displayCurrency}
          onSubmit={onSubmit}
          onSubmitted={onClose}
        />
      </div>
    </div>
  );
}

type AddInvestmentDialogProps = {
  accounts: AccountItem[];
  displayCurrency: string;
  currencyOptions: string[];
  onCurrencyChange: (currency: string) => void;
  onClose: () => void;
  onSubmit: (payload: {
    date: string;
    accountId: string | null;
    amount: number;
    note?: string;
    description?: string;
    recurrence?: Recurrence;
    recurrenceEndDate?: string | null;
    recurrenceCount?: number | null;
  }) => Promise<void> | void;
};

function AddInvestmentDialog({
  accounts,
  displayCurrency,
  currencyOptions,
  onCurrencyChange,
  onClose,
  onSubmit,
}: AddInvestmentDialogProps) {
  const options = currencyOptions.length ? currencyOptions : [displayCurrency || "INR"];
  return (
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="modal-card w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">New investment</p>
            <p className="text-2xl font-semibold text-white">Log a contribution or buy</p>
          </div>
          <div className="flex items-center gap-2">
            <label className="flex items-center gap-2 rounded-full border border-white/20 bg-white/5 px-3 py-1 text-xs text-white">
              <span className="uppercase tracking-[0.3em] text-[10px] text-slate-300">Currency</span>
              <select
                value={displayCurrency}
                onChange={(event) => onCurrencyChange(event.target.value)}
                className="bg-transparent text-white focus:outline-none"
              >
                {options.map((currency) => (
                  <option key={currency} value={currency} className="bg-slate-900">
                    {currency}
                  </option>
                ))}
              </select>
            </label>
            <button
              type="button"
              onClick={onClose}
              className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
            >
              Close
            </button>
          </div>
        </div>
        <AddInvestmentForm accounts={accounts} onSubmit={onSubmit} onSubmitted={onClose} />
      </div>
    </div>
  );
}

type AddIncomeFormProps = {
  categories: MetadataCategory[];
  accounts: AccountItem[];
  displayCurrency: string;
  onSubmit: (payload: IncomeFormData) => Promise<void> | void;
  onSubmitted: () => void;
};

function AddIncomeForm({
  categories,
  accounts,
  displayCurrency,
  onSubmit,
  onSubmitted,
}: AddIncomeFormProps) {
  const today = new Date().toISOString().slice(0, 10);
  const [form, setForm] = useState({
    amount: "",
    categoryId: categories[0]?.id ?? "",
    accountId: accounts[0]?.id ?? "",
    receivedDate: today,
    currency: displayCurrency,
    description: "",
    notes: "",
    recurrence: "NONE",
    recurrenceEndDate: "",
    recurrenceCount: "",
  });
  const [showRecurrence, setShowRecurrence] = useState(false);

  useEffect(() => {
    if (!categories.length) return;
    let cancelled = false;
    Promise.resolve().then(() => {
      if (cancelled) return;
      setForm((prev) => ({
        ...prev,
        categoryId: categories.find((category) => category.id === prev.categoryId)?.id ?? categories[0]?.id ?? "",
      }));
    });
    return () => {
      cancelled = true;
    };
  }, [categories]);

  useEffect(() => {
    if (!accounts.length) return;
    let cancelled = false;
    Promise.resolve().then(() => {
      if (cancelled) return;
      setForm((prev) => ({
        ...prev,
        accountId: accounts.find((account) => account.id === prev.accountId)?.id ?? accounts[0]?.id ?? "",
      }));
    });
    return () => {
      cancelled = true;
    };
  }, [accounts]);

  useEffect(() => {
    if (!displayCurrency) return;
    let cancelled = false;
    Promise.resolve().then(() => {
      if (cancelled) return;
      setForm((prev) => ({
        ...prev,
        currency: displayCurrency,
      }));
    });
    return () => {
      cancelled = true;
    };
  }, [displayCurrency]);

  const handleChange = (event: ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) => {
    const { name, value, type, checked } = event.target;
    const nextValue = type === "checkbox" ? checked : value;
    if (name === "recurrence") setShowRecurrence(true);
    setForm((prev) => ({ ...prev, [name]: nextValue }));
  };

  const handleSubmit = async (event: FormEvent) => {
    event.preventDefault();
    const amountValue = Number(form.amount);
    if (!Number.isFinite(amountValue) || amountValue <= 0) return;
    const notes = form.notes.trim();
    await onSubmit({
      amount: amountValue,
      categoryId: form.categoryId,
      accountId: form.accountId || null,
      receivedDate: form.receivedDate,
      currency: form.currency,
      description: form.description.trim(),
      notes: notes || undefined,
      recurrence: form.recurrence,
      recurrenceEndDate: form.recurrenceEndDate || undefined,
      recurrenceCount: form.recurrenceCount ? Number(form.recurrenceCount) : undefined,
    });
    onSubmitted();
  };

  const canSubmit = Number(form.amount) > 0 && Boolean(form.categoryId) && Boolean(form.receivedDate);

  return (
    <form className="space-y-4 text-sm text-white" onSubmit={handleSubmit}>
      <div className="grid gap-4 sm:grid-cols-2">
        <label className="space-y-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Amount</span>
          <input
            type="number"
            name="amount"
            value={form.amount}
            onChange={handleChange}
            className="w-full rounded-2xl border border-white/20 bg-white/10 px-4 py-3 text-white"
            required
            min="0"
            step="0.01"
          />
        </label>
        <label className="space-y-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Category</span>
          <select
            name="categoryId"
            value={form.categoryId}
            onChange={handleChange}
            className="w-full rounded-2xl border border-white/20 bg-white/10 px-4 py-3 text-white"
            required
          >
            {categories.map((category) => (
              <option key={category.id} value={category.id}>
                {category.name}
              </option>
            ))}
          </select>
        </label>
        <label className="space-y-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Account</span>
          <select
            name="accountId"
            value={form.accountId}
            onChange={handleChange}
            className="w-full rounded-2xl border border-white/20 bg-white/10 px-4 py-3 text-white"
          >
            <option value="">Unassigned</option>
            {accounts.map((account) => (
              <option key={account.id} value={account.id}>
                {account.name} · {account.currency}
              </option>
            ))}
          </select>
        </label>
        <label className="space-y-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Currency</span>
          <div className="w-full rounded-2xl border border-white/20 bg-white/10 px-4 py-3 text-sm text-white">
            {form.currency}
          </div>
        </label>
      </div>

      <label className="space-y-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Received on</span>
        <input
          type="date"
          name="receivedDate"
          value={form.receivedDate}
          onChange={handleChange}
          className="w-full rounded-2xl border border-white/20 bg-white/10 px-4 py-3 text-white"
          required
        />
      </label>

      <label className="space-y-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Description</span>
        <input
          type="text"
          name="description"
          value={form.description}
          onChange={handleChange}
          className="w-full rounded-2xl border border-white/20 bg-white/10 px-4 py-3 text-white"
          placeholder="e.g., Salary - Feb or ESOP bonus"
        />
      </label>

      <label className="space-y-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Notes</span>
        <textarea
          name="notes"
          value={form.notes}
          onChange={handleChange}
          className="w-full rounded-2xl border border-white/20 bg-white/10 px-4 py-3 text-white"
          rows={3}
          placeholder="Optional context or reference"
        />
      </label>

      <div className="flex flex-col gap-2 rounded-2xl border border-white/15 bg-white/5 px-3 py-3">
        <div className="flex items-center justify-between">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Recurrence</span>
          <button
            type="button"
            onClick={() =>
              setShowRecurrence((prev) => {
                const next = !prev;
                if (!next) {
                  setForm((f) => ({ ...f, recurrence: "NONE", recurrenceEndDate: "", recurrenceCount: "" }));
                }
                return next;
              })
            }
            className={`inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-semibold ${
              showRecurrence ? "border-white/70 bg-white/15 text-white" : "border-white/20 bg-white/5 text-slate-300"
            }`}
          >
            {showRecurrence ? "Hide options" : "Recurring"}
          </button>
        </div>
        {showRecurrence && (
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1 md:col-span-2">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Cadence</span>
              <select
                name="recurrence"
                value={form.recurrence}
                onChange={handleChange}
                className="rounded-full border border-white/20 bg-white/10 px-3 py-2 text-xs text-white"
              >
                {recurrenceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\b\w/g, (c) => c.toUpperCase())}
                  </option>
                ))}
              </select>
            </label>
            {form.recurrence !== "NONE" && (
              <>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End after</span>
                  <input
                    type="number"
                    name="recurrenceCount"
                    value={form.recurrenceCount}
                    onChange={handleChange}
                    min="1"
                    step="1"
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="e.g., 6 occurrences"
                  />
                </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End on</span>
                  <input
                    type="date"
                    name="recurrenceEndDate"
                    value={form.recurrenceEndDate}
                    onChange={handleChange}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                  />
                </label>
              </>
            )}
          </div>
        )}
      </div>

      <div className="flex justify-end">
        <button
          type="submit"
          disabled={!canSubmit}
          className="inline-flex items-center gap-2 rounded-full border border-white/25 bg-white/10 px-4 py-2 text-sm font-semibold text-white shadow-[0_8px_24px_rgba(0,0,0,0.35)] transition hover:border-white/50 hover:bg-white/15 disabled:cursor-not-allowed disabled:opacity-60"
        >
          Save income
        </button>
      </div>
    </form>
  );
}

type EditProfileDialogProps = {
  profile: ResidentProfile;
  floors: string[];
  onClose: () => void;
  onSave: (profile: ResidentProfile) => void;
};

function EditProfileDialog({ profile, floors, onClose, onSave }: EditProfileDialogProps) {
  const [form, setForm] = useState({
    name: profile.name,
    floor: profile.floor,
    role: profile.role,
    contact: profile.contact,
  });

  const handleChange = (event: ChangeEvent<HTMLInputElement | HTMLSelectElement>) => {
    const { name, value } = event.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleSubmit = (event: FormEvent) => {
    event.preventDefault();
    onSave({ ...profile, ...form });
  };

  return (
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="modal-card w-full max-w-md rounded-3xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">Profile</p>
            <p className="text-2xl font-semibold text-white">Edit resident</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
          >
            Close
          </button>
        </div>
        <form className="space-y-3 text-sm" onSubmit={handleSubmit}>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Full name</span>
            <input
              type="text"
              name="name"
              value={form.name}
              onChange={handleChange}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              required
            />
          </label>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Role</span>
            <input
              type="text"
              name="role"
              value={form.role}
              onChange={handleChange}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              required
            />
          </label>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Contact</span>
            <input
              type="email"
              name="contact"
              value={form.contact}
              onChange={handleChange}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              required
            />
          </label>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Floor</span>
            <select
              name="floor"
              value={form.floor}
              onChange={handleChange}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            >
              {floors.map((floor) => (
                <option key={floor} value={floor}>
                  {floor}
                </option>
              ))}
            </select>
          </label>
          <div className="flex justify-end">
            <button
              type="submit"
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-xs font-semibold text-white hover:border-white/60"
            >
              Save changes
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

/* Payments dialog/form removed (not relevant for personal expenses app).
type AddPaymentFormProps = {
  floors: string[];
  vendors: string[];
  accounts: AccountItem[];
  onSubmit: (payload: PaymentFormSubmission) => Promise<void> | void;
  onSubmitted: () => void;
};

function AddPaymentForm({ floors, vendors, accounts, onSubmit, onSubmitted }: AddPaymentFormProps) {
  const today = new Date().toISOString().slice(0, 10);
  const [mode, setMode] = useState<"peer" | "vendor">("peer");
  const [peerData, setPeerData] = useState<PeerTransferFormData>({
    from: floors[0] ?? "",
    to: floors[1] ?? floors[0] ?? "",
    amount: "",
    date: today,
    reference: "",
    recurrence: "NONE",
  });
  const [vendorData, setVendorData] = useState<VendorPaymentFormData>({
    vendor: vendors[0] ?? "",
    service: "",
    amount: "",
    from: floors[0] ?? "",
    accountId: "",
    invoiceDate: today,
    dueDate: today,
    method: "UPI",
    reference: "",
    status: "DUE",
    recurrence: "NONE",
  });
  const [showRecurrence, setShowRecurrence] = useState(false);
  useEffect(() => {
    if (!floors.length) return;
    let cancelled = false;
    Promise.resolve().then(() => {
      if (cancelled) return;
      setPeerData((prev) => {
        const fallbackTo = floors[1] ?? floors[0];
        return {
          ...prev,
          from: floors.includes(prev.from) ? prev.from : floors[0],
          to: floors.includes(prev.to) ? prev.to : fallbackTo,
        };
      });
      setVendorData((prev) => ({
        ...prev,
        from: floors.includes(prev.from) ? prev.from : floors[0],
        accountId: accounts.find((acct) => acct.id === prev.accountId)?.id ?? accounts[0]?.id ?? "",
      }));
    });
    return () => {
      cancelled = true;
    };
  }, [floors, accounts]);
  useEffect(() => {
    if (!vendors.length) return;
    let cancelled = false;
    Promise.resolve().then(() => {
      if (cancelled) return;
      setVendorData((prev) => ({
        ...prev,
        vendor: vendors.includes(prev.vendor) ? prev.vendor : vendors[0],
      }));
    });
    return () => {
      cancelled = true;
    };
  }, [vendors]);

  const peerDisabled =
    floors.length < 1 ||
    !peerData.from ||
    !peerData.to ||
    peerData.from === peerData.to ||
    Number(peerData.amount) <= 0 ||
    !peerData.date;
  const vendorDisabled =
    floors.length < 1 ||
    vendors.length < 1 ||
    !vendorData.vendor ||
    !vendorData.service ||
    !vendorData.from ||
    !vendorData.accountId ||
    Number(vendorData.amount) <= 0 ||
    !vendorData.invoiceDate ||
    !vendorData.dueDate;

  const handleSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (mode === "peer") {
      await onSubmit({
        kind: "peer",
        data: {
          ...peerData,
        },
      });
    } else {
      await onSubmit({
        kind: "vendor",
        data: {
          ...vendorData,
        },
      });
    }
    onSubmitted();
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-6 text-sm text-white">
      <div className="flex gap-3">
        {[
          { id: "peer", label: "User → User" },
          { id: "vendor", label: "User → Vendor" },
        ].map((option) => (
          <button
            key={option.id}
            type="button"
            onClick={() => setMode(option.id as "peer" | "vendor")}
            className={`flex-1 rounded-2xl border px-4 py-3 font-semibold ${
              mode === option.id ? "border-white/60 bg-white/10" : "border-white/10 text-slate-300"
            }`}
          >
            {option.label}
          </button>
        ))}
      </div>

      {mode === "peer" ? (
        <div className="grid gap-4 md:grid-cols-2">
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">From</span>
            <select
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              value={peerData.from}
              onChange={(event) => setPeerData((prev) => ({ ...prev, from: event.target.value }))}
              required
            >
              <option value="" disabled>
                Select payer
              </option>
              {floors.map((floor) => (
                <option key={floor} value={floor}>
                  {floor}
                </option>
              ))}
            </select>
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">To</span>
            <select
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              value={peerData.to}
              onChange={(event) => setPeerData((prev) => ({ ...prev, to: event.target.value }))}
              required
            >
              <option value="" disabled>
                Select receiver
              </option>
              {floors.map((floor) => (
                <option key={floor} value={floor}>
                  {floor}
                </option>
              ))}
            </select>
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Amount</span>
            <input
              type="number"
              min={0}
              step={1}
              inputMode="decimal"
              value={peerData.amount}
              onChange={(event) => setPeerData((prev) => ({ ...prev, amount: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              required
            />
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Transfer date</span>
            <input
              type="date"
              value={peerData.date}
              onChange={(event) => setPeerData((prev) => ({ ...prev, date: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              required
            />
          </label>
          <label className="md:col-span-2 space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Reference / Notes</span>
            <input
              type="text"
              value={peerData.reference ?? ""}
              onChange={(event) => setPeerData((prev) => ({ ...prev, reference: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              placeholder="UPI/NEFT ref, spreadsheet link, etc."
            />
          </label>
        </div>
      ) : (
        <div className="grid gap-4 md:grid-cols-2">
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">From</span>
            <select
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              value={vendorData.from}
              onChange={(event) => setVendorData((prev) => ({ ...prev, from: event.target.value }))}
              required
            >
              <option value="" disabled>
                Select payer
              </option>
              {floors.map((floor) => (
                <option key={floor} value={floor}>
                  {floor}
                </option>
              ))}
            </select>
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Vendor</span>
            <input
              type="text"
              value={vendorData.vendor}
              onChange={(event) => setVendorData((prev) => ({ ...prev, vendor: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              required
            />
          </label>
            <label className="space-y-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Service</span>
              <input
                type="text"
                value={vendorData.service}
              onChange={(event) => setVendorData((prev) => ({ ...prev, service: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              placeholder="e.g. Lift AMC"
              required
            />
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Account</span>
            <select
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              value={vendorData.accountId}
              onChange={(event) => setVendorData((prev) => ({ ...prev, accountId: event.target.value }))}
            >
              {accounts.map((account) => (
                <option key={account.id} value={account.id}>
                  {account.name} · {account.currency}
                </option>
              ))}
              {!accounts.length && <option value="">No accounts</option>}
            </select>
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Amount</span>
            <input
              type="number"
              min={0}
              step={1}
              inputMode="decimal"
              value={vendorData.amount}
              onChange={(event) => setVendorData((prev) => ({ ...prev, amount: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              required
            />
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Payment method</span>
            <input
              type="text"
              value={vendorData.method}
              onChange={(event) => setVendorData((prev) => ({ ...prev, method: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              placeholder="UPI / NEFT / Card"
              required
            />
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Invoice date</span>
            <input
              type="date"
              value={vendorData.invoiceDate}
              onChange={(event) => setVendorData((prev) => ({ ...prev, invoiceDate: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              required
            />
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Due date</span>
            <input
              type="date"
              value={vendorData.dueDate}
              onChange={(event) => setVendorData((prev) => ({ ...prev, dueDate: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              required
            />
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Reference</span>
            <input
              type="text"
              value={vendorData.reference}
              onChange={(event) => setVendorData((prev) => ({ ...prev, reference: event.target.value }))}
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              placeholder="Invoice # / UPI ref"
              required
            />
          </label>
          <label className="space-y-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-400">Status</span>
            <select
              className="w-full rounded-2xl border border-white/20 bg-white/5 px-4 py-3 text-white"
              value={vendorData.status}
              onChange={(event) =>
                setVendorData((prev) => ({ ...prev, status: event.target.value as VendorPaymentRecord["status"] }))
              }
            >
              {["DUE", "SCHEDULED", "PAID"].map((status) => (
                <option key={status} value={status}>
                  {status}
                </option>
              ))}
            </select>
          </label>
        </div>
      )}
      <div className="flex flex-col gap-2 rounded-2xl border border-white/15 bg-white/5 px-3 py-3">
        <div className="flex items-center justify-between">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Recurrence</span>
          <button
            type="button"
            onClick={() =>
              setShowRecurrence((prev) => {
                const next = !prev;
                if (!next) {
                  setPeerData((p) => ({ ...p, recurrence: "NONE" }));
                  setVendorData((v) => ({ ...v, recurrence: "NONE" }));
                }
                return next;
              })
            }
            className={`inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-semibold ${
              showRecurrence ? "border-white/70 bg-white/15 text-white" : "border-white/20 bg-white/5 text-slate-300"
            }`}
          >
            {showRecurrence ? "Hide options" : "Recurring"}
          </button>
        </div>
        {showRecurrence && (
          <select
            className="w-full rounded-full border border-white/20 bg-white/10 px-3 py-2 text-xs text-white"
            value={mode === "peer" ? peerData.recurrence : vendorData.recurrence}
            onChange={(event) => {
              const recurrence = event.target.value as Recurrence;
              if (mode === "peer") {
                setPeerData((prev) => ({ ...prev, recurrence }));
              } else {
                setVendorData((prev) => ({ ...prev, recurrence }));
              }
            }}
          >
            {recurrenceOptions.map((option) => (
              <option key={option} value={option}>
                {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\b\w/g, (c) => c.toUpperCase())}
              </option>
            ))}
          </select>
        )}
      </div>
      <div className="flex justify-end">
        <button
          type="submit"
          disabled={mode === "peer" ? peerDisabled : vendorDisabled}
          className="inline-flex items-center gap-2 rounded-full bg-white text-slate-900 px-6 py-2 text-sm font-semibold shadow-lg shadow-indigo-500/20 transition hover:bg-white/90 disabled:cursor-not-allowed disabled:opacity-60"
        >
          <Wallet2 className="h-4 w-4" /> Save payment
        </button>
      </div>
    </form>
  );
}
*/

function GoalDialog({
  onClose,
  onSubmit,
  goal,
  currencyOptions,
  displayCurrency,
}: {
  onClose: () => void;
  onSubmit: (goal: GoalFormValues) => void;
  goal: GoalItem | null;
  currencyOptions: string[];
  displayCurrency: string;
}) {
  const [form, setForm] = useState({
    name: goal?.name ?? "",
    type: goal?.type ?? ("OTHER" as GoalItem["type"]),
    status: goal?.status ?? ("NOT_STARTED" as GoalItem["status"]),
    currency: goal?.currency ?? displayCurrency ?? "INR",
    targetAmount: goal ? String(goal.targetAmount) : "",
    currentAmount: goal ? String(goal.currentAmount) : "",
    targetDate: goal?.targetDate ?? "",
    priority: goal ? String(goal.priority) : "3",
    notes: goal?.notes ?? "",
  });

  const handleChange = (event: ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) => {
    const { name, value } = event.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleSubmit = (event: FormEvent) => {
    event.preventDefault();
    if (!form.name.trim()) return;
    onSubmit({
      name: form.name.trim(),
      description: undefined,
      type: form.type,
      status: form.status,
      currency: form.currency,
      targetAmount: Number(form.targetAmount) || 0,
      currentAmount: Number(form.currentAmount) || 0,
      targetDate: form.targetDate || undefined,
      startDate: goal?.startDate,
      completedDate: goal?.completedDate,
      priority: Number(form.priority) || 3,
      progress: 0, // Will be calculated on backend
      notes: form.notes || undefined,
      attachments: goal?.attachments ?? [],
    });
    onClose();
  };

  return (
    <div className="modal-backdrop fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="modal-card w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">
              {goal ? "Edit goal" : "New goal"}
            </p>
            <p className="text-2xl font-semibold text-white">
              {goal ? "Update financial goal" : "Add financial goal"}
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
          >
            Close
          </button>
        </div>
        <form className="grid gap-4 text-sm text-white" onSubmit={handleSubmit}>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Goal name</span>
            <input
              type="text"
              name="name"
              value={form.name}
              onChange={handleChange}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              required
            />
          </label>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Type</span>
              <select
                name="type"
                value={form.type}
                onChange={handleChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              >
                <option value="SAVINGS">Savings</option>
                <option value="DEBT_PAYOFF">Debt Payoff</option>
                <option value="INVESTMENT">Investment</option>
                <option value="EXPENSE_REDUCTION">Expense Reduction</option>
                <option value="INCOME_INCREASE">Income Increase</option>
                <option value="EMERGENCY_FUND">Emergency Fund</option>
                <option value="OTHER">Other</option>
              </select>
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Status</span>
              <select
                name="status"
                value={form.status}
                onChange={handleChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              >
                <option value="NOT_STARTED">Not Started</option>
                <option value="IN_PROGRESS">In Progress</option>
                <option value="ACHIEVED">Achieved</option>
                <option value="ABANDONED">Abandoned</option>
              </select>
            </label>
          </div>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Currency</span>
            <select
              name="currency"
              value={form.currency}
              onChange={handleChange}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            >
              {currencyOptions.map((currency) => (
                <option key={currency} value={currency}>
                  {currency}
                </option>
              ))}
            </select>
          </label>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Target Amount</span>
              <input
                type="number"
                name="targetAmount"
                value={form.targetAmount}
                onChange={handleChange}
                min="0"
                step="1"
                inputMode="decimal"
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                required
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Current Amount</span>
              <input
                type="number"
                name="currentAmount"
                value={form.currentAmount}
                onChange={handleChange}
                min="0"
                step="1"
                inputMode="decimal"
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              />
            </label>
          </div>
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Target Date</span>
              <input
                type="date"
                name="targetDate"
                value={form.targetDate}
                onChange={handleChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Priority</span>
              <select
                name="priority"
                value={form.priority}
                onChange={handleChange}
                className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              >
                <option value="1">High</option>
                <option value="2">Medium</option>
                <option value="3">Low</option>
              </select>
            </label>
          </div>
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Notes</span>
            <textarea
              name="notes"
              value={form.notes}
              onChange={handleChange}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
              rows={3}
            />
          </label>
          <button
            type="submit"
            className="inline-flex items-center justify-center rounded-full bg-white text-slate-900 px-4 py-2 text-sm font-semibold shadow-lg shadow-indigo-500/20 transition hover:bg-white/90 disabled:cursor-not-allowed disabled:opacity-60"
          >
            {goal ? "Save changes" : "Save goal"}
          </button>
        </form>
      </div>
    </div>
  );
}

function AddExpenseForm({
  expenseCategories,
  accounts,
  onSubmit,
  onSubmitted,
}: AddExpenseFormComponentProps) {
  const groupedExpenseCategories = useMemo(() => {
    const groups = new Map<string, MetadataCategory[]>();
    expenseCategories.forEach((category) => {
      const group = category.group ?? "Other";
      const list = groups.get(group) ?? [];
      list.push(category);
      groups.set(group, list);
    });
    return groups;
  }, [expenseCategories]);
  const groupOptions = useMemo(() => Array.from(groupedExpenseCategories.keys()), [groupedExpenseCategories]);
  const [form, setForm] = useState({
    date: new Date().toISOString().slice(0, 10),
    description: "",
    group: groupOptions[0] ?? "Other",
    categoryId: expenseCategories[0]?.id ?? "",
    accountId: accounts[0]?.id ?? "",
    amount: "",
    notes: "",
    recurrence: "NONE" as Recurrence,
    recurrenceEndDate: "",
    recurrenceCount: "",
  });
  const [showRecurrence, setShowRecurrence] = useState(false);
  const [descriptionTouched, setDescriptionTouched] = useState(false);

  const safeGroup = groupOptions.includes(form.group) ? form.group : groupOptions[0] ?? "Other";
  const groupHeads = groupedExpenseCategories.get(safeGroup) ?? [];
  const safeCategoryId =
    groupHeads.find((category) => category.id === form.categoryId)?.id ?? groupHeads[0]?.id ?? form.categoryId;
  const selectedCategoryName = groupHeads.find((category) => category.id === safeCategoryId)?.name ?? "";
  const safeAccountId =
    accounts.find((account) => account.id === form.accountId)?.id ??
    accounts[0]?.id ??
    form.accountId;

  const handleChange = (
    event: ChangeEvent<HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement>,
  ) => {
    const { name, value } = event.target;
    const nextValue = value;
    if (name === "description") {
      setDescriptionTouched(true);
    }
    if (name === "recurrence") setShowRecurrence(true);
    setForm((prev) => ({ ...prev, [name]: nextValue }));
  };

  const handleSubmit = (event: FormEvent) => {
    event.preventDefault();
    const selectedCategory = expenseCategories.find((category) => category.id === safeCategoryId);
    if (!selectedCategory) return;

    onSubmit({
      date: form.date,
      description: descriptionTouched ? form.description : descriptionSuggestion || `${safeGroup} · ${selectedCategoryName}`,
      category: selectedCategory.name,
      accountId: safeAccountId || null,
      amount: Number(form.amount),
      notes: form.notes,
      goal: undefined,
      recurrence: form.recurrence,
      recurrenceEndDate: form.recurrenceEndDate || undefined,
      recurrenceCount: form.recurrenceCount ? Number(form.recurrenceCount) : undefined,
    });

    setForm((prev) => ({
      ...prev,
      description: "",
      amount: "",
      notes: "",
      group: safeGroup,
      categoryId: safeCategoryId,
      accountId: safeAccountId,
      recurrence: "NONE",
      recurrenceEndDate: "",
      recurrenceCount: "",
    }));
    setShowRecurrence(false);
    setDescriptionTouched(false);
    onSubmitted?.();
  };

  const descriptionSuggestion = [safeGroup || "", selectedCategoryName].filter(Boolean).join(" · ");

  const descriptionValue = descriptionTouched ? form.description : descriptionSuggestion || form.description;

  return (
    <form className="grid gap-4 text-sm text-white" onSubmit={handleSubmit}>
      <div className="grid gap-3 md:grid-cols-2">
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Date</span>
          <input
            type="date"
            name="date"
            value={form.date}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            required
          />
        </label>
      </div>
      <div className="grid gap-3 md:grid-cols-3">
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Group</span>
          <select
            name="group"
            value={safeGroup}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          >
            {groupOptions.map((group) => (
              <option key={group} value={group}>
                {group}
              </option>
            ))}
          </select>
        </label>
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Sub-group</span>
          <select
            name="categoryId"
            value={safeCategoryId}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            required
          >
            {(groupedExpenseCategories.get(safeGroup) ?? []).map((category) => (
              <option key={category.id} value={category.id}>
                {category.name}
              </option>
            ))}
          </select>
        </label>
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Amount</span>
          <input
            type="number"
            name="amount"
            value={form.amount}
            onChange={handleChange}
            min="0"
            step="1"
            inputMode="decimal"
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            required
          />
        </label>
      </div>
      <div className="grid gap-3 md:grid-cols-2">
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Account</span>
          <select
            name="accountId"
            value={safeAccountId}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          >
            {accounts.map((account) => (
              <option key={account.id} value={account.id}>
                {account.name} · {account.currency}
              </option>
            ))}
            {!accounts.length && <option value="">No accounts</option>}
          </select>
        </label>
      </div>
      <label className="flex flex-col gap-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Description</span>
        <input
          type="text"
          name="description"
          value={descriptionValue}
          onChange={handleChange}
          className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          placeholder="Auto-filled from group/sub-group/amount — you can edit"
          required
        />
      </label>
      <label className="flex flex-col gap-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Notes</span>
        <textarea
          name="notes"
          value={form.notes}
          onChange={handleChange}
          className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
        rows={3}
        placeholder="Optional details"
      />
      </label>
      <div className="flex flex-col gap-2 rounded-2xl border border-white/15 bg-white/5 px-3 py-3">
        <div className="flex items-center justify-between">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Recurrence</span>
          <button
            type="button"
            onClick={() =>
              setShowRecurrence((prev) => {
                const next = !prev;
                if (!next) {
                  setForm((f) => ({ ...f, recurrence: "NONE", recurrenceEndDate: "", recurrenceCount: "" }));
                }
                return next;
              })
            }
            className={`inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-semibold ${
              showRecurrence ? "border-white/70 bg-white/15 text-white" : "border-white/20 bg-white/5 text-slate-300"
            }`}
          >
            {showRecurrence ? "Hide options" : "Recurring"}
          </button>
        </div>
        {showRecurrence && (
          <div className="grid gap-3 md:grid-cols-2">
            <label className="flex flex-col gap-1 md:col-span-2">
              <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Cadence</span>
              <select
                name="recurrence"
                value={form.recurrence}
                onChange={handleChange}
                className="rounded-full border border-white/20 bg-white/10 px-3 py-2 text-xs text-white"
              >
                {recurrenceOptions.map((option) => (
                  <option key={option} value={option}>
                    {option === "NONE" ? "One-time" : option.toLowerCase().replace(/\b\w/g, (c) => c.toUpperCase())}
                  </option>
                ))}
              </select>
            </label>
            {form.recurrence !== "NONE" && (
              <>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End after</span>
                  <input
                    type="number"
                    name="recurrenceCount"
                    value={form.recurrenceCount}
                    onChange={handleChange}
                    min="1"
                    step="1"
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                    placeholder="e.g., 6 occurrences"
                  />
                </label>
                <label className="flex flex-col gap-1">
                  <span className="text-xs uppercase tracking-[0.3em] text-slate-300">End on</span>
                  <input
                    type="date"
                    name="recurrenceEndDate"
                    value={form.recurrenceEndDate}
                    onChange={handleChange}
                    className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
                  />
                </label>
              </>
            )}
          </div>
        )}
      </div>
    <div className="flex justify-end">
      <button
        type="submit"
        disabled={!expenseCategories.length}
        className="inline-flex items-center justify-center rounded-full border border-white/25 bg-white/10 px-4 py-2 text-sm font-semibold text-white shadow-[0_8px_24px_rgba(0,0,0,0.35)] transition hover:border-white/50 hover:bg-white/15 disabled:cursor-not-allowed disabled:opacity-60"
      >
        Add expense
      </button>
    </div>
    </form>
  );
}

type TableToolbarProps = {
  search: string;
  onSearch: (value: string) => void;
  page: number;
  totalPages: number;
  onPrev: () => void;
  onNext: () => void;
  placeholder?: string;
};

function TableToolbar({
  search,
  onSearch,
  page,
  totalPages,
  onPrev,
  onNext,
  placeholder = "Search",
}: TableToolbarProps) {
  const disablePrev = page <= 1;
  const disableNext = page >= totalPages;

  return (
    <div className="my-4 flex flex-col gap-3 text-sm sm:flex-row sm:items-center sm:justify-between">
      <input
        type="search"
        value={search}
        onChange={(event) => onSearch(event.target.value)}
        placeholder={placeholder}
        className="flex-1 rounded-full border border-white/15 bg-white/5 px-4 py-2 text-white placeholder:text-slate-400"
      />
      <div className="flex items-center gap-2 text-xs text-slate-300">
        <button
          type="button"
          onClick={onPrev}
          disabled={disablePrev}
          className="rounded-full border border-white/20 px-3 py-1 text-white disabled:border-white/5 disabled:text-slate-500"
        >
          Prev
        </button>
        <span className="text-white">
          Page {page} / {totalPages}
        </span>
        <button
          type="button"
          onClick={onNext}
          disabled={disableNext}
          className="rounded-full border border-white/20 px-3 py-1 text-white disabled:border-white/5 disabled:text-slate-500"
        >
          Next
        </button>
      </div>
    </div>
  );
}

type SortableHeaderProps<K extends string> = {
  label: string;
  sortKey: K;
  sortState: SortState<K>;
  onSort: (key: K) => void;
};

function SortableHeader<K extends string>({ label, sortKey, sortState, onSort }: SortableHeaderProps<K>) {
  const isActive = sortState.key === sortKey;
  const indicator = isActive ? (sortState.direction === "asc" ? "^" : "v") : "·";

  return (
    <button
      type="button"
      onClick={() => onSort(sortKey)}
      className={`inline-flex w-full items-center justify-between gap-2 rounded-full px-2 py-1 text-left ${
        isActive ? "bg-white/10 text-white" : "text-slate-300"
      }`}
    >
      <span>{label}</span>
      <span className="text-xs">{indicator}</span>
    </button>
  );
}

function formatDate(dateString: string) {
  const date = new Date(dateString);
  if (Number.isNaN(date.getTime())) return dateString;
  return new Intl.DateTimeFormat("en-IN", {
    day: "2-digit",
    month: "short",
    year: "numeric",
  }).format(date);
}

type MonthlyTrendRow = {
  id: string;
  label: string;
  total: number;
};
type MonthlyAmountRow = {
  id: string;
  label: string;
  total: number;
  timestamp: number;
};

function monthKeyToTimestamp(key: string) {
  const [yearPart, monthPart] = key.split("-");
  const year = Number(yearPart);
  const month = Number(monthPart);
  if (!Number.isFinite(year) || !Number.isFinite(month)) return Date.UTC(1970, 0, 1);
  return Date.UTC(year, month, 1);
}

function buildMonthKeys(range: "6m" | "12m" | "ytd", now = new Date()): string[] {
  const year = now.getUTCFullYear();
  const month = now.getUTCMonth();
  if (range === "ytd") {
    const keys: string[] = [];
    for (let m = 0; m <= month; m += 1) {
      keys.push(`${year}-${m}`);
    }
    return keys;
  }
  const count = range === "12m" ? 12 : 6;
  const keys: string[] = [];
  for (let i = count - 1; i >= 0; i -= 1) {
    const d = new Date(Date.UTC(year, month - i, 1));
    keys.push(`${d.getUTCFullYear()}-${d.getUTCMonth()}`);
  }
  return keys;
}

function groupExpensesByMonth(expenses: ExpenseEntry[]): MonthlyTrendRow[] {
  const buckets = new Map<
    string,
    {
      total: number;
      timestamp: number;
    }
  >();

  expenses.forEach((expense) => {
    const date = new Date(expense.date);
    if (Number.isNaN(date.getTime())) return;
    const monthStart = Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), 1);
    const key = `${date.getUTCFullYear()}-${date.getUTCMonth()}`;
    const existing = buckets.get(key);
    if (existing) {
      existing.total += expense.amount;
    } else {
      buckets.set(key, { total: expense.amount, timestamp: monthStart });
    }
  });

  return Array.from(buckets.entries())
    .sort((a, b) => a[1].timestamp - b[1].timestamp)
    .map(([key, bucket]) => ({
      id: key,
      label: formatMonthLabel(new Date(bucket.timestamp).toISOString()),
      total: bucket.total,
    }));
}

function groupAmountsByMonth<T>(
  entries: T[],
  getDate: (entry: T) => string,
  getAmount: (entry: T) => number,
): MonthlyAmountRow[] {
  const buckets = new Map<
    string,
    {
      total: number;
      timestamp: number;
    }
  >();

  entries.forEach((entry) => {
    const date = new Date(getDate(entry));
    if (Number.isNaN(date.getTime())) return;
    const monthStart = Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), 1);
    const key = `${date.getUTCFullYear()}-${date.getUTCMonth()}`;
    const existing = buckets.get(key);
    if (existing) {
      existing.total += getAmount(entry);
    } else {
      buckets.set(key, { total: getAmount(entry), timestamp: monthStart });
    }
  });

  return Array.from(buckets.entries())
    .sort((a, b) => a[1].timestamp - b[1].timestamp)
    .map(([key, bucket]) => ({
      id: key,
      label: formatMonthLabel(new Date(bucket.timestamp).toISOString()),
      total: bucket.total,
      timestamp: bucket.timestamp,
    }));
}

function formatMonthLabel(dateString: string) {
  const date = new Date(dateString);
  const month = monthNames[date.getUTCMonth()] ?? "Jan";
  const year = String(date.getUTCFullYear()).slice(-2);
  return `${month}-${year}`;
}
