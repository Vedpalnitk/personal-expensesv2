import { NextResponse } from "next/server";
import { Prisma, ExpenseType } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";
import { ensureMetadataBootstrap } from "@/lib/metadata";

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
  };
}>>>) => {
  if (!expense) return null;
  return {
    id: expense.id,
    date: expense.date.toISOString(),
    description: expense.description,
    category: expense.category?.name ?? "Miscellaneous",
    amount: Number(expense.amount),
    notes: expense.notes ?? undefined,
    goal: expense.goal?.name ?? undefined,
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
    const userId = await getPrimaryUserId();
    await ensureMetadataBootstrap(userId);
    const expenses = await prisma.expense.findMany({
      where: { userId },
      orderBy: { date: "desc" },
      include: {
        category: true,
        goal: true,
      },
    });
    const categories = await prisma.transactionCategory.findMany({
      where: { userId, kind: "EXPENSE", isActive: true },
      orderBy: { name: "asc" },
      select: { name: true },
    });
    return NextResponse.json({
      expenses: expenses.map((expense) => mapExpense(expense)),
      categories: categories.map((category) => category.name),
    });
  } catch (error) {
    console.error("Failed to load expenses", error);
    return NextResponse.json({ error: "Unable to load expenses" }, { status: 500 });
  }
}

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const amount = Number(body.amount);
    if (!body.date || !body.description || !body.category || Number.isNaN(amount) || amount <= 0) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    const userId = await getPrimaryUserId();
    await ensureMetadataBootstrap(userId);

    const metadataCategory = await prisma.transactionCategory.findFirst({
      where: { userId, kind: "EXPENSE", name: body.category, isActive: true },
    });
    if (!metadataCategory) {
      return NextResponse.json({ error: "Category not configured. Update metadata settings first." }, { status: 400 });
    }

    let category = await prisma.expenseCategory.findFirst({
      where: { userId, name: metadataCategory.name },
    });
    if (!category) {
      category = await prisma.expenseCategory.create({
        data: {
          userId,
          name: metadataCategory.name,
          description: `${metadataCategory.name} (via metadata)`,
          type: ExpenseType.MAINTENANCE,
        },
      });
    }

    let goalId: string | undefined;
    if (body.goal) {
      const goal = await prisma.goal.findFirst({
        where: { userId, name: body.goal },
      });
      if (goal) {
        goalId = goal.id;
      }
    }

    const attachmentKey = body.attachment?.url && typeof body.attachment.url === "string" ? body.attachment.url : undefined;
    const expense = await prisma.expense.create({
      data: {
        userId,
        categoryId: category.id,
        date: new Date(body.date),
        description: body.description,
        amount: new Prisma.Decimal(amount.toFixed(2)),
        type: ExpenseType.MAINTENANCE,
        notes: body.notes ?? null,
        attachmentKeys: attachmentKey ? [attachmentKey] : [],
        goalId,
      },
    });

    await prisma.ledgerEntry.create({
      data: {
        userId,
        expenseId: expense.id,
        date: new Date(body.date),
        description: body.description,
        category: category.name,
        amount: new Prisma.Decimal(amount.toFixed(2)),
        notes: body.notes ?? null,
      },
    });

    const fullExpense = await prisma.expense.findUnique({
      where: { id: expense.id },
      include: {
        category: true,
        goal: true,
      },
    });
    const ledgerEntry = await prisma.ledgerEntry.findFirst({
      where: { expenseId: expense.id },
      orderBy: { createdAt: "desc" },
    });
    return NextResponse.json({ expense: mapExpense(fullExpense), ledgerEntry: mapLedgerEntry(ledgerEntry) });
  } catch (error) {
    console.error("Failed to create expense", error);
    return NextResponse.json({ error: "Unable to create expense" }, { status: 500 });
  }
}
