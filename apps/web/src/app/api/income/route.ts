import { NextResponse } from "next/server";
import { Prisma, Recurrence } from "@/generated/prisma/client";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { ensureStatementData } from "@/lib/statement-seed";
import { buildRecurrenceSchedule } from "@/lib/recurrence";
import { handleApiError } from "@/lib/api";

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
    recurrenceEndDate: entry.recurrenceEndDate ? entry.recurrenceEndDate.toISOString().slice(0, 10) : null,
    recurrenceCount: entry.recurrenceCount ?? null,
  };
};

export async function GET() {
  try {
    const { user, active } = await requireActiveFolio();
    await ensureMetadataBootstrap(user.id, active.folioId);
    await ensureStatementData(user.id, active.folioId);
    const incomes = await prisma.income.findMany({
      where: { folioId: active.folioId },
      include: { category: true, account: true },
      orderBy: [{ receivedDate: "desc" }, { createdAt: "desc" }],
    });
    return NextResponse.json({ incomes: incomes.map((income) => mapIncomeEntry(income)) });
  } catch (error) {
    console.error("Failed to load incomes", error);
    return handleApiError(error, "Unable to load incomes");
  }
}

export async function POST(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await ensureMetadataBootstrap(user.id, active.folioId);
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
    const recurrenceCount = Number.isFinite(Number(payload.recurrenceCount))
      ? Math.max(1, Math.floor(Number(payload.recurrenceCount)))
      : null;
    const recurrenceEndDate =
      typeof payload.recurrenceEndDate === "string" && payload.recurrenceEndDate.length
        ? new Date(payload.recurrenceEndDate)
        : null;
    const resolvedRecurrenceCount = recurrence === "NONE" ? null : recurrenceCount;
    const resolvedRecurrenceEndDate = recurrence === "NONE" ? null : recurrenceEndDate;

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
    if (!category || category.folioId !== active.folioId || category.kind !== "INCOME") {
      return NextResponse.json({ error: "Invalid income category" }, { status: 400 });
    }
    if (!receivedDate) {
      return NextResponse.json({ error: "Received date is required" }, { status: 400 });
    }
    const parsedDate = new Date(receivedDate);
    if (Number.isNaN(parsedDate.getTime())) {
      return NextResponse.json({ error: "Invalid received date" }, { status: 400 });
    }
    if (resolvedRecurrenceEndDate && Number.isNaN(resolvedRecurrenceEndDate.getTime())) {
      return NextResponse.json({ error: "Invalid recurrence end date" }, { status: 400 });
    }
    if (resolvedRecurrenceEndDate && resolvedRecurrenceEndDate < parsedDate) {
      return NextResponse.json({ error: "Recurrence end date must be after the start date" }, { status: 400 });
    }

    let accountIdToUse: string | null = null;
    if (accountId) {
      const account = await prisma.userAccount.findUnique({ where: { id: accountId } });
      if (!account || account.folioId !== active.folioId) {
        return NextResponse.json({ error: "Account not found" }, { status: 404 });
      }
      accountIdToUse = account.id;
    }
    if (!accountIdToUse) {
      const fallback = await prisma.userAccount.findFirst({
        where: { folioId: active.folioId },
        orderBy: { createdAt: "asc" },
      });
      if (fallback && fallback.currency === currency) {
        accountIdToUse = fallback.id;
      }
    }

    const schedule = buildRecurrenceSchedule({
      startDate: parsedDate,
      recurrence,
      count: resolvedRecurrenceCount,
      endDate: resolvedRecurrenceEndDate,
    });

    const createdEntries = await prisma.$transaction(async (tx) => {
      const results: IncomeWithRelations[] = [];
      for (const date of schedule) {
        const created = await tx.income.create({
          data: {
            userId: user.id,
            folioId: active.folioId,
            categoryId: category.id,
            accountId: accountIdToUse,
            amount: new Prisma.Decimal(amountValue),
            currency,
            receivedDate: date,
            description: description || category.name,
            notes,
            recurrence,
            recurrenceEndDate: resolvedRecurrenceEndDate ?? null,
            recurrenceCount: resolvedRecurrenceCount,
          },
          include: { category: true, account: true },
        });
        results.push(created);
        if (accountIdToUse) {
          await tx.accountTransaction.create({
            data: {
              userId: user.id,
              folioId: active.folioId,
              accountId: accountIdToUse,
              amount: new Prisma.Decimal(amountValue),
              type: "CREDIT",
              description: description || category.name,
              reference: notes,
              postedAt: date,
            },
          });
        }
      }
      return results;
    });

    const mapped = createdEntries.map((entry) => mapIncomeEntry(entry));
    return NextResponse.json({ income: mapped[0], incomes: mapped });
  } catch (error) {
    console.error("Failed to create income entry", error);
    return handleApiError(error, "Unable to create income entry");
  }
}

export async function DELETE(request: Request) {
  try {
    const { active } = await requireActiveFolio();
    const payload = await request.json();
    const id = typeof payload.id === "string" ? payload.id : "";
    if (!id) {
      return NextResponse.json({ error: "Income id is required" }, { status: 400 });
    }
    const existing = await prisma.income.findUnique({ where: { id } });
    if (!existing || existing.folioId !== active.folioId) {
      return NextResponse.json({ error: "Income not found" }, { status: 404 });
    }
    await prisma.income.delete({ where: { id } });
    return NextResponse.json({ success: true });
  } catch (error) {
    console.error("Failed to delete income entry", error);
    return handleApiError(error, "Unable to delete income entry");
  }
}
