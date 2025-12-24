/* eslint-disable @typescript-eslint/ban-ts-comment */
// @ts-nocheck
"use client";

import { ChangeEvent, FormEvent, useCallback, useEffect, useMemo, useState, useId } from "react";
import Link from "next/link";
import type { EChartsOption } from "echarts";
import {
  ArrowUpRight,
  BarChart2,
  Banknote,
  ClipboardList,
  LineChart,
  ListChecks,
  Moon,
  Menu,
  RefreshCw,
  Settings,
  Sparkles,
  Sun,
  TrendingUp,
  Wallet2,
  Target,
  PiggyBank,
  FileUp,
} from "lucide-react";
import blueprint from "@/data/category-blueprints.json";
import { GlassPanel } from "@/components/glass-panel";
import { EChartsChart } from "@/components/charts/echarts-chart";
import { StatusBadge } from "@/components/status-badge";
import { ReconciliationDialog } from "@/components/reconciliation-dialog";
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
  kind: "EXPENSE" | "INCOME" | "INVESTMENT";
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
  kind?: "EXPENSE" | "INCOME" | "INVESTMENT";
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
const formatGoalPriority = (priority: number) =>
  ({ 1: "High", 2: "Medium", 3: "Low" }[priority as 1 | 2 | 3] ?? `P${priority}`);
type ResidentProfile = {
  id: string;
  name: string;
  floor: string;
  role: string;
  contact: string;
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
type Alert = {
  id: string;
  title: string;
  detail: string;
  type: "settlement" | "budget" | "reminder";
};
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
};
type AccountItem = {
  id: string;
  name: string;
  category: string;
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
};
type MetadataCategory = {
  id: string;
  name: string;
  slug: string;
  isActive: boolean;
  group?: string;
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
  const [ingestionFormState, setIngestionForm] = useState<IngestionFormState>({
    sourceType: "csv",
    content: "",
    accountHint: "",
    currency: "",
    dryRun: true,
  });
  const [ingestionSubmitting, setIngestionSubmitting] = useState(false);
  const [ingestionWarnings, setIngestionWarnings] = useState<string[]>([]);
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
  const [reconcileOpen, setReconcileOpen] = useState(false);
  const [goalModalOpen, setGoalModalOpen] = useState(false);
  const [goalEditing, setGoalEditing] = useState<GoalItem | null>(null);
  const [profileEditOpen, setProfileEditOpen] = useState(false);
  const [currencyPreferences, setCurrencyPreferences] = useState<{ primary: string; secondary: string | null }>({
    primary: "INR",
    secondary: null,
  });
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
  const markTransactionsCleared = useCallback(
    async (ids: string[]) => {
      if (!ids.length) return;
      try {
        const response = await fetch("/api/accounts/clear", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ ids }),
        });
        if (!response.ok) throw new Error("Failed to clear transactions");
        await fetchAccountBalances();
      } catch (error) {
        console.error("Failed to clear transactions", error);
      }
    },
    [fetchAccountBalances],
  );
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
  const allowedCurrencies = useMemo(
    () => Array.from(new Set([currencyPreferences.primary, currencyPreferences.secondary].filter(Boolean) as string[])),
    [currencyPreferences],
  );
  const [displayCurrency, setDisplayCurrency] = useState<string>("INR");
  const cycleCurrency = useCallback(() => {
    if (!allowedCurrencies.length) return;
    const currentIndex = allowedCurrencies.indexOf(displayCurrency);
    const next = allowedCurrencies[(currentIndex + 1) % allowedCurrencies.length];
    setDisplayCurrency(next);
  }, [allowedCurrencies, displayCurrency]);
  const ingestionCurrencyOptions = useMemo(
    () => (allowedCurrencies.length ? allowedCurrencies : ["INR"]),
    [allowedCurrencies],
  );
  const canSubmitIngestion = ingestionFormState.content.trim().length > 0 && !!ingestionFormState.sourceType;
  // Single user app - hardcoded default user
  const currentUser = useMemo(() => ({
    id: "default-user",
    name: "Default User",
    role: "User",
    floor: "",
    contact: ""
  }), []);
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
  const alerts = useMemo<Alert[]>(() => {
    const list: Alert[] = [];
    const sortedFloors = [...floorBalances].sort((a, b) => a.balance - b.balance);
    const largestDebt = sortedFloors[0];
    if (largestDebt && largestDebt.balance < -5000) {
      list.push({
        id: `alert-settlement-${largestDebt.id}`,
        title: "Pending settlement",
        detail: `${largestDebt.floor} owes ${formatCurrency(Math.abs(largestDebt.balance), displayCurrency)} to the pool.`,
        type: "settlement",
      });
    }
    if (monthlyAverage > 10000) {
      list.push({
        id: "alert-budget",
        title: "Budget threshold",
        detail: `Monthly average spend is ${formatCurrency(monthlyAverage, displayCurrency)}.`,
        type: "budget",
      });
    }
    const upcomingVendor = [...vendorPaymentsForCurrency]
      .filter((payment) => payment.status !== "PAID")
      .sort((a, b) => {
        const aDate = new Date(a.dueDate ?? a.invoiceDate).getTime();
        const bDate = new Date(b.dueDate ?? b.invoiceDate).getTime();
        return aDate - bDate;
      })[0];
    if (upcomingVendor) {
      list.push({
        id: `alert-vendor-${upcomingVendor.id}`,
        title: "Upcoming entry",
        detail: `${upcomingVendor.vendor} due by ${formatDate(upcomingVendor.dueDate ?? upcomingVendor.invoiceDate)}`,
        type: "reminder",
      });
    }
    if (!list.length) {
      list.push({
        id: "alert-clear",
        title: "All clear",
        detail: "No pending reminders right now.",
        type: "reminder",
      });
    }
    return list;
  }, [floorBalances, monthlyAverage, vendorPaymentsForCurrency, displayCurrency]);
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
    setDisplayCurrency((prev) => (allowedCurrencies.includes(prev) ? prev : allowedCurrencies[0]));
  }, [allowedCurrencies]);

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
      if (payload?.expense) {
        const { isRecurring, ...expense } = payload.expense as ExpenseEntry & { isRecurring?: boolean };
        setExpenses((prev) => [
          {
            ...expense,
            recurrence: data.recurrence ?? (isRecurring ? "MONTHLY" : "NONE"),
          },
          ...prev,
        ]);
        notifySuccess("Expense saved", `${payload.expense.category} · ${formatINR(payload.expense.amount)}`);
      }
      if (payload?.ledgerEntry) {
        const parsed = new Date(payload.ledgerEntry.dateValue);
        const dateValue = Number.isNaN(parsed.getTime()) ? new Date() : parsed;
        setLedgerEntries((prev) => [
          {
            id: payload.ledgerEntry.id,
            dateLabel: formatDate(payload.ledgerEntry.dateLabel),
            dateValue,
            description: payload.ledgerEntry.description,
            category: payload.ledgerEntry.category,
            paidBy: payload.ledgerEntry.paidBy ?? "Personal",
            amount: payload.ledgerEntry.amount,
            currency: payload.ledgerEntry.currency ?? currencyPreferences.primary,
            notes: payload.ledgerEntry.notes ?? undefined,
            kind: payload.ledgerEntry.kind ?? "EXPENSE",
          },
          ...prev,
        ]);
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
      if (!response.ok || !payload?.income) {
        const message =
          (payload && typeof payload.error === "string" && payload.error) ||
          (await response.text().catch(() => null)) ||
          "Failed to add income";
        throw new Error(message);
      }
      const { isRecurring, ...income } = payload.income as IncomeEntry & { isRecurring?: boolean };
      setIncomeEntries((prev) => [
        {
          ...income,
          recurrence: data.recurrence ?? (isRecurring ? "MONTHLY" : "NONE"),
        },
        ...prev,
      ]);
      notifySuccess(
        "Income saved",
        `${payload.income.categoryName} · ${formatCurrency(payload.income.amount, payload.income.currency)}`,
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
      notifySuccess("Transfer saved", `${payload.amount} moved`);
      await fetchAccountBalances();
    } catch (error) {
      console.error("Failed to create transfer", error);
      notifyError("Failed to create transfer", error);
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
  const ledgerTableEntries = useMemo(() => {
    const resolvedPrimary = currencyPreferences.primary || "INR";
    return ledgerEntries.filter((entry) => (entry.currency ?? resolvedPrimary) === displayCurrency);
  }, [currencyPreferences.primary, displayCurrency, ledgerEntries]);

  useEffect(() => {
    const stored = window.localStorage.getItem("xp-theme");
    const initial = stored === "light" || stored === "dark" ? stored : "dark";
    setTheme(initial);
  }, []);

  useEffect(() => {
    document.documentElement.dataset.theme = theme;
    window.localStorage.setItem("xp-theme", theme);
  }, [theme]);

  if (!currentUser) {
    return (
      <main className="flex min-h-screen items-center justify-center bg-gradient-to-br from-slate-950 via-slate-900 to-slate-950 text-white">
        <p className="text-sm uppercase tracking-[0.4em] text-slate-400">Loading resident data…</p>
      </main>
    );
  }

  const sidebarContent = (
    <div className="flex h-full flex-col gap-4">
      <div className="flex items-center gap-3 rounded-3xl border border-white/10 bg-white/5 px-4 py-3">
        <Sparkles className="h-5 w-5 text-cyan-300" />
        <div>
          <p className="text-xs uppercase tracking-[0.4em] text-slate-300">Console</p>
          <p className="text-base font-semibold text-white">Aurora Home</p>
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
      <Link
        href="/metadata"
        className="mt-auto mb-4 flex items-center justify-between rounded-3xl border border-white/15 bg-white/5 px-4 py-3 text-sm font-semibold text-white transition hover:border-white/40"
      >
        <span>Metadata settings</span>
        <Settings className="h-4 w-4" />
      </Link>
      {currentUser && (
        <div className="rounded-3xl border border-white/10 bg-white/5 p-4 text-sm text-white">
          <div className="flex items-center justify-between gap-3">
            <div>
              <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Logged in as</p>
              <p className="text-lg font-semibold text-white">{currentUser.name}</p>
              <p className="text-xs text-slate-300">{currentUser.role} · {currentUser.floor}</p>
              <p className="text-xs text-slate-400">{currentUser.contact}</p>
            </div>
            <div className="flex h-10 w-10 items-center justify-center rounded-full border border-white/30 bg-white/10 text-sm font-semibold">
              {getInitials(currentUser.name)}
            </div>
          </div>
          {/* User switcher removed - single user app */}
        </div>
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
  }) => {
    try {
      const response = await fetch("/api/investments", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(payload),
      });
      const data = await response.json().catch(() => null);
      if (!response.ok || !data?.investment) {
        const message =
          (data && typeof data.error === "string" && data.error) ||
          (await response.text().catch(() => null)) ||
          "Failed to add investment";
        throw new Error(message);
      }
      const entry: InvestmentEntry = {
        ...data.investment,
        recurrence: data.investment.recurrence ?? payload.recurrence ?? "NONE",
      };
      setInvestmentEntries((prev) => [entry, ...prev]);
      notifySuccess("Investment saved", entry.description);
      await Promise.all([fetchAccountBalances(), refreshInvestments()]);
    } catch (error) {
      console.error("Failed to add investment", error);
      notifyError("Failed to add investment", error);
    }
  };
  const refreshFloors = async () => {
    try {
      const response = await fetch("/api/floors", { cache: "no-store" });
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
  accounts,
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
  const openReconcile = () => setReconcileOpen(true);
  const closeReconcile = () => setReconcileOpen(false);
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
        <AddExpenseDialog addExpenseProps={addExpenseProps} onClose={closeAddExpenseForm} />
      )}
      {addTransferOpen && (
        <AddTransferDialog accounts={accounts} onClose={closeAddTransferForm} onSubmit={handleAddTransfer} />
      )}
      {reconcileOpen && (
        <ReconciliationDialog
          accounts={accounts}
          onClose={closeReconcile}
          onMarkCleared={markTransactionsCleared}
          onRefresh={fetchAccountBalances}
        />
      )}
      {addIncomeOpen && (
        <AddIncomeDialog
          categories={incomeCategories}
          accounts={accounts}
          defaultCurrency={displayCurrency}
          currencyOptions={allowedCurrencies}
          onClose={closeAddIncomeForm}
          onSubmit={async (payload) => {
            await handleAddIncome(payload);
            closeAddIncomeForm();
          }}
        />
      )}
      {addInvestmentOpen && (
        <AddInvestmentDialog
          accounts={accounts}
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
        />
      )}
      <div className="mx-auto flex max-w-7xl flex-col gap-6 pb-6 lg:flex-row lg:pb-0">
        <aside className="hidden w-64 flex-shrink-0 flex-col gap-4 rounded-4xl border border-white/10 bg-white/5 p-5 text-sm text-slate-100 shadow-2xl shadow-slate-900/20 backdrop-blur-2xl lg:flex lg:sticky lg:top-6 lg:h-[calc(100vh-3rem)] lg:self-start lg:overflow-y-auto">
          {sidebarContent}
        </aside>

        {mobileNavOpen && (
          <div
            className="fixed inset-0 z-40 bg-black/50 backdrop-blur-sm lg:hidden"
            onClick={() => setMobileNavOpen(false)}
          />
        )}
        <div
          className={`fixed inset-y-0 left-0 z-50 flex w-72 flex-col gap-4 rounded-r-4xl border border-white/10 bg-white/5 p-5 text-sm text-slate-100 shadow-2xl shadow-slate-900/20 backdrop-blur-2xl transition-transform duration-300 lg:hidden ${
            mobileNavOpen ? "translate-x-0" : "-translate-x-full"
          }`}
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
          <div className="flex flex-wrap items-center justify-between gap-3 rounded-3xl border border-white/10 bg-gradient-to-r from-amber-400/25 via-sky-400/20 to-pink-500/20 p-4 text-xs text-white shadow-lg shadow-amber-500/10 lg:gap-4">
            <div className="flex items-center gap-3">
              <div className="flex h-10 w-10 items-center justify-center rounded-2xl bg-white/15 text-white shadow-inner shadow-amber-500/30">
                <RefreshCw className="h-4 w-4" />
              </div>
              <div className="space-y-0.5">
                <p className="text-[11px] uppercase tracking-[0.3em] text-white/80">Display currency</p>
                <p className="text-sm font-semibold leading-tight">
                  {displayCurrency}
                  {allowedCurrencies.length > 1 && (
                    <span className="pl-2 text-white/70">
                      ↺ tap a chip to switch
                    </span>
                  )}
                </p>
              </div>
            </div>
            <div className="flex flex-wrap items-center justify-end gap-2 lg:gap-3">
              {allowedCurrencies.map((currency) => {
                const active = currency === displayCurrency;
                return (
                  <button
                    key={currency}
                    type="button"
                    onClick={() => setDisplayCurrency(currency)}
                    className={`rounded-full px-3 py-1.5 text-xs font-semibold transition ${
                      active
                        ? "border border-white/70 bg-white/20 text-slate-900 shadow-[0_10px_30px_rgba(255,255,255,0.35)]"
                        : "border border-white/40 bg-white/5 text-white hover:border-white/60 hover:bg-white/10"
                    }`}
                  >
                    {currency}
                  </button>
                );
              })}
            </div>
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
              expensesForCurrency={expensesForCurrency}
              incomesForCurrency={incomesForCurrency}
              investmentsForCurrency={investmentsForCurrency}
              monthlyTrend={monthlyTrend}
              categoryBreakdown={categoryBreakdown}
              recentExpenses={recentExpensesList}
              projectsData={goalList}
              vendorPaymentRecords={vendorPaymentsForCurrency}
              onAddExpenseClick={openAddExpenseForm}
              onAddIncomeClick={openAddIncomeForm}
              alerts={alerts}
              smartInsights={smartInsights}
              insightsGeneratedAt={insightsGeneratedAt}
            />
          )}
          {activeSection === "income" && (
            <IncomeSection
              incomes={incomesForCurrency}
              accounts={accountsForCurrency}
              categories={incomeCategories}
              defaultCurrency={displayCurrency}
              displayCurrency={displayCurrency}
              onCycleCurrency={cycleCurrency}
              onAddIncomeClick={openAddIncomeForm}
              onRefresh={refreshIncome}
              onToggleRecurring={toggleIncomeRecurring}
              openAddTransferForm={openAddTransferForm}
              openReconcile={openReconcile}
            />
          )}
          {activeSection === "investments" && (
            <InvestmentSection
              accounts={accountsForCurrency}
              goals={goalList}
              investmentEntries={investmentsForCurrency}
              displayCurrency={displayCurrency}
              onCycleCurrency={cycleCurrency}
              onAddInvestmentClick={openAddInvestmentForm}
              onToggleRecurring={toggleInvestmentRecurring}
            />
          )}
          {activeSection === "expenses" && (
            <ExpensesSection
              expenses={sortedExpenses}
              expenseCategories={expenseCategories}
              displayCurrency={displayCurrency}
              onCycleCurrency={cycleCurrency}
              onAddExpenseClick={openAddExpenseForm}
              onAttach={(expenseId, file) => handleAttachToExpense(expenseId, file)}
              onToggleRecurring={toggleExpenseRecurring}
            />
          )}
          {activeSection === "ledger" && (
            <LedgerSection entries={ledgerTableEntries} onUpdateEntry={updateLedgerEntry} />
          )}
          {activeSection === "goals" && (
            <GoalsSection
              goals={goalList}
              onAddGoalClick={openAddProjectForm}
              onEditProject={openEditProjectForm}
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
  expensesForCurrency,
  incomesForCurrency,
  investmentsForCurrency,
  monthlyTrend,
  categoryBreakdown,
  recentExpenses,
  projectsData,
  vendorPaymentRecords,
  onAddExpenseClick,
  onAddIncomeClick,
  alerts,
  smartInsights,
  insightsGeneratedAt,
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
  expensesForCurrency: ExpenseEntry[];
  incomesForCurrency: IncomeEntry[];
  investmentsForCurrency: InvestmentEntry[];
  monthlyTrend: MonthlyTrendRow[];
  categoryBreakdown: Record<string, number>;
  recentExpenses: ExpenseEntry[];
  projectsData: GoalItem[];
  vendorPaymentRecords: VendorPaymentRecord[];
  onAddExpenseClick: () => void;
  onAddIncomeClick: () => void;
  alerts: Alert[];
  smartInsights: SmartInsight[];
  insightsGeneratedAt: Date | null;
}) {
  const formatDisplay = useCallback((value: number) => formatCurrency(value, displayCurrency), [displayCurrency]);
  const yearlyProjection = monthlyAverage * 12;
  const weeklyRunRate = monthlyAverage / 4.33;
  const [summaryPeriod, setSummaryPeriod] = useState<"current" | "previous">("current");
  const [trendRange, setTrendRange] = useState<"3m" | "6m">("6m");
  const [runRateMode, setRunRateMode] = useState<"monthly" | "weekly">("monthly");
  const [categoryFilter, setCategoryFilter] = useState<"all" | "top3">("all");
  const [selectedMonth, setSelectedMonth] = useState<string | null>(null);
  const [selectedCategory, setSelectedCategory] = useState<string | null>(null);
  const [selectedInvestmentMonth, setSelectedInvestmentMonth] = useState<string | null>(null);
  const [transactionsFilter, setTransactionsFilter] = useState("all");
  const [projectsFilter, setGoalsFilter] = useState<"all" | GoalItem["status"]>("all");
  const [currentPeriod, previousPeriod] = useMemo(() => {
    if (!recentExpenses.length) return [0, 0];
    const sorted = [...recentExpenses].sort(
      (a, b) => new Date(b.date).getTime() - new Date(a.date).getTime(),
    );
    const current = sorted[0];
    const previous = sorted[1];
    return [current?.amount ?? 0, previous?.amount ?? 0];
  }, [recentExpenses]);
  const summaryValue = summaryPeriod === "current" ? currentPeriod : previousPeriod;
  const comparisonTarget = summaryPeriod === "current" ? previousPeriod : currentPeriod;
  const periodDelta =
    comparisonTarget === 0 ? 0 : ((summaryValue - comparisonTarget) / comparisonTarget) * 100;
  const filteredTrend = monthlyTrend.slice(-(trendRange === "3m" ? 3 : 6));
  const runRateMetrics =
    runRateMode === "monthly"
      ? [
          { label: "Monthly average", value: formatDisplay(monthlyAverage) },
          { label: "Projected yearly", value: formatDisplay(yearlyProjection) },
        ]
      : [
          { label: "Weekly run rate", value: formatDisplay(weeklyRunRate) },
          { label: "Daily average", value: formatDisplay(weeklyRunRate / 7) },
        ];
  const categoryEntries = Object.entries(categoryBreakdown).sort((a, b) => b[1] - a[1]);
  const displayedCategories =
    categoryFilter === "top3" ? categoryEntries.slice(0, 3) : categoryEntries;
  const selectedMonthLabel = useMemo(() => {
    if (!selectedMonth) return null;
    return monthlyTrend.find((trend) => trend.id === selectedMonth)?.label ?? null;
  }, [monthlyTrend, selectedMonth]);
  const remittanceExpenses = useMemo(
    () => expensesForCurrency.filter((expense) => expense.category === "Remittance to India"),
    [expensesForCurrency],
  );
  const incomeTrend = useMemo(
    () => groupAmountsByMonth(incomesForCurrency, (income) => income.receivedDate, (income) => income.amount),
    [incomesForCurrency],
  );
  const remittanceTrend = useMemo(
    () => groupAmountsByMonth(remittanceExpenses, (expense) => expense.date, (expense) => expense.amount),
    [remittanceExpenses],
  );
  const investmentTrend = useMemo(
    () => groupAmountsByMonth(investmentsForCurrency, (entry) => entry.date, (entry) => entry.amount),
    [investmentsForCurrency],
  );
  const comparisonMonths = useMemo(() => {
    const monthMap = new Map<string, number>();
    monthlyTrend.forEach((row) => monthMap.set(row.id, monthKeyToTimestamp(row.id)));
    incomeTrend.forEach((row) => monthMap.set(row.id, row.timestamp));
    return Array.from(monthMap.entries())
      .sort((a, b) => a[1] - b[1])
      .slice(-6)
      .map(([key]) => key);
  }, [incomeTrend, monthlyTrend]);
  const comparisonLabels = useMemo(
    () =>
      comparisonMonths.map((key) =>
        formatMonthLabel(new Date(monthKeyToTimestamp(key)).toISOString()),
      ),
    [comparisonMonths],
  );
  const comparisonExpenseSeries = useMemo(() => {
    const map = new Map(monthlyTrend.map((row) => [row.id, row.total]));
    return comparisonMonths.map((key) => map.get(key) ?? 0);
  }, [comparisonMonths, monthlyTrend]);
  const comparisonIncomeSeries = useMemo(() => {
    const map = new Map(incomeTrend.map((row) => [row.id, row.total]));
    return comparisonMonths.map((key) => map.get(key) ?? 0);
  }, [comparisonMonths, incomeTrend]);
  const remittanceMonths = useMemo(() => {
    const monthMap = new Map<string, number>();
    remittanceTrend.forEach((row) => monthMap.set(row.id, row.timestamp));
    investmentTrend.forEach((row) => monthMap.set(row.id, row.timestamp));
    return Array.from(monthMap.entries())
      .sort((a, b) => a[1] - b[1])
      .slice(-6)
      .map(([key]) => key);
  }, [investmentTrend, remittanceTrend]);
  const remittanceLabels = useMemo(
    () =>
      remittanceMonths.map((key) => formatMonthLabel(new Date(monthKeyToTimestamp(key)).toISOString())),
    [remittanceMonths],
  );
  const remittanceSeries = useMemo(() => {
    const map = new Map(remittanceTrend.map((row) => [row.id, row.total]));
    return remittanceMonths.map((key) => map.get(key) ?? 0);
  }, [remittanceMonths, remittanceTrend]);
  const investmentSeries = useMemo(() => {
    const map = new Map(investmentTrend.map((row) => [row.id, row.total]));
    return remittanceMonths.map((key) => map.get(key) ?? 0);
  }, [investmentTrend, remittanceMonths]);
  const filteredInvestments = useMemo(() => {
    const sorted = [...investmentsForCurrency].sort(
      (a, b) => new Date(b.date).getTime() - new Date(a.date).getTime(),
    );
    if (!selectedInvestmentMonth) return sorted.slice(0, 3);
    return sorted.filter((entry) => {
      const date = new Date(entry.date);
      if (Number.isNaN(date.getTime())) return false;
      const monthKey = `${date.getUTCFullYear()}-${date.getUTCMonth()}`;
      return monthKey === selectedInvestmentMonth;
    }).slice(0, 3);
  }, [investmentsForCurrency, selectedInvestmentMonth]);
  const transactionCategories = [
    "all",
    ...new Set(recentExpenses.map((expense) => expense.description.split(",")[0]?.trim() ?? "General")),
  ];
  const filteredTransactions = recentExpenses.filter((expense) => {
    const categoryKey = expense.description.split(",")[0]?.trim() ?? "General";
    if (transactionsFilter !== "all" && categoryKey !== transactionsFilter) return false;
    if (selectedCategory && expense.category !== selectedCategory) return false;
    if (selectedMonth) {
      const date = new Date(expense.date);
      if (Number.isNaN(date.getTime())) return false;
      const monthKey = `${date.getUTCFullYear()}-${date.getUTCMonth()}`;
      if (monthKey !== selectedMonth) return false;
    }
    return true;
  });
  const filteredAlerts = alerts;
  const filteredGoals =
    projectsFilter === "all"
      ? projectsData
      : projectsData.filter((goal) => goal.status === projectsFilter);
  const prioritizedGoals = useMemo(() => {
    const statusPriority: Record<GoalItem["status"], number> = {
      NOT_STARTED: 0,
      IN_PROGRESS: 1,
      ACHIEVED: 2,
      ABANDONED: 3,
    };
    return [...filteredGoals]
      .sort((a, b) => {
        const statusDiff = statusPriority[a.status] - statusPriority[b.status];
        if (statusDiff !== 0) return statusDiff;
        return projectsData.findIndex((proj) => proj.id === a.id) -
          projectsData.findIndex((proj) => proj.id === b.id);
      })
      .slice(0, 3);
  }, [filteredGoals, projectsData]);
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
    (value: number) => formatDisplay(value).replace(/\.00$/, ""),
    [formatDisplay],
  );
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
        axisLabel: { color: chartTheme.textMuted, fontSize: 11 },
      },
      yAxis: {
        type: "value",
        axisLabel: {
          color: chartTheme.textMuted,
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
          label: { color: chartTheme.text, fontSize: 11 },
          labelLine: { lineStyle: { color: chartTheme.grid } },
          itemStyle: {
            borderColor: chartTheme.surface,
            borderWidth: 1,
            shadowColor: "rgba(15, 23, 42, 0.3)",
            shadowBlur: 12,
          },
          data: displayedCategories.map(([category, amount]) => ({
            name: category,
            value: amount,
            itemStyle: {
              opacity: selectedCategory && selectedCategory !== category ? 0.35 : 1,
            },
          })),
        },
      ],
    };
  }, [chartPalette, chartTheme, displayedCategories, formatDisplay, selectedCategory]);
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
        axisLabel: { color: chartTheme.textMuted, fontSize: 11 },
      },
      yAxis: {
        type: "value",
        axisLabel: {
          color: chartTheme.textMuted,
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
  const remittanceChartOption = useMemo<EChartsOption>(() => {
    return {
      color: [chartTheme.rose, chartTheme.indigo],
      backgroundColor: "transparent",
      textStyle: { color: chartTheme.text },
      legend: {
        top: 0,
        textStyle: { color: chartTheme.textMuted, fontSize: 11 },
        data: ["Remittances", "Investments"],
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
        data: remittanceLabels,
        axisTick: { show: false },
        axisLine: { lineStyle: { color: chartTheme.grid } },
        axisLabel: { color: chartTheme.textMuted, fontSize: 11 },
      },
      yAxis: {
        type: "value",
        axisLabel: {
          color: chartTheme.textMuted,
          fontSize: 11,
          formatter: (value: number) => formatAxisValue(value),
        },
        splitLine: { lineStyle: { color: chartTheme.grid } },
      },
      series: [
        {
          name: "Remittances",
          type: "bar",
          barWidth: "40%",
          itemStyle: {
            color: chartTheme.rose,
            borderRadius: [10, 10, 0, 0],
          },
          data: remittanceSeries,
        },
        {
          name: "Investments",
          type: "bar",
          barWidth: "40%",
          itemStyle: {
            color: chartTheme.indigo,
            borderRadius: [10, 10, 0, 0],
          },
          data: investmentSeries,
        },
      ],
    };
  }, [
    chartTheme,
    investmentSeries,
    remittanceLabels,
    remittanceSeries,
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
  const handleRemittanceClick = useCallback(
    (params: { dataIndex?: number; seriesName?: string }) => {
      if (typeof params?.dataIndex !== "number") return;
      const monthKey = remittanceMonths[params.dataIndex];
      if (!monthKey) return;
      if (params.seriesName === "Remittances") {
        setSelectedCategory((prev) => (prev === "Remittance to India" ? null : "Remittance to India"));
        setSelectedMonth((prev) => (prev === monthKey ? null : monthKey));
        setSelectedInvestmentMonth(null);
        return;
      }
      if (params.seriesName === "Investments") {
        setSelectedInvestmentMonth((prev) => (prev === monthKey ? null : monthKey));
        return;
      }
      setSelectedInvestmentMonth(null);
    },
    [remittanceMonths],
  );
  const handleCategoryClick = useCallback((params: { name?: string }) => {
    const name = typeof params?.name === "string" ? params.name : null;
    if (!name) return;
    setSelectedCategory((prev) => (prev === name ? null : name));
  }, []);

  return (
    <div className="space-y-4">
      <GlassPanel
        variant="midnight"
        title="Live Snapshot"
        subtitle="Personal finance view"
        actions={
          <div className="flex gap-2">
            <button
              type="button"
              onClick={onAddIncomeClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
            >
              <Wallet2 className="h-4 w-4" /> Add income
            </button>
            <button
              type="button"
              onClick={onAddExpenseClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
            >
              <Sparkles className="h-4 w-4" /> Add expense
            </button>
          </div>
        }
      >
        <div className="grid gap-3 text-sm text-white md:grid-cols-3">
          <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
            <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Current net balance</p>
            <p className="text-lg font-semibold text-white mt-1">{formatDisplay(netBalance)}</p>
            <p className="text-[11px] text-slate-300">Sum of available account balances</p>
          </div>
          <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
            <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Upcoming cash impact</p>
            <p className="text-lg font-semibold text-white mt-1">
              {formatDisplay(upcomingImpact30)} <span className="text-xs text-slate-300">(next 30 days)</span>
            </p>
            <p className="text-[11px] text-slate-300">Income minus bills due</p>
          </div>
          <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
            <p className="text-xs uppercase tracking-[0.3em] text-slate-300">MTD vs budget</p>
            <p className="text-lg font-semibold text-white mt-1">
              {formatDisplay(monthlyExpenseTotal)} spent · {formatDisplay(monthToDateRemaining)} left
            </p>
            <p className="text-[11px] text-slate-300">Budget cap: {formatDisplay(budgetCap)}</p>
          </div>
        </div>
      </GlassPanel>

      <GlassPanel
        variant="aurora"
        title="Smart Insights"
        subtitle="LLM-powered highlights from your spending history"
        actions={
          <p className="text-[11px] text-slate-200">
            {insightsGeneratedAt ? `Generated ${insightsGeneratedAt.toLocaleString()}` : "Awaiting first AI run"}
          </p>
        }
      >
        <div className="grid gap-3 md:grid-cols-2">
          {smartInsights.length ? (
            smartInsights.slice(0, 4).map((insight) => (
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
              Upload a statement or run ingestion to populate AI insights.
            </div>
          )}
        </div>
      </GlassPanel>

      <div className="grid gap-6 lg:grid-cols-3">
        <GlassPanel
          variant="graphite"
          title="Total expense summary"
          subtitle="Current vs last period"
          actions={
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={summaryPeriod}
              onChange={(event) => setSummaryPeriod(event.target.value as typeof summaryPeriod)}
            >
              <option value="current">Current</option>
              <option value="previous">Previous</option>
            </select>
          }
        >
          <div className="space-y-2">
            <p className="text-4xl font-semibold text-white">{formatDisplay(summaryValue)}</p>
            <p className="text-xs text-slate-200">
              Compare: {formatDisplay(comparisonTarget)} •{" "}
              <span className={periodDelta >= 0 ? "text-rose-300" : "text-emerald-300"}>
                {periodDelta >= 0 ? "+" : ""}
                {periodDelta.toFixed(1)}%
              </span>
            </p>
            <p className="text-xs text-slate-400">Based on imported Excel data</p>
          </div>
        </GlassPanel>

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

        <GlassPanel
          variant="sunset"
          title="Run rates"
          subtitle="Autogenerated from the ledger"
          actions={
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={runRateMode}
              onChange={(event) => setRunRateMode(event.target.value as typeof runRateMode)}
            >
              <option value="monthly">Monthly</option>
              <option value="weekly">Weekly</option>
            </select>
          }
        >
          <div className="space-y-3 text-sm text-white">
            {runRateMetrics.map((metric) => (
              <p key={metric.label} className="flex items-center justify-between">
                <span>{metric.label}</span>
                <span className="font-semibold">{metric.value}</span>
              </p>
            ))}
            <p className="flex items-center gap-2 text-xs text-slate-100/80">
              <TrendingUp className="h-4 w-4" /> Based on seven months imported from docs/expenses-1.jpeg.
            </p>
          </div>
        </GlassPanel>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <GlassPanel
          variant="graphite"
          title="Income vs expenses"
          subtitle="Monthly comparison"
        >
          <div className="space-y-3">
            <EChartsChart option={comparisonChartOption} height={240} onChartClick={handleComparisonClick} />
            <p className="text-[11px] text-slate-200">Click a month to filter recent transactions.</p>
          </div>
        </GlassPanel>

        <GlassPanel
          variant="rose"
          title="Remittances & investments"
          subtitle="Financial commitments over time"
        >
          <div className="space-y-3">
            <EChartsChart option={remittanceChartOption} height={240} onChartClick={handleRemittanceClick} />
            <div className="flex flex-wrap items-center justify-between gap-2 text-[11px] text-slate-200">
              <span>Click a bar to drill down.</span>
              {selectedInvestmentMonth && (
                <button
                  type="button"
                  onClick={() => setSelectedInvestmentMonth(null)}
                  className="rounded-full border border-white/20 bg-white/10 px-3 py-1 uppercase tracking-[0.3em]"
                >
                  Clear investment month
                </button>
              )}
            </div>
            <div className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-xs text-slate-200">
              <p className="text-[11px] uppercase tracking-[0.3em] text-slate-300">Recent investments</p>
              <div className="mt-2 space-y-2 text-sm text-white">
                {filteredInvestments.length ? (
                  filteredInvestments.map((entry) => (
                    <div key={entry.id} className="flex items-center justify-between">
                      <span>{entry.description}</span>
                      <span className="font-semibold">{formatDisplay(entry.amount)}</span>
                    </div>
                  ))
                ) : (
                  <p className="text-xs text-slate-300">No investments in this month.</p>
                )}
              </div>
            </div>
          </div>
        </GlassPanel>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <GlassPanel
          variant="aurora"
          title="Cashflow summary"
          subtitle="This month vs budget"
        >
          <div className="grid gap-3 text-sm text-white">
            <div className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
              <span>Income (month)</span>
              <span className="font-semibold">{formatDisplay(monthlyIncomeTotal)}</span>
            </div>
            <div className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
              <span>Expenses (month)</span>
              <span className="font-semibold text-rose-200">{formatDisplay(monthlyExpenseTotal)}</span>
            </div>
            <div className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
              <span>Net</span>
              <span className={`font-semibold ${monthlyIncomeTotal - monthlyExpenseTotal >= 0 ? "text-emerald-200" : "text-rose-200"}`}>
                {formatDisplay(monthlyIncomeTotal - monthlyExpenseTotal)}
              </span>
            </div>
          </div>
        </GlassPanel>

        <GlassPanel
          variant="cobalt"
          title="Budget tracker"
          subtitle="Monthly cap vs spend"
        >
          <div className="space-y-3 text-sm text-white">
            {[
              { label: "Total budget", value: 100000 },
              { label: "Spent", value: monthlyExpenseTotal },
              { label: "Remaining", value: 100000 - monthlyExpenseTotal },
            ].map((item) => (
              <div key={item.label} className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                <span>{item.label}</span>
                <span className={`font-semibold ${item.value < 0 ? "text-rose-200" : "text-white"}`}>{formatDisplay(item.value)}</span>
              </div>
            ))}
            <div className="h-2 rounded-full bg-white/10">
              <div
                className="h-full rounded-full bg-gradient-to-r from-emerald-300 to-cyan-400"
                style={{ width: `${Math.min(100, (monthlyExpenseTotal / 100000) * 100)}%` }}
              />
            </div>
          </div>
        </GlassPanel>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <GlassPanel
          variant="cobalt"
          title="Expense category breakdown"
          subtitle="Share of spend"
          actions={
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={categoryFilter}
              onChange={(event) => setCategoryFilter(event.target.value as typeof categoryFilter)}
            >
              <option value="all">All</option>
              <option value="top3">Top 3</option>
            </select>
          }
        >
          <div className="grid gap-4 md:grid-cols-[minmax(0,1.1fr)_minmax(0,0.9fr)]">
            <EChartsChart option={categoryChartOption} height={260} onChartClick={handleCategoryClick} />
            <div className="space-y-3 text-sm text-white">
              {displayedCategories.map(([category, amount]) => {
                const total = Object.values(categoryBreakdown).reduce((acc, val) => acc + val, 0);
                const percent = total === 0 ? 0 : (amount / total) * 100;
                return (
                  <div key={category} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                    <div className="flex items-center justify-between gap-3">
                      <p className="font-semibold">{category}</p>
                      <p className="text-sm">{formatDisplay(amount)}</p>
                    </div>
                    <div className="mt-2 flex items-center justify-between text-[11px] text-slate-200">
                      <span>{percent.toFixed(1)}%</span>
                      {selectedCategory === category && <span className="uppercase tracking-[0.3em]">Drill-down</span>}
                    </div>
                    <div className="mt-2 h-1 rounded-full bg-white/10">
                      <div
                        className="h-full rounded-full bg-gradient-to-r from-emerald-300 to-cyan-400"
                        style={{ width: `${percent}%` }}
                      />
                    </div>
                  </div>
                );
              })}
            </div>
          </div>
          <p className="mt-3 text-[11px] text-slate-200">Click a slice to filter the recent transactions list.</p>
        </GlassPanel>

        <GlassPanel variant="midnight" title="Bills & reminders" subtitle="Due soon and alerts">
          <div className="space-y-3 text-sm text-white">
            <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Upcoming bills</p>
            {vendorPaymentRecords
              .filter((payment) => payment.status === "DUE")
              .slice(0, 4)
              .map((payment) => (
                <div key={payment.id} className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                  <div>
                    <p className="font-semibold">{payment.vendor}</p>
                    <p className="text-[11px] text-slate-300">
                      {formatDate(payment.invoiceDate)} · {payment.method}
                    </p>
                  </div>
                  <span className="text-sm font-semibold text-rose-200">{formatDisplay(payment.amount)}</span>
                </div>
              ))}
            {!vendorPaymentRecords.filter((p) => p.status === "DUE").length && (
              <p className="text-xs text-slate-300">No upcoming bills.</p>
            )}
            <p className="text-xs uppercase tracking-[0.3em] text-slate-300">Alerts & reminders</p>
            {filteredAlerts.slice(0, 4).map((alert) => (
              <div key={alert.id} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                <p className="text-white">{alert.title}</p>
                <p className="text-xs text-slate-300">{alert.detail}</p>
              </div>
            ))}
            {!filteredAlerts.length && <p className="text-xs text-slate-300">No alerts right now.</p>}
          </div>
        </GlassPanel>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <GlassPanel
          variant="sunset"
          title="Recent transactions"
          subtitle="Latest expenses imported"
          actions={
            <div className="flex flex-wrap items-center gap-2">
              <select
                className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
                value={transactionsFilter}
                onChange={(event) => setTransactionsFilter(event.target.value)}
              >
                {transactionCategories.map((category) => (
                  <option key={category} value={category}>
                    {category === "all" ? "All categories" : category}
                  </option>
                ))}
              </select>
              {(selectedMonthLabel || selectedCategory) && (
                <button
                  type="button"
                  onClick={() => {
                    setSelectedMonth(null);
                    setSelectedCategory(null);
                    setSelectedInvestmentMonth(null);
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
          <div className="space-y-2 text-sm max-h-64 overflow-auto">
            {filteredTransactions.length ? (
              filteredTransactions.slice(0, 4).map((expense) => (
                <div key={expense.id} className="flex items-start justify-between rounded-2xl border border-white/10 bg-white/5 px-3 py-2">
                  <div>
                    <p className="text-white">{expense.description}</p>
                    <p className="text-xs text-slate-300">{expense.category} · {new Date(expense.date).toLocaleDateString()}</p>
                  </div>
                  <p className="text-sm font-semibold text-white">
                    {formatDisplay(expense.amount)}
                  </p>
                </div>
              ))
            ) : (
              <p className="text-xs text-slate-300">No transactions match this drill-down.</p>
            )}
          </div>
        </GlassPanel>
      </div>

        <GlassPanel
          variant="aurora"
          title="Goals overview"
          subtitle="High level progress"
          actions={
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={projectsFilter}
              onChange={(event) => setGoalsFilter(event.target.value as typeof projectsFilter)}
            >
              <option value="all">All</option>
              {GOAL_STATUS_OPTIONS.map((status) => (
                <option key={status} value={status}>
                  {formatGoalStatus(status)}
                </option>
              ))}
            </select>
          }
        >
        <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-3">
          {prioritizedGoals.map((goal) => {
            const derivedProgress =
              goal.targetAmount > 0 ? (goal.currentAmount / goal.targetAmount) * 100 : goal.progress;
            const progress = Number.isFinite(derivedProgress) ? derivedProgress : goal.progress;
            return (
              <div key={goal.id} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm text-slate-100">
                <div className="flex items-center justify-between gap-2">
                  <p className="text-base font-semibold text-white">{goal.name}</p>
                  <div className="-mt-2">
                    <StatusBadge label={goal.status} />
                  </div>
                </div>
                <p className="mt-1 text-xs uppercase tracking-[0.3em] text-slate-400">{formatGoalType(goal.type)}</p>
                <div className="mt-3 flex items-center gap-3">
                  <GoalProgressChart progress={progress} size={56} />
                  <div className="text-xs text-slate-300">
                    <p>Target · {formatINR(goal.targetAmount)}</p>
                    <p>Saved · {formatINR(goal.currentAmount)}</p>
                    {goal.targetDate && <p>Due · {goal.targetDate}</p>}
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      </GlassPanel>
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
  return (
    <div className="flex items-center justify-between rounded-3xl border border-white/10 bg-white/5 px-4 py-3 text-white">
      <div>
        <p className="text-xs uppercase tracking-[0.3em] text-slate-300">{label}</p>
        <p className="text-xl font-semibold">{value}</p>
      </div>
      <div className={`flex h-10 w-10 items-center justify-center rounded-2xl ${accent}`}>
        <Icon className="h-5 w-5" />
      </div>
    </div>
  );
}

function IncomeSection({
  incomes,
  accounts,
  categories,
  defaultCurrency,
  displayCurrency,
  onCycleCurrency,
  onAddIncomeClick,
  onRefresh,
  onToggleRecurring,
  openAddTransferForm,
  openReconcile,
}: {
  incomes: IncomeEntry[];
  accounts: AccountItem[];
  categories: MetadataCategory[];
  defaultCurrency: string;
  displayCurrency: string;
  onCycleCurrency: () => void;
  onAddIncomeClick: () => void;
  onRefresh: () => Promise<void> | void;
  onToggleRecurring: (id: string, recurrence: Recurrence) => void;
  openAddTransferForm: () => void;
  openReconcile: () => void;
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

  const totalIncome = useMemo(() => incomes.reduce((sum, income) => sum + income.amount, 0), [incomes]);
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
  const latestIncome = useMemo(
    () =>
      [...incomes].sort((a, b) => new Date(b.receivedDate).getTime() - new Date(a.receivedDate).getTime())[0] ??
      null,
    [incomes],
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
            <button
              type="button"
              onClick={onCycleCurrency}
              className="rounded-full border border-emerald-300/60 bg-emerald-400/10 px-3 py-1 font-semibold text-white shadow-[0_0_20px_rgba(52,211,153,0.35)] transition hover:border-emerald-200 hover:bg-emerald-400/20"
            >
              Currency: {displayCurrency}
            </button>
            <button
              type="button"
              onClick={onRefresh}
              className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-2 text-white hover:border-white/40"
            >
              <RefreshCw className="h-4 w-4" /> Refresh
            </button>
            <button
              type="button"
              onClick={onAddIncomeClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-2 text-white hover:border-white/60"
            >
              <Sparkles className="h-4 w-4" /> + Income
            </button>
          </div>
        }
      >
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <IncomeStatCard
            label="Salary"
            value={formatCurrency(salaryTotal, defaultCurrency)}
            accent="bg-emerald-500/20 text-emerald-200"
            icon={Banknote}
          />
          <IncomeStatCard
            label="Bonus"
            value={formatCurrency(bonusTotal, defaultCurrency)}
            accent="bg-indigo-500/20 text-indigo-200"
            icon={Sparkles}
          />
          <IncomeStatCard
            label="Other intake"
            value={formatCurrency(otherTotal, defaultCurrency)}
            accent="bg-cyan-500/20 text-cyan-100"
            icon={ArrowUpRight}
          />
          <IncomeStatCard
            label="Total captured"
            value={formatCurrency(totalIncome, defaultCurrency)}
            accent="bg-white/10 text-white"
            icon={PiggyBank}
          />
        </div>
        {latestIncome && (
          <p className="mt-3 text-xs text-slate-200">
            Last deposit · {formatDate(latestIncome.receivedDate)} · {latestIncome.description}
          </p>
        )}
      </GlassPanel>

      <div className="grid gap-6 lg:grid-cols-3">
        <GlassPanel
          variant="midnight"
          className="lg:col-span-3"
          title="Savings & deposits"
          subtitle="Where paychecks land"
          actions={
            <div className="flex flex-wrap items-center gap-2 text-xs">
              <p className="text-slate-200">Accounts: {savingsAccounts.length}</p>
              <button
                type="button"
                onClick={openAddTransferForm}
                className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-1 text-white hover:border-white/60"
              >
                <RefreshCw className="h-3 w-3" /> Transfer
              </button>
              <button
                type="button"
                onClick={openReconcile}
                className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-3 py-1 text-white hover:border-white/60"
              >
                <ListChecks className="h-3 w-3" /> Reconcile
              </button>
            </div>
          }
        >
          <div className="space-y-4 text-sm">
            {savingsAccounts.length ? (
              <div className="-mx-1 flex snap-x snap-mandatory gap-3 overflow-x-auto px-1 pb-1 text-sm">
                {savingsAccounts.map((account) => (
                  <div
                    key={account.id}
                    className="min-w-[280px] snap-start space-y-3 rounded-2xl border border-white/10 bg-white/5 px-4 py-4"
                  >
                    <div className="flex items-start justify-between gap-3">
                      <div className="min-w-0">
                        <p className="truncate font-semibold text-white">{account.name}</p>
                        <p className="text-xs text-slate-300">{account.category}</p>
                      </div>
                      <span className="shrink-0 rounded-full bg-white/10 px-2 py-1 text-[11px] uppercase tracking-[0.2em] text-slate-200">
                        {account.currency}
                      </span>
                    </div>
                    {typeof account.balance?.available === "number" ? (
                      <div className="rounded-xl border border-white/10 bg-white/5 px-3 py-2">
                        <p className="text-[11px] uppercase tracking-[0.3em] text-slate-300">Available</p>
                        <p className="mt-1 text-base font-semibold text-emerald-200">
                          {formatCurrency(account.balance.available, account.currency)}
                        </p>
                        <p className="text-[11px] text-slate-300">
                          Cleared {formatCurrency(account.balance.cleared ?? 0, account.currency)} · Pending{" "}
                          {formatCurrency(account.balance.pending ?? 0, account.currency)}
                        </p>
                      </div>
                    ) : (
                      <p className="text-xs text-slate-300">No balance data yet.</p>
                    )}
                    {account.recent && account.recent.length > 0 && (
                      <div className="space-y-2 rounded-xl border border-white/5 bg-white/5 p-3 text-xs text-slate-200">
                        <div className="flex items-center justify-between">
                          <span className="uppercase tracking-[0.3em] text-slate-300">Recent</span>
                          <span className="text-[11px] text-slate-400">Cleared?</span>
                        </div>
                        {account.recent.slice(0, 3).map((tx) => (
                          <div key={tx.id} className="flex items-center justify-between gap-3">
                            <div className="min-w-0">
                              <p className="truncate font-semibold text-white">
                                {tx.amount >= 0 ? "+" : ""}
                                {formatCurrency(tx.amount, account.currency)}
                              </p>
                              <p className="truncate text-[11px] text-slate-300">{tx.description}</p>
                            </div>
                            <button
                              type="button"
                              onClick={() => markTransactionsCleared([tx.id])}
                              className={`shrink-0 rounded-full border px-2 py-1 text-[11px] font-semibold ${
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
                ))}
              </div>
            ) : (
              <p className="text-sm text-slate-200">No savings or deposit accounts yet.</p>
            )}
          </div>
          <div className="mt-4 space-y-2 rounded-2xl border border-white/5 bg-white/5 p-3 text-xs text-slate-200">
            <div className="flex items-center justify-between">
              <span>Recent deposits</span>
              <span className="text-[11px] uppercase tracking-[0.3em] text-slate-400">Newest</span>
            </div>
            {recentDeposits.length ? (
              recentDeposits.map((income) => (
                <div key={income.id} className="flex items-center justify-between text-sm">
                  <div>
                    <p className="font-medium text-white">{income.description}</p>
                    <p className="text-xs text-slate-300">
                      {formatDate(income.receivedDate)} · {income.accountName ?? "No account"}
                    </p>
                  </div>
                  <span className="font-semibold text-emerald-200">
                    {formatCurrency(income.amount, income.currency ?? defaultCurrency)}
                  </span>
                </div>
              ))
            ) : (
              <p className="text-sm text-slate-200">Log your first income to populate this view.</p>
            )}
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
                    <td className="px-3 py-3 font-medium text-white">{income.description}</td>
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
  onCycleCurrency,
  onToggleRecurring,
}: {
  accounts: AccountItem[];
  goals: GoalItem[];
  onAddInvestmentClick: () => void;
  investmentEntries: InvestmentEntry[];
  displayCurrency: string;
  onCycleCurrency: () => void;
  onToggleRecurring: (id: string, recurrence: Recurrence) => void;
}) {
  const investmentGoals = useMemo(
    () => goals.filter((goal) => goal.type === "INVESTMENT"),
    [goals],
  );
  const totalTargets = investmentGoals.reduce((sum, goal) => sum + goal.targetAmount, 0);
  const totalProgress = investmentGoals.reduce((sum, goal) => sum + goal.currentAmount, 0);
  const totalInvested = investmentEntries.reduce((sum, entry) => sum + entry.amount, 0);
  const averageTicket = investmentEntries.length ? totalInvested / investmentEntries.length : 0;
  const topAccount = useMemo(() => {
    const tally = investmentEntries.reduce<Record<string, number>>((acc, entry) => {
      const key = entry.accountName || "Unassigned";
      acc[key] = (acc[key] ?? 0) + entry.amount;
      return acc;
    }, {});
    const sorted = Object.entries(tally).sort((a, b) => b[1] - a[1]);
    return sorted[0]?.[0] ?? "—";
  }, [investmentEntries]);

  const displayInvestmentEntries = useMemo(
    () =>
      investmentEntries.map((entry) => {
        const account = accounts.find((acct) => acct.id === entry.accountId);
        return account
          ? { ...entry, accountName: account.name, currency: account.currency }
          : entry;
      }),
    [accounts, investmentEntries],
  );

  return (
    <div className="space-y-6">
      <GlassPanel
        variant="rose"
        title="Investments overview"
        subtitle="Accounts dedicated to long-term growth"
        actions={
          <div className="flex flex-wrap items-center gap-2 text-xs">
            <button
              type="button"
              onClick={onCycleCurrency}
              className="rounded-full border border-emerald-300/60 bg-emerald-400/10 px-3 py-1 font-semibold text-white shadow-[0_0_20px_rgba(52,211,153,0.35)] transition hover:border-emerald-200 hover:bg-emerald-400/20"
            >
              Currency: {displayCurrency}
            </button>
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
            label="Progress"
            value={formatINR(totalProgress)}
            accent="bg-white/10 text-white"
            icon={BarChart2}
          />
          <IncomeStatCard
            label="Invested (tracked)"
            value={formatINR(totalInvested)}
            accent="bg-emerald-500/20 text-emerald-100"
            icon={PiggyBank}
          />
          <IncomeStatCard
            label="Avg ticket"
            value={formatINR(averageTicket)}
            accent="bg-cyan-500/20 text-cyan-100"
            icon={BarChart2}
          />
          <IncomeStatCard
            label="Top account"
            value={topAccount}
            accent="bg-indigo-500/20 text-indigo-200"
            icon={Wallet2}
          />
        </div>
        {investmentGoals.length > 0 && (
          <p className="mt-3 text-xs text-slate-200">
            Targeting {formatINR(totalTargets)} across {investmentGoals.length} goals.
          </p>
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
                  <td className="px-3 py-3 text-xs text-slate-200">{entry.description}</td>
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
    });
    setForm((prev) => ({ ...prev, amount: "", note: "", description: "", recurrence: "NONE" }));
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
                  setForm((f) => ({ ...f, recurrence: "NONE" }));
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
  onCycleCurrency,
  onToggleRecurring,
}: {
  expenses: ExpenseEntry[];
  expenseCategories: MetadataCategory[];
  onAddExpenseClick: () => void;
  onAttach: (expenseId: string, file: File) => void;
  displayCurrency: string;
  onCycleCurrency: () => void;
  onToggleRecurring: (id: string, recurrence: Recurrence) => void;
}) {
  const [search, setSearch] = useState("");
  const [page, setPage] = useState(1);
  const [categoryFilter, setCategoryFilter] = useState("all");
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
  const filtered = useMemo(() => {
    const term = search.toLowerCase().trim();
    return expenses.filter((expense) => {
      if (categoryFilter !== "all" && expense.category !== categoryFilter) return false;
      if (!term) return true;
      return (
        expense.description.toLowerCase().includes(term) ||
        expense.category.toLowerCase().includes(term) ||
        expense.goal?.toLowerCase().includes(term)
      );
    });
  }, [expenses, search, categoryFilter]);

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

  return (
    <div className="space-y-4">
      <GlassPanel
        variant="sunset"
        title="Expenses overview"
        subtitle="Personal spending snapshot"
        actions={
          <div className="flex flex-wrap items-center gap-2 text-xs">
            <button
              type="button"
              onClick={onCycleCurrency}
              className="rounded-full border border-emerald-300/60 bg-emerald-400/10 px-3 py-1 font-semibold text-white shadow-[0_0_20px_rgba(52,211,153,0.35)] transition hover:border-emerald-200 hover:bg-emerald-400/20"
            >
              Currency: {displayCurrency}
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
            value={formatINR(totalSpend)}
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
            value={formatINR(avgTicket)}
            accent="bg-cyan-500/20 text-cyan-100"
            icon={BarChart2}
          />
          <IncomeStatCard
            label="Entries logged"
            value={String(expenses.length)}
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
                  <td className="px-3 py-3 font-medium text-white">{expense.description}</td>
                  <td className="px-3 py-3">{expense.category}</td>
                  <td className="px-3 py-3 text-right">{formatINR(expense.amount)}</td>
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
  onUpdateEntry,
}: {
  entries: LedgerTableRow[];
  onUpdateEntry: (
    id: string,
    updates: {
      entryType?: "EXPENSE" | "INCOME" | "INVESTMENT";
      date?: string;
      description?: string;
      category?: string;
      amount?: number;
      notes?: string | null;
    },
  ) => Promise<void>;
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
  const [editing, setEditing] = useState<LedgerTableRow | null>(null);
  const [saving, setSaving] = useState(false);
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

  const filtered = useMemo(() => {
    const term = search.toLowerCase().trim();
    return entries.filter((entry) => {
      if (kindFilter !== "all" && entry.kind !== kindFilter) return false;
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
  }, [entries, search, kindFilter, categoryFilter, paidByFilter]);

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
      className="flex min-h-[70vh] flex-col"
    >
      <div className="flex h-full flex-col">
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
                <th className="px-3 py-2 text-right">Edit</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-200/60 dark:divide-white/5">
              {currentRows.map((entry) => (
              <tr key={entry.id}>
                <td className="px-3 py-3 text-white">{entry.dateLabel}</td>
                <td className="px-3 py-3">{entry.description}</td>
                <td className="px-3 py-3 text-slate-100">
                  <div className="flex flex-col gap-0.5">
                    <span>{entry.category}</span>
                    <span className="text-[10px] uppercase tracking-[0.2em] text-slate-400">{entry.kind}</span>
                  </div>
                </td>
                <td className="px-3 py-3">{entry.paidBy}</td>
                <td className="px-3 py-3 text-xs font-semibold text-slate-200">{entry.currency}</td>
                <td className="px-3 py-3 text-right">{formatCurrency(entry.amount, entry.currency)}</td>
                <td className="px-3 py-3 text-xs text-slate-300">{entry.notes}</td>
                <td className="px-3 py-3 text-right">
                  <button
                    type="button"
                    onClick={() => setEditing(entry)}
                    className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs font-semibold text-white hover:border-white/40"
                  >
                    Edit
                  </button>
                </td>
              </tr>
            ))}
            </tbody>
          </table>
        </div>
      </div>
      {editing && (
        <EditLedgerDialog
          entry={editing}
          saving={saving}
          onClose={() => {
            if (!saving) setEditing(null);
          }}
          onSave={async (updates) => {
            setSaving(true);
            try {
              await onUpdateEntry(editing.id, updates);
              setEditing(null);
            } finally {
              setSaving(false);
            }
          }}
        />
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
    entryType: entry.kind,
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
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="w-full max-w-xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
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

function GoalsSection({
  goals,
  onAddGoalClick,
  onEditProject,
}: {
  goals: GoalItem[];
  onAddGoalClick: () => void;
  onEditProject: (goal: GoalItem) => void;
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
    <GlassPanel
      variant="aurora"
      title="Financial goals"
      subtitle="Plan savings milestones, pay down debt, and celebrate each win"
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
      <div className="mb-4 grid gap-3 md:grid-cols-3">
        <div className="rounded-2xl border border-white/10 bg-white/5 p-3 text-sm text-slate-200">
          <p className="text-xs uppercase tracking-[0.3em] text-slate-400">Overall funding</p>
          <p className="text-2xl font-semibold text-white">{formatINR(totalCurrentAmount)}</p>
          <GoalFundingBar current={totalCurrentAmount} target={totalTargetAmount || totalCurrentAmount || 1} />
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
        <p className="rounded-2xl border border-dashed border-white/15 bg-white/5 px-4 py-6 text-center text-xs uppercase tracking-[0.3em] text-slate-400">
          No goals match the selected filters
        </p>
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
                  <GoalFundingBar current={goal.currentAmount} target={goal.targetAmount || 1} />
                  <div className="grid gap-3 text-xs text-slate-300 sm:grid-cols-2">
                    <div>
                      <p className="text-slate-400">Target amount</p>
                      <p className="text-white">{formatINR(goal.targetAmount)}</p>
                    </div>
                    <div>
                      <p className="text-slate-400">Remaining</p>
                      <p className="text-white">{formatINR(remaining)}</p>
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
  const gradientId = useId();
  const normalized = Math.max(0, Math.min(progress, 100));
  const stroke = 8;
  const radius = (size - stroke) / 2;
  const circumference = 2 * Math.PI * radius;
  const offset = circumference * (1 - normalized / 100);

  return (
    <svg width={size} height={size} className="text-slate-600">
      <g transform={`translate(${size / 2}, ${size / 2})`}>
        <circle
          r={radius}
          stroke="currentColor"
          strokeWidth={stroke}
          fill="none"
          className="text-white/10"
        />
        <circle
          r={radius}
          strokeWidth={stroke}
          fill="none"
          strokeDasharray={`${circumference} ${circumference}`}
          strokeDashoffset={offset}
          strokeLinecap="round"
          transform="rotate(-90)"
          className="text-emerald-400"
          stroke={`url(#${gradientId})`}
        />
        <text
          textAnchor="middle"
          dy="6"
          className="fill-white text-sm font-semibold"
        >
          {normalized.toFixed(0)}%
        </text>
      </g>
      <defs>
        <linearGradient id={gradientId} x1="0%" y1="0%" x2="100%" y2="0%">
          <stop offset="0%" stopColor="#34d399" />
          <stop offset="100%" stopColor="#22d3ee" />
        </linearGradient>
      </defs>
    </svg>
  );
}

function GoalFundingBar({ current, target }: { current: number; target: number }) {
  const safeTarget = target <= 0 ? current || 1 : target;
  const ratio = Math.max(0, Math.min(current / safeTarget, 1));
  return (
    <div>
      <div className="flex items-center justify-between text-[11px] text-slate-300">
        <span>Saved</span>
        <span className="font-semibold text-white">{formatINR(current)}</span>
      </div>
      <div className="mt-1 h-2 rounded-full bg-white/10">
        <div
          className="h-full rounded-full bg-gradient-to-r from-emerald-300 to-cyan-400"
          style={{ width: `${ratio * 100}%` }}
        />
      </div>
      <p className="mt-1 text-[11px] text-slate-400">Target · {formatINR(target)}</p>
    </div>
  );
}

function AddExpenseDialog({
  addExpenseProps,
  onClose,
}: {
  addExpenseProps: AddExpenseFormProps;
  onClose: () => void;
}) {
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">New expense</p>
            <p className="text-2xl font-semibold text-white">Log a personal cost</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
          >
            Close
          </button>
        </div>
        <AddExpenseForm {...addExpenseProps} onSubmitted={onClose} />
      </div>
    </div>
  );
}

type AddTransferDialogProps = {
  accounts: AccountItem[];
  onClose: () => void;
  onSubmit: (payload: { fromAccountId: string; toAccountId: string; amount: number; date: string; reference?: string }) => Promise<void> | void;
};

function AddTransferDialog({ accounts, onClose, onSubmit }: AddTransferDialogProps) {
  const today = new Date().toISOString().slice(0, 10);
  const [form, setForm] = useState({
    fromAccountId: accounts[0]?.id ?? "",
    toAccountId: accounts[1]?.id ?? accounts[0]?.id ?? "",
    amount: "",
    date: today,
    reference: "",
  });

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
    });
    onClose();
  };

  const filteredToAccounts = accounts.filter((acct) => acct.id !== form.fromAccountId);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="w-full max-w-xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">Transfer</p>
            <p className="text-2xl font-semibold text-white">Move funds between accounts</p>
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

type AddIncomeDialogProps = {
  categories: MetadataCategory[];
  accounts: AccountItem[];
  defaultCurrency: string;
  currencyOptions: string[];
  onClose: () => void;
  onSubmit: (payload: IncomeFormData) => Promise<void> | void;
};

function AddIncomeDialog({
  categories,
  accounts,
  defaultCurrency,
  currencyOptions,
  onClose,
  onSubmit,
}: AddIncomeDialogProps) {
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">New income</p>
            <p className="text-2xl font-semibold text-white">Log salary, bonus, or passive intake</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
          >
            Close
          </button>
        </div>
        <AddIncomeForm
          categories={categories}
          accounts={accounts}
          defaultCurrency={defaultCurrency}
          currencyOptions={currencyOptions}
          onSubmit={onSubmit}
          onSubmitted={onClose}
        />
      </div>
    </div>
  );
}

type AddInvestmentDialogProps = {
  accounts: AccountItem[];
  onClose: () => void;
  onSubmit: (payload: {
    date: string;
    accountId: string | null;
    amount: number;
    note?: string;
    description?: string;
    recurrence?: Recurrence;
  }) => Promise<void> | void;
};

function AddInvestmentDialog({ accounts, onClose, onSubmit }: AddInvestmentDialogProps) {
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">New investment</p>
            <p className="text-2xl font-semibold text-white">Log a contribution or buy</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
          >
            Close
          </button>
        </div>
        <AddInvestmentForm accounts={accounts} onSubmit={onSubmit} onSubmitted={onClose} />
      </div>
    </div>
  );
}

type AddIncomeFormProps = {
  categories: MetadataCategory[];
  accounts: AccountItem[];
  defaultCurrency: string;
  currencyOptions: string[];
  onSubmit: (payload: IncomeFormData) => Promise<void> | void;
  onSubmitted: () => void;
};

function AddIncomeForm({
  categories,
  accounts,
  defaultCurrency,
  currencyOptions,
  onSubmit,
  onSubmitted,
}: AddIncomeFormProps) {
  const today = new Date().toISOString().slice(0, 10);
  const [form, setForm] = useState({
    amount: "",
    categoryId: categories[0]?.id ?? "",
    accountId: accounts[0]?.id ?? "",
    receivedDate: today,
    currency: defaultCurrency,
    description: "",
    notes: "",
    recurrence: "NONE",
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
    if (!defaultCurrency) return;
    let cancelled = false;
    Promise.resolve().then(() => {
      if (cancelled) return;
      setForm((prev) => ({
        ...prev,
        currency: defaultCurrency,
      }));
    });
    return () => {
      cancelled = true;
    };
  }, [defaultCurrency]);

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
    });
    onSubmitted();
  };

  const currencyOptionsList = currencyOptions.length ? currencyOptions : ["INR"];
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
          <select
            name="currency"
            value={form.currency}
            onChange={handleChange}
            className="w-full rounded-2xl border border-white/20 bg-white/10 px-4 py-3 text-white"
          >
            {currencyOptionsList.map((currency) => (
              <option key={currency} value={currency}>
                {currency}
              </option>
            ))}
          </select>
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
                  setForm((f) => ({ ...f, recurrence: "NONE" }));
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
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="w-full max-w-md rounded-3xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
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
}: {
  onClose: () => void;
  onSubmit: (goal: GoalFormValues) => void;
  goal: GoalItem | null;
}) {
  const [form, setForm] = useState({
    name: goal?.name ?? "",
    type: goal?.type ?? ("OTHER" as GoalItem["type"]),
    status: goal?.status ?? ("NOT_STARTED" as GoalItem["status"]),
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
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div className="w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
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
                  setForm((f) => ({ ...f, recurrence: "NONE" }));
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
const blueprintMap = new Map(
  (blueprint as { key: string; group: string }[]).map((entry) => [entry.key, entry.group]),
);

const deriveCategoryGroup = (slug: string) => {
  if (blueprintMap.has(slug)) return blueprintMap.get(slug) ?? "Other";
  for (const [key, group] of blueprintMap.entries()) {
    if (slug.startsWith(key) || key.startsWith(slug)) return group;
  }
  return "Other";
};
