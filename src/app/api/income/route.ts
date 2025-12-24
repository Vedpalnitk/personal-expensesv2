import { NextResponse } from "next/server";
import { Prisma, Recurrence } from "@/generated/prisma/client";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";
import { ensureStatementData } from "@/lib/statement-seed";

const supportedCurrencies = ["INR", "USD", "EUR", "GBP", "SGD"] as const;
type SupportedCurrency = (typeof supportedCurrencies)[number];
const recurrenceOptions: Recurrence[] = ["NONE", "WEEKLY", "MONTHLY", "QUARTERLY", "YEARLY"];
const parseRecurrence = (value: unknown): Recurrence =>
  recurrenceOptions.includes(value as Recurrence) ? (value as Recurrence) : "NONE";

type IncomeWithRelations = Prisma.IncomeGetPayload<{ include: { category: true; account: true } }>;

const mapIncomeEntry = (entry: IncomeWithRelations | null) => {
  if (!entry) return null;
  return {
    id: entry.id,
    categoryId: entry.categoryId,
    categoryName: entry.category.name,
    categorySlug: entry.category.slug,
    accountId: entry.accountId ?? null,
    accountName: entry.account?.name ?? null,
    accountCategory: entry.account?.category ?? null,
    amount: Number(entry.amount),
    currency: entry.currency,
    receivedDate: entry.receivedDate.toISOString().slice(0, 10),
    description: entry.description,
    notes: entry.notes ?? null,
    recurrence: entry.recurrence ?? "NONE",
  };
};

export async function GET() {
  try {
    const userId = await getPrimaryUserId();
    await ensureMetadataBootstrap(userId);
    await ensureStatementData(userId);
    const incomes = await prisma.income.findMany({
      where: { userId },
      include: { category: true, account: true },
      orderBy: [{ receivedDate: "desc" }, { createdAt: "desc" }],
    });
    return NextResponse.json({ incomes: incomes.map((income) => mapIncomeEntry(income)) });
  } catch (error) {
    console.error("Failed to load incomes", error);
    return NextResponse.json({ error: "Unable to load incomes" }, { status: 500 });
  }
}

export async function POST(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    await ensureMetadataBootstrap(userId);
    const payload = await request.json();
    const amountValue = Number(payload.amount);
    const currency = payload.currency as SupportedCurrency;
    const categoryId = typeof payload.categoryId === "string" ? payload.categoryId : "";
    const accountId = typeof payload.accountId === "string" ? payload.accountId : null;
    const receivedDate = typeof payload.receivedDate === "string" ? payload.receivedDate : payload.date;
    const description =
      typeof payload.description === "string" && payload.description.trim().length > 0
        ? payload.description.trim()
        : "";
    const notes = typeof payload.notes === "string" && payload.notes.trim().length > 0 ? payload.notes.trim() : null;
    const recurrence = parseRecurrence(payload.recurrence);

    if (!Number.isFinite(amountValue) || amountValue <= 0) {
      return NextResponse.json({ error: "Amount must be greater than zero" }, { status: 400 });
    }
    if (!supportedCurrencies.includes(currency)) {
      return NextResponse.json({ error: "Invalid currency" }, { status: 400 });
    }
    if (!categoryId) {
      return NextResponse.json({ error: "Income category is required" }, { status: 400 });
    }
    const category = await prisma.transactionCategory.findUnique({ where: { id: categoryId } });
    if (!category || category.userId !== userId || category.kind !== "INCOME") {
      return NextResponse.json({ error: "Invalid income category" }, { status: 400 });
    }
    if (!receivedDate) {
      return NextResponse.json({ error: "Received date is required" }, { status: 400 });
    }
    const parsedDate = new Date(receivedDate);
    if (Number.isNaN(parsedDate.getTime())) {
      return NextResponse.json({ error: "Invalid received date" }, { status: 400 });
    }

    let accountIdToUse: string | null = null;
    if (accountId) {
      const account = await prisma.userAccount.findUnique({ where: { id: accountId } });
      if (!account || account.userId !== userId) {
        return NextResponse.json({ error: "Account not found" }, { status: 404 });
      }
      accountIdToUse = account.id;
    }
    if (!accountIdToUse) {
      const fallback = await prisma.userAccount.findFirst({ where: { userId }, orderBy: { createdAt: "asc" } });
      if (fallback && fallback.currency === currency) {
        accountIdToUse = fallback.id;
      }
    }

    const income = await prisma.income.create({
      data: {
        userId,
        categoryId: category.id,
        accountId: accountIdToUse,
        amount: new Prisma.Decimal(amountValue),
        currency,
        receivedDate: parsedDate,
        description: description || category.name,
        notes,
        recurrence,
      },
    });
    if (accountIdToUse) {
      await prisma.accountTransaction.create({
        data: {
          userId,
          accountId: accountIdToUse,
          amount: new Prisma.Decimal(amountValue),
          type: "CREDIT",
          description: description || category.name,
          reference: notes,
          postedAt: parsedDate,
          cleared: false,
        },
      });
    }
    const created = await prisma.income.findUnique({
      where: { id: income.id },
      include: { category: true, account: true },
    });
    return NextResponse.json({ income: mapIncomeEntry(created) });
  } catch (error) {
    console.error("Failed to create income entry", error);
    return NextResponse.json({ error: "Unable to create income entry" }, { status: 500 });
  }
}

export async function DELETE(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    const payload = await request.json();
    const id = typeof payload.id === "string" ? payload.id : "";
    if (!id) {
      return NextResponse.json({ error: "Income id is required" }, { status: 400 });
    }
    const existing = await prisma.income.findUnique({ where: { id } });
    if (!existing || existing.userId !== userId) {
      return NextResponse.json({ error: "Income not found" }, { status: 404 });
    }
    await prisma.income.delete({ where: { id } });
    return NextResponse.json({ success: true });
  } catch (error) {
    console.error("Failed to delete income entry", error);
    return NextResponse.json({ error: "Unable to delete income entry" }, { status: 500 });
  }
}
