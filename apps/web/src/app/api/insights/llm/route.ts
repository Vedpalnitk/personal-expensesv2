import { NextResponse } from "next/server";
import { Currency } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { getOrCreateUserSettings } from "@/lib/settings";
import { handleApiError } from "@/lib/api";

type LlmInsight = {
  id: string;
  title: string;
  detail: string;
  severity: "info" | "warning" | "positive";
  metric?: string;
};

const MODEL_PRIMARY = process.env.AI_MODEL_PRIMARY?.trim() ?? "";
const PROVIDER_BASE_URL = process.env.AI_PROVIDER_BASE_URL ?? "https://api.anthropic.com";

export async function GET(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    const settings = await getOrCreateUserSettings(user.id);
    const { searchParams } = new URL(request.url);
    const requestedCurrency = searchParams.get("currency")?.toUpperCase();
    const resolvedCurrency = (requestedCurrency || settings.primaryCurrency || "INR") as Currency;

    const now = new Date();
    const start = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - 5, 1));
    const monthKey = (value: Date) => value.toISOString().slice(0, 7);
    const currentKey = monthKey(now);
    const previous = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth() - 1, 1));
    const previousKey = monthKey(previous);

    const [expenses, incomes, vendorPayments] = await Promise.all([
      prisma.expense.findMany({
        where: { folioId: active.folioId, date: { gte: start } },
        include: { category: true, account: { select: { currency: true } } },
      }),
      prisma.income.findMany({
        where: { folioId: active.folioId, receivedDate: { gte: start } },
        include: { account: { select: { currency: true } } },
      }),
      prisma.vendorPayment.findMany({
        where: { folioId: active.folioId, invoiceDate: { gte: start } },
        include: { account: { select: { currency: true } } },
      }),
    ]);

    const matchesCurrency = (currency?: string | null) =>
      !currency || currency.toUpperCase() === resolvedCurrency.toUpperCase();

    const filteredExpenses = expenses.filter((expense) =>
      matchesCurrency(expense.account?.currency ?? null),
    );
    const filteredIncomes = incomes.filter((income) =>
      matchesCurrency(income.account?.currency ?? null),
    );
    const filteredVendorPayments = vendorPayments.filter((payment) =>
      matchesCurrency(payment.account?.currency ?? null),
    );

    const expenseTotal = filteredExpenses.reduce((sum, expense) => sum + Number(expense.amount), 0);
    const incomeTotal = filteredIncomes.reduce((sum, income) => sum + Number(income.amount), 0);
    const vendorTotal = filteredVendorPayments.reduce((sum, payment) => sum + Number(payment.amount), 0);

    const monthTotals = { current: 0, previous: 0 };
    filteredExpenses.forEach((expense) => {
      const key = monthKey(expense.date);
      if (key === currentKey) monthTotals.current += Number(expense.amount);
      if (key === previousKey) monthTotals.previous += Number(expense.amount);
    });
    filteredVendorPayments.forEach((payment) => {
      const key = monthKey(payment.invoiceDate);
      if (key === currentKey) monthTotals.current += Number(payment.amount);
      if (key === previousKey) monthTotals.previous += Number(payment.amount);
    });

    const categoryTotals = new Map<string, number>();
    filteredExpenses.forEach((expense) => {
      const name = expense.category?.name ?? "Miscellaneous";
      categoryTotals.set(name, (categoryTotals.get(name) ?? 0) + Number(expense.amount));
    });
    const topCategories = Array.from(categoryTotals.entries())
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5)
      .map(([name, value]) => ({ name, value }));

    const merchantTotals = new Map<string, number>();
    filteredExpenses.forEach((expense) => {
      const merchant = expense.description.split(",")[0]?.trim() || "Other";
      merchantTotals.set(merchant, (merchantTotals.get(merchant) ?? 0) + Number(expense.amount));
    });
    const topMerchants = Array.from(merchantTotals.entries())
      .sort((a, b) => b[1] - a[1])
      .slice(0, 5)
      .map(([name, value]) => ({ name, value }));

    const recentTransactions = filteredExpenses
      .slice()
      .sort((a, b) => b.date.getTime() - a.date.getTime())
      .slice(0, 12)
      .map((expense) => ({
        date: expense.date.toISOString().slice(0, 10),
        description: expense.description,
        category: expense.category?.name ?? "Miscellaneous",
        amount: Number(expense.amount),
      }));

    const summary = {
      currency: resolvedCurrency,
      periodStart: start.toISOString().slice(0, 10),
      periodEnd: now.toISOString().slice(0, 10),
      totals: {
        income: incomeTotal,
        expense: expenseTotal + vendorTotal,
        net: incomeTotal - expenseTotal - vendorTotal,
      },
      monthlySpend: monthTotals,
      topCategories,
      topMerchants,
      recentTransactions,
    };

    const { insights, modelUsed, warnings } = await generateLlmInsights(summary);

    return NextResponse.json({
      insights,
      generatedAt: new Date().toISOString(),
      modelUsed,
      warnings,
    });
  } catch (error) {
    console.error("Failed to generate LLM insights", error);
    return handleApiError(error, "Unable to generate LLM insights");
  }
}

async function generateLlmInsights(summary: Record<string, unknown>): Promise<{
  insights: LlmInsight[];
  modelUsed: string;
  warnings: string[];
}> {
  const warnings: string[] = [];
  const modelUsed = MODEL_PRIMARY || "(unset)";
  const apiKey = process.env.AI_API_KEY ?? process.env.ANTHROPIC_API_KEY ?? process.env.OPENAI_API_KEY;
  if (!apiKey) {
    warnings.push("LLM disabled: missing AI_API_KEY.");
    return { insights: [], modelUsed, warnings };
  }
  if (!MODEL_PRIMARY) {
    warnings.push("LLM model not configured: set AI_MODEL_PRIMARY.");
    return { insights: [], modelUsed, warnings };
  }

  const prompt = [
    "Return ONLY a JSON array (no prose, no markdown) with 3-5 items.",
    'Each item: { id: string, title: string, detail: string, severity: "info"|"warning"|"positive", metric?: string }.',
    "Use short, direct titles. Tie metrics to the currency in the summary.",
    "Base your analysis strictly on the provided JSON summary.",
    `Summary: ${JSON.stringify(summary)}`,
  ].join("\n");

  const resolvedModel = resolveModelName(MODEL_PRIMARY);
  const isAnthropic = PROVIDER_BASE_URL.includes("anthropic") || resolvedModel.toLowerCase().includes("claude");
  const body = isAnthropic
    ? await callAnthropic(apiKey, resolvedModel, prompt)
    : await callOpenAI(apiKey, resolvedModel, prompt);
  const parsed = parseInsightJson(body);

  if (!parsed.length) {
    warnings.push("LLM returned no usable insights.");
  }
  return { insights: parsed, modelUsed: resolvedModel, warnings };
}

async function callAnthropic(apiKey: string, model: string, prompt: string) {
  const response = await fetch(`${PROVIDER_BASE_URL.replace(/\/$/, "")}/v1/messages`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-api-key": apiKey,
      "anthropic-version": "2023-06-01",
    },
    body: JSON.stringify({
      model,
      max_tokens: 600,
      temperature: 0.2,
      messages: [{ role: "user", content: [{ type: "text", text: prompt }] }],
    }),
  });

  if (!response.ok) {
    const errorText = await response.text().catch(() => response.statusText);
    throw new Error(`Anthropic API ${response.status}: ${errorText}`);
  }

  const json = await response.json();
  const text = json?.content?.[0]?.text;
  if (!text || typeof text !== "string") throw new Error("Anthropic response missing content");
  return text;
}

async function callOpenAI(apiKey: string, model: string, prompt: string) {
  const response = await fetch(`${PROVIDER_BASE_URL.replace(/\/$/, "")}/v1/chat/completions`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model,
      temperature: 0.2,
      messages: [
        {
          role: "system",
          content:
            "Return only JSON array. No prose, no markdown. " +
            'Each item: { id: string, title: string, detail: string, severity: "info"|"warning"|"positive", metric?: string }.',
        },
        { role: "user", content: prompt },
      ],
    }),
  });

  if (!response.ok) {
    const errorText = await response.text().catch(() => response.statusText);
    throw new Error(`OpenAI API ${response.status}: ${errorText}`);
  }

  const json = await response.json();
  const content = json?.choices?.[0]?.message?.content;
  if (!content || typeof content !== "string") throw new Error("OpenAI response missing content");
  return content;
}

function parseInsightJson(raw: string): LlmInsight[] {
  const trimmed = raw.trim();
  const start = trimmed.indexOf("[");
  const end = trimmed.lastIndexOf("]");
  const candidate = start >= 0 && end > start ? trimmed.slice(start, end + 1) : trimmed;
  try {
    const parsed = JSON.parse(candidate);
    if (Array.isArray(parsed)) {
      return parsed.filter(Boolean).map((item, index) => ({
        id: typeof item?.id === "string" ? item.id : `insight-${index}`,
        title: String(item?.title ?? "Insight"),
        detail: String(item?.detail ?? ""),
        severity: item?.severity === "warning" || item?.severity === "positive" ? item.severity : "info",
        metric: typeof item?.metric === "string" ? item.metric : undefined,
      }));
    }
  } catch {
    return [];
  }
  return [];
}

function resolveModelName(model: string) {
  const trimmed = model.trim();
  if (trimmed === "claude-3.5-sonnet") return "claude-3-5-sonnet-20241022";
  if (trimmed === "claude-3.5-haiku") return "claude-3-5-haiku-20241022";
  return trimmed;
}
