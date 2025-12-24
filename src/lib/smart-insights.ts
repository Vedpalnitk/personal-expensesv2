import { Currency } from "@/generated/prisma/client";

export type SmartInsight = {
  id: string;
  title: string;
  detail: string;
  severity: "info" | "warning" | "positive";
  metric?: string;
};

type ExpenseLike = { amount: number; category: string; date: string; accountId?: string | null };
type IncomeLike = { amount: number; receivedDate: string; description?: string; currency?: Currency };
type VendorPaymentLike = {
  amount: number;
  vendor: string;
  invoiceDate: string;
  dueDate?: string;
  status?: string;
  accountCurrency?: Currency | string | null;
};

type SmartInsightInput = {
  expenses: ExpenseLike[];
  incomes: IncomeLike[];
  vendorPayments: VendorPaymentLike[];
  currency: Currency;
};

export function deriveSmartInsights(input: SmartInsightInput): SmartInsight[] {
  const formatter = new Intl.NumberFormat("en-US", { style: "currency", currency: input.currency });
  const matchesCurrency = (currency?: string | null) =>
    !currency || currency.toUpperCase() === input.currency.toUpperCase();
  const positiveExpenses = input.expenses.filter((expense) => expense.amount > 0);
  const monthKey = (date: string) => date.slice(0, 7);
  const byMonth = new Map<string, number>();
  positiveExpenses.forEach((expense) => {
    const key = monthKey(expense.date);
    byMonth.set(key, (byMonth.get(key) ?? 0) + expense.amount);
  });
  input.vendorPayments.forEach((payment) => {
    const key = monthKey(payment.invoiceDate);
    byMonth.set(key, (byMonth.get(key) ?? 0) + payment.amount);
  });
  const sortedMonths = [...byMonth.entries()].sort((a, b) => (a[0] > b[0] ? -1 : 1));
  const currentMonth = sortedMonths[0];
  const previousMonth = sortedMonths[1];

  const categoryTotals = new Map<string, number>();
  positiveExpenses.forEach((expense) => {
    categoryTotals.set(expense.category, (categoryTotals.get(expense.category) ?? 0) + expense.amount);
  });
  input.vendorPayments.forEach((payment) => {
    categoryTotals.set(
      payment.status ?? "Vendor",
      (categoryTotals.get(payment.status ?? "Vendor") ?? 0) + payment.amount,
    );
  });
  const topCategory = [...categoryTotals.entries()].sort((a, b) => b[1] - a[1])[0];

  const incomeFiltered = input.incomes.filter((inc) => matchesCurrency(inc.currency) && inc.amount > 0);
  const totalIncome = incomeFiltered.reduce((sum, inc) => sum + inc.amount, 0);
  const vendorSpend = input.vendorPayments
    .filter((payment) => matchesCurrency(payment.accountCurrency as string | null))
    .reduce((sum, payment) => sum + payment.amount, 0);
  const totalExpense = positiveExpenses.reduce((sum, exp) => sum + exp.amount, 0) + vendorSpend;
  const savingsRate = totalIncome === 0 ? 0 : ((totalIncome - totalExpense) / totalIncome) * 100;

  const dueSoon = input.vendorPayments
    .filter((payment) => payment.status === "DUE" || payment.status === "SCHEDULED")
    .map((payment) => ({
      ...payment,
      dueDate: payment.dueDate ?? payment.invoiceDate,
    }))
    .map((payment) => ({ ...payment, dueDateValue: toDate(payment.dueDate) }))
    .filter((payment) => !!payment.dueDateValue)
    .sort((a, b) => (a.dueDateValue!.getTime() > b.dueDateValue!.getTime() ? 1 : -1))[0];

  const insights: SmartInsight[] = [];

  const hasTrendSample = sortedMonths.length >= 2;
  if (currentMonth && hasTrendSample) {
    const delta =
      previousMonth && previousMonth[1] > 0
        ? ((currentMonth[1] - previousMonth[1]) / previousMonth[1]) * 100
        : null;
    insights.push({
      id: "trend-monthly",
      title: "Monthly spend trend",
      detail: delta === null
        ? `Spend this month is ${formatter.format(currentMonth[1])}.`
        : `Spend is ${formatter.format(currentMonth[1])}, ${
            delta >= 0 ? "+" : ""
          }${delta.toFixed(1)}% vs last month.`,
      severity: delta !== null && delta > 8 ? "warning" : "info",
      metric: formatter.format(currentMonth[1]),
    });
  }

  if (typeof savingsRate === "number" && Number.isFinite(savingsRate) && totalIncome > 0 && totalExpense > 0) {
    insights.push({
      id: "savings-rate",
      title: "Savings rate",
      detail: `Savings rate is ${savingsRate.toFixed(1)}% based on tracked income vs expenses.`,
      severity: savingsRate >= 20 ? "positive" : "info",
      metric: `${savingsRate.toFixed(1)}%`,
    });
  }

  if (topCategory) {
    insights.push({
      id: "top-category",
      title: "Top spending category",
      detail: `${topCategory[0]} leads with ${formatter.format(topCategory[1])} spent.`,
      severity: "info",
      metric: formatter.format(topCategory[1]),
    });
  }

  if (dueSoon) {
    insights.push({
      id: "upcoming-due",
      title: "Upcoming due",
      detail: `${dueSoon.vendor} due on ${dueSoon.dueDate} for ${formatter.format(dueSoon.amount)}.`,
      severity: "warning",
      metric: formatter.format(dueSoon.amount),
    });
  }

  return insights;
}

function toDate(value?: string) {
  if (!value) return null;
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}
