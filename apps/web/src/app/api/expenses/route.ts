import { NextResponse } from "next/server";
import { Prisma, ExpenseType, Recurrence } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { ensureStatementData } from "@/lib/statement-seed";
import { buildRecurrenceSchedule } from "@/lib/recurrence";
import { handleApiError } from "@/lib/api";

const recurrenceOptions: Recurrence[] = ["NONE", "WEEKLY", "MONTHLY", "QUARTERLY", "YEARLY"];
const parseRecurrence = (value: unknown): Recurrence =>
  recurrenceOptions.includes(value as Recurrence) ? (value as Recurrence) : "NONE";

const toAttachment = (value: string) => {
  const normalized = value.startsWith("http") || value.startsWith("/") ? value : `/${value}`;
  const name = normalized.split("/").pop() ?? normalized;
  return {
    key: normalized,
    url: normalized,
    name,
    size: 0,
  };
};

const mapExpense = (expense: Awaited<ReturnType<typeof prisma.expense.findFirst<{
  include: {
    category: true;
    goal: true;
    account: true;
  };
}>>>) => {
  if (!expense) return null;
  return {
    id: expense.id,
    date: expense.date.toISOString(),
    description: expense.description,
    category: expense.category?.name ?? "Miscellaneous",
    amount: Number(expense.amount),
    currency: expense.account?.currency ?? null,
    notes: expense.notes ?? undefined,
    goal: expense.goal?.name ?? undefined,
    recurrence: expense.recurrence ?? "NONE",
    recurrenceEndDate: expense.recurrenceEndDate ? expense.recurrenceEndDate.toISOString().slice(0, 10) : null,
    recurrenceCount: expense.recurrenceCount ?? null,
    accountId: expense.accountId ?? null,
    accountName: expense.account?.name ?? null,
    attachment: expense.attachmentKeys[0] ? toAttachment(expense.attachmentKeys[0]) : undefined,
  };
};

const mapLedgerEntry = (entry: Awaited<ReturnType<typeof prisma.ledgerEntry.findFirst>>) => {
  if (!entry) return null;
  return {
    id: entry.id,
    dateLabel: entry.date.toISOString(),
    dateValue: entry.date.toISOString(),
    description: entry.description,
    category: entry.category,
    amount: Number(entry.amount),
    notes: entry.notes ?? undefined,
  };
};

export async function GET() {
  try {
    const { user, active } = await requireActiveFolio();
    await ensureMetadataBootstrap(user.id, active.folioId);
    await ensureStatementData(user.id, active.folioId);
    const expenses = await prisma.expense.findMany({
      where: { folioId: active.folioId },
      orderBy: { date: "desc" },
      include: {
        category: true,
        goal: true,
        account: true,
      },
    });
    const categories = await prisma.transactionCategory.findMany({
      where: { folioId: active.folioId, kind: "EXPENSE", isActive: true },
      orderBy: { name: "asc" },
      select: { name: true },
    });
    return NextResponse.json({
      expenses: expenses.map((expense) => mapExpense(expense)),
      categories: categories.map((category) => category.name),
    });
  } catch (error) {
    console.error("Failed to load expenses", error);
    return handleApiError(error, "Unable to load expenses");
  }
}

export async function POST(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    const body = await request.json();
    const amount = Number(body.amount);
    const accountId = typeof body.accountId === "string" ? body.accountId : undefined;
    if (!body.date || !body.description || !body.category || Number.isNaN(amount) || amount <= 0) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    await ensureMetadataBootstrap(user.id, active.folioId);

    const metadataCategory = await prisma.transactionCategory.findFirst({
      where: { folioId: active.folioId, kind: "EXPENSE", name: body.category, isActive: true },
    });
    if (!metadataCategory) {
      return NextResponse.json({ error: "Category not configured. Update metadata settings first." }, { status: 400 });
    }

    let category = await prisma.expenseCategory.findFirst({
      where: { folioId: active.folioId, name: metadataCategory.name },
    });
    if (!category) {
      category = await prisma.expenseCategory.create({
        data: {
          userId: user.id,
          folioId: active.folioId,
          name: metadataCategory.name,
          description: `${metadataCategory.name} (via metadata)`,
          type: ExpenseType.MAINTENANCE,
        },
      });
    }

    let goalId: string | undefined;
    if (body.goal) {
      const goal = await prisma.goal.findFirst({
        where: { folioId: active.folioId, name: body.goal },
      });
      if (goal) {
        goalId = goal.id;
      }
    }

    const attachmentKey = body.attachment?.url && typeof body.attachment.url === "string" ? body.attachment.url : undefined;
    const recurrence = parseRecurrence(body.recurrence);
    const recurrenceCount = Number.isFinite(Number(body.recurrenceCount))
      ? Math.max(1, Math.floor(Number(body.recurrenceCount)))
      : null;
    const recurrenceEndDate =
      typeof body.recurrenceEndDate === "string" && body.recurrenceEndDate.length
        ? new Date(body.recurrenceEndDate)
        : null;
    const resolvedRecurrenceCount = recurrence === "NONE" ? null : recurrenceCount;
    const resolvedRecurrenceEndDate = recurrence === "NONE" ? null : recurrenceEndDate;
    let accountIdToUse: string | undefined;
    if (accountId) {
      const account = await prisma.userAccount.findFirst({ where: { id: accountId, folioId: active.folioId } });
      if (account) accountIdToUse = account.id;
    }
    if (!accountIdToUse) {
      const fallback = await prisma.userAccount.findFirst({
        where: { folioId: active.folioId },
        orderBy: { createdAt: "asc" },
      });
      accountIdToUse = fallback?.id;
    }
    if (resolvedRecurrenceEndDate && Number.isNaN(resolvedRecurrenceEndDate.getTime())) {
      return NextResponse.json({ error: "Invalid recurrence end date" }, { status: 400 });
    }
    const startDate = new Date(body.date);
    if (Number.isNaN(startDate.getTime())) {
      return NextResponse.json({ error: "Invalid date" }, { status: 400 });
    }
    if (resolvedRecurrenceEndDate && resolvedRecurrenceEndDate < startDate) {
      return NextResponse.json({ error: "Recurrence end date must be after the start date" }, { status: 400 });
    }

    const schedule = buildRecurrenceSchedule({
      startDate,
      recurrence,
      count: resolvedRecurrenceCount,
      endDate: resolvedRecurrenceEndDate,
    });

    const created = await prisma.$transaction(async (tx) => {
      const expenses: Awaited<ReturnType<typeof prisma.expense.create>>[] = [];
      const ledgerEntries: Awaited<ReturnType<typeof prisma.ledgerEntry.create>>[] = [];
      for (const date of schedule) {
        const expense = await tx.expense.create({
          data: {
            userId: user.id,
            folioId: active.folioId,
            categoryId: category.id,
            accountId: accountIdToUse ?? null,
            date,
            description: body.description,
            amount: new Prisma.Decimal(amount.toFixed(2)),
            type: ExpenseType.MAINTENANCE,
            notes: body.notes ?? null,
            attachmentKeys: attachmentKey ? [attachmentKey] : [],
            goalId,
            recurrence,
            recurrenceEndDate: resolvedRecurrenceEndDate ?? null,
            recurrenceCount: resolvedRecurrenceCount,
          },
        });
        expenses.push(expense);
        const ledgerEntry = await tx.ledgerEntry.create({
          data: {
            userId: user.id,
            folioId: active.folioId,
            expenseId: expense.id,
            date,
            description: body.description,
            category: category.name,
            amount: new Prisma.Decimal(amount.toFixed(2)),
            notes: body.notes ?? null,
          },
        });
        ledgerEntries.push(ledgerEntry);
        if (accountIdToUse) {
          await tx.accountTransaction.create({
            data: {
              userId: user.id,
              folioId: active.folioId,
              accountId: accountIdToUse,
              amount: new Prisma.Decimal(amount.toFixed(2)),
              type: "DEBIT",
              description: body.description,
              reference: body.notes ?? null,
              postedAt: date,
            },
          });
        }
      }
      return { expenses, ledgerEntries };
    });

    const expensesWithRelations = await prisma.expense.findMany({
      where: { id: { in: created.expenses.map((expense) => expense.id) } },
      include: { category: true, goal: true, account: true },
      orderBy: { date: "desc" },
    });
    const mappedExpenses = expensesWithRelations.map((expense) => mapExpense(expense));
    const mappedLedger = created.ledgerEntries.map((entry) => mapLedgerEntry(entry));

    return NextResponse.json({
      expense: mappedExpenses[0] ?? null,
      expenses: mappedExpenses,
      ledgerEntry: mappedLedger[0] ?? null,
      ledgerEntries: mappedLedger,
    });
  } catch (error) {
    console.error("Failed to create expense", error);
    return handleApiError(error, "Unable to create expense");
  }
}

export async function PATCH(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    const payload = await request.json();
    const id = typeof payload.id === "string" ? payload.id : "";
    const attachmentKey = typeof payload.attachmentKey === "string" ? payload.attachmentKey : "";
    if (!id || !attachmentKey) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    const existing = await prisma.expense.findUnique({
      where: { id },
      include: { category: true, goal: true, account: true },
    });
    if (!existing || existing.folioId !== active.folioId) {
      return NextResponse.json({ error: "Expense not found" }, { status: 404 });
    }
    const updated = await prisma.expense.update({
      where: { id },
      data: { attachmentKeys: [attachmentKey] },
      include: { category: true, goal: true, account: true },
    });
    return NextResponse.json({ expense: mapExpense(updated) });
  } catch (error) {
    console.error("Failed to update expense", error);
    return handleApiError(error, "Unable to update expense");
  }
}
