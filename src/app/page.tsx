"use client";

import { ChangeEvent, FormEvent, useCallback, useEffect, useMemo, useState, useId } from "react";
import Link from "next/link";
import {
  ArrowDownRight,
  ArrowUpRight,
  BarChart2,
  ClipboardList,
  Info,
  LineChart,
  ListChecks,
  Moon,
  Menu,
  Settings,
  Sparkles,
  Sun,
  TrendingUp,
  Wallet2,
  Target,
} from "lucide-react";
import { GlassPanel } from "@/components/glass-panel";
import { StatusBadge } from "@/components/status-badge";
import { ToastProvider, useToast } from "@/components/toast-provider";
import type { FloorBalance, GoalItem, VendorPaymentRecord } from "@/data/mock";
import { formatCurrency, formatINR } from "@/lib/format";

const navItems = [
  { id: "dashboard", label: "Dashboard", icon: LineChart },
  { id: "expenses", label: "Expenses", icon: ClipboardList },
  { id: "payments", label: "Payments", icon: Wallet2 },
  { id: "ledger", label: "Ledger", icon: BarChart2 },
  { id: "goals", label: "Goals", icon: Target },
] as const;

type SectionId = (typeof navItems)[number]["id"];
const PAGE_SIZE = 10;
type LedgerSummaryRow = {
  id: string;
  floor: string;
  totalShare: number;
  balance: number;
};
type LedgerTableRow = {
  id: string;
  dateLabel: string;
  dateValue: Date;
  description: string;
  category: string;
  paidBy: string;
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
};
type ExpenseEntry = {
  id: string;
  date: string;
  description: string;
  category: string;
  amount: number;
  notes?: string;
  attachment?: UploadedAttachment;
  goal?: string;
};
type ExpenseFormData = {
  date: string;
  description: string;
  category: string;
  amount: number;
  notes?: string;
  attachment?: UploadedAttachment;
  goal?: string;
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
type TransferRecord = {
  id: string;
  date: string; // ISO string
  from: string;
  to: string;
  amount: number;
  recordedOn: string; // ISO string
  reference?: string;
};
type ResidentProfile = {
  id: string;
  name: string;
  floor: string;
  role: string;
  contact: string;
};
type PeerTransferFormData = {
  from: string;
  to: string;
  amount: string;
  date: string;
  reference?: string;
};
type VendorPaymentFormData = {
  vendor: string;
  service: string;
  amount: string;
  from: string;
  invoiceDate: string;
  dueDate: string;
  method: string;
  reference: string;
  status: VendorPaymentRecord["status"];
};
type PaymentFormSubmission =
  | { kind: "peer"; data: PeerTransferFormData }
  | { kind: "vendor"; data: VendorPaymentFormData };

type SortDirection = "asc" | "desc";
type SortState<K extends string = string> = {
  key: K;
  direction: SortDirection;
};

const CUSTOM_CATEGORY_VALUE = "__custom-category";
const CUSTOM_GOAL_VALUE = "__custom-project";
const getInitials = (name: string) =>
  name
    .split(" ")
    .filter(Boolean)
    .map((part) => part[0])
    .join("")
    .slice(0, 2)
    .toUpperCase();

type AddExpenseFormProps = {
  categories: string[];
  goals: string[];
  floors: string[];
  onAddCategory: (label: string) => void;
  onAddGoal: (label: string) => void;
  onUploadAttachment: (file: File) => Promise<UploadedAttachment>;
  onSubmit: (expense: ExpenseFormData) => void;
};
type AddExpenseFormComponentProps = AddExpenseFormProps & { onSubmitted?: () => void };

const defaultCategories = [
  "Electricity",
  "Lift",
  "Water",
  "Advance (Home Pool)",
  "Cleaning Services",
  "Repair",
  "Renovation",
  "Miscellaneous",
];
type GoalFormValues = Omit<GoalItem, "id">;

const monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
type Alert = {
  id: string;
  title: string;
  detail: string;
  type: "settlement" | "budget" | "reminder";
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
  const [theme, setTheme] = useState<"dark" | "light">(() => {
    if (typeof window === "undefined") return "dark";
    const stored = window.localStorage.getItem("xp-theme");
    return stored === "light" || stored === "dark" ? stored : "dark";
  });
  const [mobileNavOpen, setMobileNavOpen] = useState(false);
  const [expenses, setExpenses] = useState<ExpenseEntry[]>([]);
  const [categories, setCategories] = useState<string[]>(defaultCategories);
  const [goals, setGoals] = useState<string[]>([]);
  const [goalList, setGoalList] = useState<GoalItem[]>([]);
  const [floorBalances, setFloorBalances] = useState<FloorBalance[]>([]);
  const [ledgerEntries, setLedgerEntries] = useState<LedgerTableRow[]>([]);
  const [addExpenseOpen, setAddExpenseOpen] = useState(false);
  const [addPaymentOpen, setAddPaymentOpen] = useState(false);
  const [goalModalOpen, setGoalModalOpen] = useState(false);
  const [goalEditing, setGoalEditing] = useState<GoalItem | null>(null);
  const [profileEditOpen, setProfileEditOpen] = useState(false);
  const [currencyPreferences, setCurrencyPreferences] = useState<{ primary: string; secondary: string | null }>({
    primary: "INR",
    secondary: null,
  });
  // Single user app - hardcoded default user
  const currentUser = useMemo(() => ({
    id: "default-user",
    name: "Default User",
    role: "User",
    floor: "",
    contact: ""
  }), []);
  const [transferRecords, setTransferRecords] = useState<TransferRecord[]>([]);
  const [vendorPaymentRecords, setVendorPaymentRecords] = useState<VendorPaymentRecord[]>([]);
  const vendorNameOptions = useMemo(
    () => Array.from(new Set(vendorPaymentRecords.map((payment) => payment.vendor))),
    [vendorPaymentRecords],
  );
  const floorOptions = useMemo(() => floorBalances.map((floor) => floor.floor), [floorBalances]);
  const totalPayable = useMemo(
    () => floorBalances.filter((floor) => floor.balance < 0).reduce((sum, floor) => sum + floor.balance, 0),
    [floorBalances],
  );
  useEffect(() => {
    setGoals((prev) => {
      const names = goalList.map((goal) => goal.name);
      const combined = new Set([...prev, ...names]);
      return Array.from(combined);
    });
  }, [goalList]);
  const sortedExpenses = useMemo(
    () =>
      [...expenses].sort(
        (a, b) => new Date(a.date).getTime() - new Date(b.date).getTime(),
      ),
    [expenses],
  );
  const monthlyTrend = useMemo(() => groupExpensesByMonth(sortedExpenses), [sortedExpenses]);
  const monthlyAverage = useMemo(() => {
    if (!monthlyTrend.length) return 0;
    const sum = monthlyTrend.reduce((acc, row) => acc + row.total, 0);
    return sum / monthlyTrend.length;
  }, [monthlyTrend]);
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
        detail: `${largestDebt.floor} owes ${formatINR(Math.abs(largestDebt.balance))} to the pool.`,
        type: "settlement",
      });
    }
    if (monthlyAverage > 10000) {
      list.push({
        id: "alert-budget",
        title: "Budget threshold",
        detail: `Monthly average spend is ${formatINR(monthlyAverage)}.`,
        type: "budget",
      });
    }
    const upcomingVendor = [...vendorPaymentRecords]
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
  }, [floorBalances, monthlyAverage, vendorPaymentRecords]);
  const handleAddCategory = (label: string) => {
    setCategories((prev) =>
      prev.includes(label) ? prev : [...prev, label],
    );
  };
  const handleAddProject = (label: string) => {
    setGoals((prev) => (prev.includes(label) ? prev : [...prev, label]));
  };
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
      setGoals((prev) => (prev.includes(goal.name) ? prev : [...prev, goal.name]));
      notifySuccess(goalEditing ? "Project updated" : "Project added", goal.name);
    } catch (error) {
      console.error("Failed to save project", error);
      notifyError("Failed to save project", error);
    } finally {
      setGoalEditing(null);
      setGoalModalOpen(false);
    }
  };
  const handleUserChange = (userId: string) => {
    void userId;
    // No-op for single user app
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
        ] = await Promise.all([
          fetch("/api/expenses", { cache: "no-store" }),
          fetch("/api/vendor-payments", { cache: "no-store" }),
          fetch("/api/goals", { cache: "no-store" }),
          fetch("/api/ledger", { cache: "no-store" }),
          fetch("/api/metadata", { cache: "no-store" }),
        ]);
        if (!expensesRes.ok) throw new Error("Failed to load expenses");
        if (!vendorRes.ok) throw new Error("Failed to load vendor payments");
        if (!projectsRes.ok) throw new Error("Failed to load goals");
        if (!ledgerRes.ok) throw new Error("Failed to load ledger");
        if (!metadataRes.ok) throw new Error("Failed to load metadata");

        const [
          expensesData,
          vendorData,
          projectsData,
          ledgerData,
          metadataData,
        ] = await Promise.all([
          expensesRes.json(),
          vendorRes.json(),
          projectsRes.json(),
          ledgerRes.json(),
          metadataRes.json(),
        ]);
        if (ignore) return;

        if (metadataData?.currencies?.selected) {
          setCurrencyPreferences({
            primary: metadataData.currencies.selected.primary,
            secondary: metadataData.currencies.selected.secondary ?? null,
          });
        }

        if (Array.isArray(expensesData.expenses)) {
          setExpenses(expensesData.expenses);
        }
        if (Array.isArray(expensesData.categories)) {
          setCategories((prev) => {
            const merged = new Set([...prev, ...expensesData.categories]);
            return Array.from(merged);
          });
        }
        if (Array.isArray(vendorData.vendorPayments)) {
          setVendorPaymentRecords(
            vendorData.vendorPayments.map((payment: VendorPaymentRecord) => ({
              ...payment,
              invoiceDate: payment.invoiceDate.slice(0, 10),
              dueDate: payment.dueDate ? payment.dueDate.slice(0, 10) : undefined,
            })),
          );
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
            };
          });
          setLedgerEntries(mapped);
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
        setExpenses((prev) => [payload.expense, ...prev]);
        setCategories((prev) =>
          prev.includes(payload.expense.category) ? prev : [...prev, payload.expense.category],
        );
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
          },
          ...prev,
        ]);
      }
      await refreshFloors();
    } catch (error) {
      console.error("Failed to add expense", error);
      notifyError("Failed to add expense", error);
    }
  };
  const handleAddPayment = async (payload: PaymentFormSubmission) => {
    try {
      if (payload.kind === "peer") {
        const amountValue = Number(payload.data.amount);
        if (!Number.isFinite(amountValue) || amountValue <= 0) return;
        const response = await fetch("/api/payments", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            from: payload.data.from,
            to: payload.data.to,
            amount: amountValue,
            date: payload.data.date,
            reference: payload.data.reference,
          }),
        });
        const data = await response.json().catch(() => null);
        if (!response.ok || !data) {
          const message =
            (data && typeof data.error === "string" && data.error) ||
            (await response.text().catch(() => null)) ||
            "Failed to record payment";
          throw new Error(message);
        }
        if (data?.transfer) {
          const transfer: TransferRecord = {
            id: data.transfer.id,
            date: data.transfer.date,
            from: data.transfer.from,
            to: data.transfer.to,
            amount: data.transfer.amount,
            recordedOn: data.transfer.recordedOn,
            reference: data.transfer.reference ?? undefined,
          };
          setTransferRecords((prev) => [transfer, ...prev]);
          notifySuccess("Payment recorded", `${transfer.from} → ${transfer.to}`);
        }
        await Promise.all([refreshFloors(), refreshTransfers()]);
        return;
      }
      const amountValue = Number(payload.data.amount);
      if (!Number.isFinite(amountValue) || amountValue <= 0) return;
      const response = await fetch("/api/vendor-payments", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          vendor: payload.data.vendor,
          service: payload.data.service,
          from: payload.data.from,
          amount: amountValue,
          invoiceDate: payload.data.invoiceDate,
          dueDate: payload.data.dueDate,
          method: payload.data.method,
          reference: payload.data.reference,
          status: payload.data.status,
        }),
      });
      const data = await response.json().catch(() => null);
      if (!response.ok || !data) {
        const message =
          (data && typeof data.error === "string" && data.error) ||
          (await response.text().catch(() => null)) ||
          "Failed to add vendor payment";
        throw new Error(message);
      }
      if (data?.vendorPayment) {
        const vendorPayment: VendorPaymentRecord = {
          id: data.vendorPayment.id,
          vendor: data.vendorPayment.vendor,
          service: data.vendorPayment.service,
          from: data.vendorPayment.from,
          amount: data.vendorPayment.amount,
          invoiceDate: data.vendorPayment.invoiceDate.slice(0, 10),
          dueDate: data.vendorPayment.dueDate?.slice(0, 10),
          method: data.vendorPayment.method,
          reference: data.vendorPayment.reference ?? "",
          status: data.vendorPayment.status,
        };
        setVendorPaymentRecords((prev) => [vendorPayment, ...prev]);
        notifySuccess("Vendor payment logged", vendorPayment.vendor);
      }
      await Promise.all([refreshFloors(), refreshVendorPayments()]);
    } catch (error) {
      console.error("Failed to add payment", error);
      notifyError("Failed to add payment", error);
    }
  };
  const recentTransfers = useMemo(() => transferRecords.slice(0, 4), [transferRecords]);
  const ledgerSummaryRows = useMemo(() => buildLedgerSummaryData(expenses, floorBalances), [expenses, floorBalances]);
  const ledgerTableEntries = ledgerEntries;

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
  const refreshTransfers = async () => {
    try {
      const response = await fetch("/api/payments", { cache: "no-store" });
      if (!response.ok) throw new Error("Failed to refresh transfers");
      const data = await response.json();
      if (Array.isArray(data.transfers)) {
        const mapped: TransferRecord[] = data.transfers.map((transfer: TransferRecord) => ({
          id: transfer.id,
          date: transfer.date,
          from: transfer.from,
          to: transfer.to,
          amount: transfer.amount,
          recordedOn: transfer.recordedOn,
          reference: transfer.reference ?? undefined,
        }));
        setTransferRecords(mapped);
      }
    } catch (error) {
      console.error("Failed to refresh transfers", error);
    }
  };
  const refreshVendorPayments = async () => {
    try {
      const response = await fetch("/api/vendor-payments", { cache: "no-store" });
      if (!response.ok) throw new Error("Failed to refresh vendor payments");
      const data = await response.json();
      if (Array.isArray(data.vendorPayments)) {
        setVendorPaymentRecords(
          data.vendorPayments.map((payment: VendorPaymentRecord) => ({
            ...payment,
            invoiceDate: payment.invoiceDate.slice(0, 10),
            dueDate: payment.dueDate ? payment.dueDate.slice(0, 10) : undefined,
          })),
        );
      }
    } catch (error) {
      console.error("Failed to refresh vendor payments", error);
    }
  };
  const addExpenseProps = {
    categories,
    goals,
    floors: floorOptions,
    onAddCategory: handleAddCategory,
    onAddGoal: handleAddProject,
    onUploadAttachment: uploadAttachment,
    onSubmit: handleAddExpense,
  };
  const openAddExpenseForm = () => setAddExpenseOpen(true);
  const closeAddExpenseForm = () => setAddExpenseOpen(false);
  const openAddPaymentForm = () => setAddPaymentOpen(true);
  const closeAddPaymentForm = () => setAddPaymentOpen(false);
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
      {addPaymentOpen && (
        <AddPaymentDialog
          floors={floorOptions}
          vendors={vendorNameOptions}
          onClose={closeAddPaymentForm}
          onSubmit={async (payload) => {
            await handleAddPayment(payload);
            closeAddPaymentForm();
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
          {activeSection === "dashboard" && (
            <DashboardSection
              recentTransfers={recentTransfers}
              monthlyAverage={monthlyAverage}
              monthlyTrend={monthlyTrend}
              ledgerSummary={ledgerSummaryRows}
              categoryBreakdown={categoryBreakdown}
              recentExpenses={recentExpensesList}
              projectsData={goalList}
              onAddExpenseClick={openAddExpenseForm}
              onAddPaymentClick={openAddPaymentForm}
              currentUser={currentUser}
              onUserChange={handleUserChange}
              userProfiles={[]}
              floorBalances={[]}
              totalPayable={totalPayable}
              alerts={alerts}
            />
          )}
          {activeSection === "expenses" && (
            <ExpensesSection
              expenses={sortedExpenses}
              onAddExpenseClick={openAddExpenseForm}
            />
          )}
          {activeSection === "payments" && (
            <PaymentsSection
              transfers={transferRecords}
              vendorPayments={vendorPaymentRecords}
              onAddPaymentClick={openAddPaymentForm}
            />
          )}
          {activeSection === "ledger" && <LedgerSection entries={ledgerTableEntries} />}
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
  recentTransfers,
  monthlyAverage,
  monthlyTrend,
  ledgerSummary,
  categoryBreakdown,
  recentExpenses,
  projectsData,
  onAddExpenseClick,
  onAddPaymentClick,
  currentUser,
  onUserChange,
  userProfiles,
  floorBalances,
  totalPayable,
  alerts,
}: {
  recentTransfers: TransferRecord[];
  monthlyAverage: number;
  monthlyTrend: MonthlyTrendRow[];
  ledgerSummary: LedgerSummaryRow[];
  categoryBreakdown: Record<string, number>;
  recentExpenses: ExpenseEntry[];
  projectsData: GoalItem[];
  onAddExpenseClick: () => void;
  onAddPaymentClick: () => void;
  currentUser: ResidentProfile;
  onUserChange: (userId: string) => void;
  userProfiles: ResidentProfile[];
  floorBalances: FloorBalance[];
  totalPayable: number;
  alerts: Alert[];
}) {
  const yearlyProjection = monthlyAverage * 12;
  const weeklyRunRate = monthlyAverage / 4.33;
  const [snapshotFilter, setSnapshotFilter] = useState<"all" | "credit" | "debit">("all");
  const [summaryPeriod, setSummaryPeriod] = useState<"current" | "previous">("current");
  const [trendRange, setTrendRange] = useState<"3m" | "6m">("6m");
  const [runRateMode, setRunRateMode] = useState<"monthly" | "weekly">("monthly");
  const [balanceFilter, setBalanceFilter] = useState<"all" | "owing">("all");
  const [categoryFilter, setCategoryFilter] = useState<"all" | "top3">("all");
  const [transactionsFilter, setTransactionsFilter] = useState("all");
  const [alertsFilter, setAlertsFilter] = useState<"all" | "settlement" | "budget" | "reminder">("all");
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
  const poolBalance = useMemo(
    () => floorBalances.reduce((acc, floor) => acc + floor.balance, 0),
    [floorBalances],
  );
  const outstandingDues = Math.abs(totalPayable);
  const myBalance = useMemo(() => {
    if (!currentUser) return 0;
    return floorBalances.find((entry) => entry.floor === currentUser.floor)?.balance ?? 0;
  }, [floorBalances, currentUser]);
  const myPositionTrend = myBalance >= 0 ? ("credit" as const) : ("debit" as const);
  const snapshotMetrics = [
    {
      label: "Pool balance",
      value: formatINR(poolBalance),
      trend: poolBalance >= 0 ? ("credit" as const) : ("debit" as const),
    },
    { label: "Outstanding dues", value: formatINR(outstandingDues), trend: "debit" as const },
    { label: "My position", value: formatINR(myBalance), trend: myPositionTrend },
  ].filter((metric) => (snapshotFilter === "all" ? true : metric.trend === snapshotFilter));
  const filteredTrend = monthlyTrend.slice(-(trendRange === "3m" ? 3 : 6));
  const maxTrend = filteredTrend.reduce((max, item) => Math.max(max, item.total), 0) || 1;
  const runRateMetrics =
    runRateMode === "monthly"
      ? [
          { label: "Monthly average", value: formatINR(monthlyAverage) },
          { label: "Projected yearly", value: formatINR(yearlyProjection) },
        ]
      : [
          { label: "Weekly run rate", value: formatINR(weeklyRunRate) },
          { label: "Daily average", value: formatINR(weeklyRunRate / 7) },
        ];
  const filteredBalances =
    balanceFilter === "all" ? ledgerSummary : ledgerSummary.filter((row) => row.balance < 0);
  const categoryEntries = Object.entries(categoryBreakdown).sort((a, b) => b[1] - a[1]);
  const displayedCategories =
    categoryFilter === "top3" ? categoryEntries.slice(0, 3) : categoryEntries;
  const transactionCategories = [
    "all",
    ...new Set(recentExpenses.map((expense) => expense.description.split(",")[0]?.trim() ?? "General")),
  ];
  const filteredTransactions =
    transactionsFilter === "all"
      ? recentExpenses
      : recentExpenses.filter(
          (expense) =>
            (expense.description.split(",")[0]?.trim() ?? "General") === transactionsFilter,
        );
  const filteredAlerts =
    alertsFilter === "all" ? alerts : alerts.filter((alert) => alert.type === alertsFilter);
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

  return (
    <div className="space-y-4">
      <GlassPanel
        variant="midnight"
        title="Live Snapshot"
        subtitle="Autocalculated every save"
        actions={
          <div className="flex flex-wrap items-center gap-2">
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={currentUser.id}
              onChange={(event) => onUserChange(event.target.value)}
            >
              {userProfiles.map((profile) => (
                <option key={profile.id} value={profile.id}>
                  Viewing as {profile.name}
                </option>
              ))}
            </select>
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={snapshotFilter}
              onChange={(event) => setSnapshotFilter(event.target.value as typeof snapshotFilter)}
            >
              <option value="all">All</option>
              <option value="credit">Receivable</option>
              <option value="debit">Payable</option>
            </select>
            <button
              type="button"
              onClick={onAddPaymentClick}
              className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-4 py-2 text-sm font-medium text-white hover:border-white/60"
            >
              <Wallet2 className="h-4 w-4" /> + Payment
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
        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
          {snapshotMetrics.map((metric) => (
            <MetricRow key={metric.label} label={metric.label} value={metric.value} trend={metric.trend} />
          ))}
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
            <p className="text-4xl font-semibold text-white">{formatINR(summaryValue)}</p>
            <p className="text-xs text-slate-200">
              Compare: {formatINR(comparisonTarget)} •{" "}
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
            {filteredTrend.map((trend) => (
              <TrendBar key={trend.id} label={trend.label} value={trend.total} max={maxTrend} />
            ))}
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
          variant="aurora"
          title="Member balance overview"
          subtitle="Who owes whom right now"
          actions={
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={balanceFilter}
              onChange={(event) => setBalanceFilter(event.target.value as typeof balanceFilter)}
            >
              <option value="all">All floors</option>
              <option value="owing">Only owing</option>
            </select>
          }
        >
          <div className="grid gap-3 text-sm">
            {filteredBalances.map((row) => {
              const isCurrent = row.floor === currentUser.floor;
              return (
                <div
                  key={row.id}
                  className={`flex items-center justify-between rounded-2xl border px-4 py-3 ${
                    isCurrent ? "border-white/40 bg-white/10" : "border-white/10 bg-white/5"
                  }`}
                >
                  <div>
                    <p className="text-sm font-semibold text-white">
                      {row.floor} {isCurrent && <span className="text-xs text-emerald-300">(You)</span>}
                    </p>
                    <p className="text-xs text-slate-300">
                      {row.balance >= 0 ? "Receives" : "Owes"} {formatINR(Math.abs(row.balance))}
                    </p>
                  </div>
                  <span
                    className={`rounded-full px-3 py-1 text-xs font-semibold ${
                      row.balance >= 0 ? "bg-emerald-500/20 text-emerald-200" : "bg-rose-500/20 text-rose-100"
                    }`}
                  >
                    {row.balance >= 0 ? "Credit" : "Debit"}
                  </span>
                </div>
              );
            })}
          </div>
        </GlassPanel>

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
          <div className="flex flex-wrap gap-4">
            {displayedCategories.map(([category, amount]) => {
              const total = Object.values(categoryBreakdown).reduce((acc, val) => acc + val, 0);
              const percent = total === 0 ? 0 : (amount / total) * 100;
              return (
                <div key={category} className="flex flex-1 min-w-[120px] flex-col rounded-2xl border border-white/10 bg-white/5 p-4">
                  <p className="text-sm font-semibold text-white">{category}</p>
                  <p className="text-lg text-white">{formatINR(amount)}</p>
                  <p className="text-xs text-slate-300">{percent.toFixed(1)}%</p>
                  <div className="mt-2 h-1 rounded-full bg-white/10">
                    <div className="h-full rounded-full bg-gradient-to-r from-emerald-300 to-cyan-400" style={{ width: `${percent}%` }} />
                  </div>
                </div>
              );
            })}
          </div>
        </GlassPanel>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <GlassPanel variant="cobalt" title="Recent payments" subtitle="Last 4 settlements from docs/expenses-2.jpeg">
          <div className="space-y-3">
            {recentTransfers.map((payment) => (
              <div key={payment.id} className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                <div>
                  <p className="text-sm font-medium text-white">
                    {payment.from} → {payment.to}
                  </p>
                  <p className="text-xs text-slate-300">
                    Recorded {formatDate(payment.recordedOn)} · {formatMonthLabel(payment.date)}
                  </p>
                </div>
                <p className="text-sm font-semibold text-white">{formatINR(payment.amount)}</p>
              </div>
            ))}
          </div>
        </GlassPanel>

        <GlassPanel variant="midnight" title="Upcoming reminders" subtitle="Automation queue">
          <div className="space-y-3">
            {["Water usage alert", "Transfer follow-up", "Quarterly audit"]?.map((label) => (
              <div key={label} className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3 text-sm">
                <div>
                  <p className="text-white">{label}</p>
                  <p className="text-xs text-slate-300">Triggered when balance deviates ±5k</p>
                </div>
                <ListChecks className="h-4 w-4 text-emerald-300" />
              </div>
            ))}
          </div>
        </GlassPanel>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        <GlassPanel
          variant="sunset"
          title="Recent transactions"
          subtitle="Latest expenses imported"
          actions={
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
          }
        >
          <div className="space-y-3 text-sm">
            {filteredTransactions.map((expense) => (
              <div key={expense.id} className="flex items-start justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                <div>
                  <p className="text-white">{expense.description}</p>
                  <p className="text-xs text-slate-300">{expense.category} · {new Date(expense.date).toLocaleDateString()}</p>
                </div>
                <p className="text-sm font-semibold text-white">
                  {formatINR(expense.amount)}
                </p>
              </div>
            ))}
          </div>
        </GlassPanel>

        <GlassPanel
          variant="midnight"
          title="Alerts & reminders"
          subtitle="Keep everyone in sync"
          actions={
            <select
              className="rounded-full border border-white/20 bg-white/10 px-3 py-1 text-xs text-white"
              value={alertsFilter}
              onChange={(event) => setAlertsFilter(event.target.value as typeof alertsFilter)}
            >
              <option value="all">All</option>
              <option value="settlement">Settlement</option>
              <option value="budget">Budget</option>
              <option value="reminder">Reminder</option>
            </select>
          }
        >
          <div className="space-y-3 text-sm">
            {filteredAlerts.map((alert) => (
              <div key={alert.id} className="rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
                <p className="text-white">{alert.title}</p>
                <p className="text-xs text-slate-300">{alert.detail}</p>
              </div>
            ))}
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

function ExpensesSection({
  expenses,
  onAddExpenseClick,
}: {
  expenses: ExpenseEntry[];
  onAddExpenseClick: () => void;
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
  const rowsPerPage = 8;

  const categoryOptions = useMemo(
    () => ["all", ...new Set(expenses.map((expense) => expense.category))],
    [expenses],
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

  return (
    <GlassPanel variant="cobalt" title="Expenses" subtitle="Track every shared spend">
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
                    "—"
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </GlassPanel>
  );
}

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

function LedgerSection({ entries }: { entries: LedgerTableRow[] }) {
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
  const categoryOptions = useMemo(
    () => ["all", ...new Set(entries.map((entry) => entry.category))],
    [entries],
  );
  const paidByOptions = useMemo(
    () => ["all", ...new Set(entries.map((entry) => entry.paidBy))],
    [entries],
  );

  const filtered = useMemo(() => {
    const term = search.toLowerCase().trim();
    return entries.filter((entry) => {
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
  }, [entries, search, categoryFilter, paidByFilter]);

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
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-200/60 dark:divide-white/5">
              {currentRows.map((entry) => (
              <tr key={entry.id}>
                <td className="px-3 py-3 text-white">{entry.dateLabel}</td>
                <td className="px-3 py-3">{entry.description}</td>
                <td className="px-3 py-3 text-slate-100">{entry.category}</td>
                <td className="px-3 py-3">{entry.paidBy}</td>
                <td className="px-3 py-3 text-xs font-semibold text-slate-200">{entry.currency}</td>
                <td className="px-3 py-3 text-right">{formatCurrency(entry.amount, entry.currency)}</td>
                <td className="px-3 py-3 text-xs text-slate-300">{entry.notes}</td>
              </tr>
            ))}
            </tbody>
          </table>
        </div>
      </div>
    </GlassPanel>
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
      <div className="w-full max-w-3xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">New expense</p>
            <p className="text-2xl font-semibold text-white">Log a shared cost</p>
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

type AddPaymentDialogProps = {
  floors: string[];
  vendors: string[];
  onClose: () => void;
  onSubmit: (payload: PaymentFormSubmission) => Promise<void> | void;
};

function AddPaymentDialog({ floors, vendors, onClose, onSubmit }: AddPaymentDialogProps) {
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/80 backdrop-blur">
      <div
        data-testid="payment-dialog"
        className="w-full max-w-2xl rounded-4xl border border-white/10 bg-slate-900/90 p-6 text-white shadow-2xl shadow-slate-900/50"
      >
        <div className="mb-4 flex items-center justify-between">
          <div>
            <p className="text-xs uppercase tracking-[0.4em] text-slate-300">New payment</p>
            <p className="text-2xl font-semibold text-white">Record transfer</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-full border border-white/20 px-3 py-1 text-xs uppercase tracking-[0.3em] text-slate-200"
          >
            Close
          </button>
        </div>
        <AddPaymentForm floors={floors} vendors={vendors} onSubmit={onSubmit} onSubmitted={onClose} />
      </div>
    </div>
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

type AddPaymentFormProps = {
  floors: string[];
  vendors: string[];
  onSubmit: (payload: PaymentFormSubmission) => Promise<void> | void;
  onSubmitted: () => void;
};

function AddPaymentForm({ floors, vendors, onSubmit, onSubmitted }: AddPaymentFormProps) {
  const today = new Date().toISOString().slice(0, 10);
  const [mode, setMode] = useState<"peer" | "vendor">("peer");
  const [peerData, setPeerData] = useState<PeerTransferFormData>({
    from: floors[0] ?? "",
    to: floors[1] ?? floors[0] ?? "",
    amount: "",
    date: today,
    reference: "",
  });
  const [vendorData, setVendorData] = useState<VendorPaymentFormData>({
    vendor: vendors[0] ?? "",
    service: "",
    amount: "",
    from: floors[0] ?? "",
    invoiceDate: today,
    dueDate: today,
    method: "UPI",
    reference: "",
    status: "DUE",
  });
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
      }));
    });
    return () => {
      cancelled = true;
    };
  }, [floors]);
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
      <div className="flex justify-end">
        <button
          type="submit"
          disabled={mode === "peer" ? peerDisabled : vendorDisabled}
          className="inline-flex items-center gap-2 rounded-full border border-white/30 bg-white/10 px-6 py-2 text-sm font-medium text-white hover:border-white/60 disabled:cursor-not-allowed disabled:opacity-60"
        >
          <Wallet2 className="h-4 w-4" /> Save payment
        </button>
      </div>
    </form>
  );
}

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
            className="inline-flex items-center justify-center rounded-full bg-white/90 px-4 py-2 text-sm font-semibold text-slate-900 shadow-lg shadow-indigo-500/20 transition hover:bg-white disabled:cursor-not-allowed disabled:opacity-60"
          >
            {goal ? "Save changes" : "Save goal"}
          </button>
        </form>
      </div>
    </div>
  );
}

function AddExpenseForm({
  categories,
  goals,
  floors,
  onAddCategory,
  onAddGoal,
  onUploadAttachment,
  onSubmit,
  onSubmitted,
}: AddExpenseFormComponentProps) {
  const [form, setForm] = useState({
    date: new Date().toISOString().slice(0, 10),
    description: "",
    category: categories[0] ?? "Miscellaneous",
    amount: "",
    paidBy: floors[0] ?? "",
    notes: "",
    goal: "",
  });
  const [customCategory, setCustomCategory] = useState("");
  const [customProject, setCustomProject] = useState("");
  const [attachment, setAttachment] = useState<UploadedAttachment | null>(null);
  const [uploading, setUploading] = useState(false);
  useEffect(() => {
    setForm((prev) => {
      if (!floors.length) return prev;
      return prev.paidBy && floors.includes(prev.paidBy) ? prev : { ...prev, paidBy: floors[0] };
    });
  }, [floors]);

  const handleChange = (
    event: ChangeEvent<HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement>,
  ) => {
    const { name, value } = event.target;
    setForm((prev) => ({ ...prev, [name]: value }));
  };

  const handleAttachmentChange = async (event: ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    if (!file) return;
    try {
      setUploading(true);
      const uploaded = await onUploadAttachment(file);
      setAttachment(uploaded);
    } catch (error) {
      console.error("Failed to upload attachment", error);
    } finally {
      setUploading(false);
    }
  };

  const handleSubmit = (event: FormEvent) => {
    event.preventDefault();
    let finalCategory = form.category;
    if (finalCategory === CUSTOM_CATEGORY_VALUE) {
      const normalized = customCategory.trim();
      if (!normalized) return;
      onAddCategory(normalized);
      finalCategory = normalized;
    }

    let finalGoal = form.goal;
    if (finalGoal === CUSTOM_GOAL_VALUE) {
      const normalized = customProject.trim();
      if (normalized) {
        onAddGoal(normalized);
        finalGoal = normalized;
      } else {
        finalGoal = "";
      }
    }

    onSubmit({
      date: form.date,
      description: form.description,
      category: finalCategory,
      amount: Number(form.amount),
      notes: form.notes,
      goal: finalGoal || undefined,
      attachment: attachment ?? undefined,
    });

    setForm((prev) => ({
      ...prev,
      description: "",
      amount: "",
      paidBy: floors[0] ?? "",
      notes: "",
      goal: "",
      category: categories[0] ?? "Miscellaneous",
    }));
    setCustomCategory("");
    setCustomProject("");
    setAttachment(null);
    onSubmitted?.();
  };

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
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Paid by</span>
          <select
            name="paidBy"
            value={form.paidBy}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            required
          >
            {floors.map((floor) => (
              <option key={floor} value={floor}>
                {floor}
              </option>
            ))}
          </select>
        </label>
      </div>
      <label className="flex flex-col gap-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Description</span>
        <input
          type="text"
          name="description"
          value={form.description}
          onChange={handleChange}
          className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          placeholder="Short summary"
          required
        />
      </label>
      <div className="grid gap-3 md:grid-cols-3">
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Category</span>
          <select
            name="category"
            value={form.category}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          >
            {categories.map((category) => (
              <option key={category} value={category}>
                {category}
              </option>
            ))}
            <option value={CUSTOM_CATEGORY_VALUE}>Custom…</option>
          </select>
        </label>
        {form.category === CUSTOM_CATEGORY_VALUE && (
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">New category</span>
            <input
              type="text"
              value={customCategory}
              onChange={(event) => setCustomCategory(event.target.value)}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            />
          </label>
        )}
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
        <label className="flex flex-col gap-1">
          <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Goal (optional)</span>
          <select
            name="goal"
            value={form.goal}
            onChange={handleChange}
            className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
          >
            <option value="">None</option>
            {goals.map((goal) => (
              <option key={goal} value={goal}>
                {goal}
              </option>
            ))}
            <option value={CUSTOM_GOAL_VALUE}>New goal…</option>
          </select>
        </label>
        {form.goal === CUSTOM_GOAL_VALUE && (
          <label className="flex flex-col gap-1">
            <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Goal name</span>
            <input
              type="text"
              value={customProject}
              onChange={(event) => setCustomProject(event.target.value)}
              className="rounded-2xl border border-white/20 bg-white/10 px-3 py-2 text-white"
            />
          </label>
        )}
      </div>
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
      <label className="flex flex-col gap-1">
        <span className="text-xs uppercase tracking-[0.3em] text-slate-300">Attachment</span>
        <input
          type="file"
          onChange={handleAttachmentChange}
          className="rounded-2xl border border-dashed border-white/30 bg-white/5 px-3 py-2 text-white file:text-white"
        />
        {uploading && <span className="text-[10px] uppercase tracking-[0.3em] text-slate-400">Uploading…</span>}
        {!uploading && attachment && (
          <span className="text-[10px] uppercase tracking-[0.3em] text-slate-400">Attached: {attachment.name}</span>
        )}
      </label>
      <button
        type="submit"
        disabled={uploading || !floors.length}
        className="inline-flex items-center justify-center rounded-full bg-white/90 px-4 py-2 text-sm font-semibold text-slate-900 shadow-lg shadow-indigo-500/20 transition hover:bg-white disabled:cursor-not-allowed disabled:opacity-60"
      >
        Add expense
      </button>
    </form>
  );
}

function MetricRow({
  label,
  value,
  trend,
}: {
  label: string;
  value: string;
  trend: "credit" | "debit";
}) {
  const isCredit = trend === "credit";
  const trendStyles = isCredit
    ? "bg-emerald-500/10 text-emerald-600 dark:text-emerald-200"
    : "bg-rose-500/10 text-rose-600 dark:text-rose-200";
  const TrendIcon = isCredit ? ArrowUpRight : ArrowDownRight;

  return (
    <div className="flex items-center justify-between rounded-2xl border border-white/10 bg-white/5 px-4 py-3">
      <div className="pr-3">
        <p className="text-xs uppercase tracking-[0.3em] text-slate-300">{label}</p>
        <p className="text-lg font-semibold text-white">{value}</p>
      </div>
      <span className={`inline-flex items-center gap-1 rounded-full px-3 py-1 text-xs ${trendStyles}`}>
        <TrendIcon className="h-3.5 w-3.5" />
        {isCredit ? "Credit" : "Debit"}
      </span>
    </div>
  );
}

function TrendBar({ label, value, max }: { label: string; value: number; max: number }) {
  const ratio = max === 0 ? 0 : Math.min(100, Math.max(0, (value / max) * 100));

  return (
    <div>
      <div className="flex items-center justify-between text-xs text-slate-200">
        <span>{label}</span>
        <span className="font-semibold text-white">{formatINR(value)}</span>
      </div>
      <div className="mt-2 h-2 rounded-full bg-white/10">
        <div
          className="h-full rounded-full bg-gradient-to-r from-cyan-300 to-blue-500"
          style={{ width: `${ratio}%` }}
        />
      </div>
    </div>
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

function buildLedgerSummaryData(expenses: ExpenseEntry[], floors: FloorBalance[]): LedgerSummaryRow[] {
  if (!floors.length) return [];
  const total = expenses.reduce((sum, expense) => sum + expense.amount, 0);
  const equalShare = floors.length ? total / floors.length : 0;
  return floors.map((floor) => ({
    id: floor.id,
    floor: floor.floor,
    totalShare: equalShare,
    balance: floor.balance,
  }));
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

function formatMonthLabel(dateString: string) {
  const date = new Date(dateString);
  const month = monthNames[date.getUTCMonth()] ?? "Jan";
  const year = String(date.getUTCFullYear()).slice(-2);
  return `${month}-${year}`;
}
