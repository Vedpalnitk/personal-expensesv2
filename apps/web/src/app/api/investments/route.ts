import { NextResponse } from "next/server";
import { Prisma, Currency, Recurrence } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { getOrCreateUserSettings } from "@/lib/settings";
import { buildRecurrenceSchedule } from "@/lib/recurrence";
import { handleApiError } from "@/lib/api";

type InvestmentWithAccount = Prisma.InvestmentGetPayload<{ include: { account: true } }>;

const mapInvestment = (investment: InvestmentWithAccount | null) => {
  if (!investment) return null;
  return {
    id: investment.id,
    date: investment.date.toISOString(),
    accountId: investment.accountId ?? null,
    accountName: investment.account?.name ?? "Unassigned",
    currency: investment.currency,
    amount: Number(investment.amount),
    note: investment.note ?? undefined,
    description: investment.description,
    recurrence: investment.recurrence,
    recurrenceEndDate: investment.recurrenceEndDate ? investment.recurrenceEndDate.toISOString().slice(0, 10) : null,
    recurrenceCount: investment.recurrenceCount ?? null,
  };
};

function parseRecurrence(value: unknown): Recurrence {
  if (typeof value !== "string") return Recurrence.NONE;
  const normalized = value.toUpperCase();
  return (Object.values(Recurrence) as string[]).includes(normalized) ? (normalized as Recurrence) : Recurrence.NONE;
}

function parseCurrency(value: unknown): Currency | null {
  if (typeof value !== "string") return null;
  const normalized = value.toUpperCase();
  return (Object.values(Currency) as string[]).includes(normalized) ? (normalized as Currency) : null;
}

export async function GET() {
  try {
    const { active } = await requireActiveFolio();
    const investments = await prisma.investment.findMany({
      where: { folioId: active.folioId },
      include: { account: true },
      orderBy: [{ date: "desc" }, { createdAt: "desc" }],
    });
    return NextResponse.json({ investments: investments.map((investment) => mapInvestment(investment)) });
  } catch (error) {
    console.error("Failed to load investments", error);
    return handleApiError(error, "Unable to load investments");
  }
}

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const amount = Number(body.amount);
    const description =
      typeof body.description === "string" && body.description.trim().length > 0
        ? body.description.trim()
        : null;
    const note = typeof body.note === "string" && body.note.trim().length > 0 ? body.note.trim() : null;
    const dateValue = typeof body.date === "string" && body.date.length ? new Date(body.date) : null;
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
    const accountId = typeof body.accountId === "string" && body.accountId.trim().length ? body.accountId : null;
    const providedCurrency = parseCurrency(body.currency);

    if (!description || !dateValue || Number.isNaN(dateValue.getTime()) || !Number.isFinite(amount) || amount <= 0) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    if (resolvedRecurrenceEndDate && Number.isNaN(resolvedRecurrenceEndDate.getTime())) {
      return NextResponse.json({ error: "Invalid recurrence end date" }, { status: 400 });
    }
    if (resolvedRecurrenceEndDate && resolvedRecurrenceEndDate < dateValue) {
      return NextResponse.json({ error: "Recurrence end date must be after the start date" }, { status: 400 });
    }

    const { user, active } = await requireActiveFolio();
    const userSettings = await getOrCreateUserSettings(user.id);

    let accountIdToUse: string | null = null;
    let accountCurrency: Currency | null = null;
    if (accountId) {
      const account = await prisma.userAccount.findFirst({ where: { id: accountId, folioId: active.folioId } });
      if (account) {
        accountIdToUse = account.id;
        accountCurrency = account.currency;
      }
    }

    const currency = providedCurrency ?? accountCurrency ?? userSettings.primaryCurrency;
    const amountDecimal = new Prisma.Decimal(amount.toFixed(2));
    const schedule = buildRecurrenceSchedule({
      startDate: dateValue,
      recurrence,
      count: resolvedRecurrenceCount,
      endDate: resolvedRecurrenceEndDate,
    });

    const createdInvestments = await prisma.$transaction(async (tx) => {
      const results: InvestmentWithAccount[] = [];
      for (const date of schedule) {
        const investment = await tx.investment.create({
          data: {
            userId: user.id,
            folioId: active.folioId,
            accountId: accountIdToUse,
            amount: amountDecimal,
            currency,
            date,
            description,
            note,
            recurrence,
            recurrenceEndDate: resolvedRecurrenceEndDate ?? null,
            recurrenceCount: resolvedRecurrenceCount,
          },
          include: { account: true },
        });
        results.push(investment);
        if (accountIdToUse) {
          await tx.accountTransaction.create({
            data: {
              userId: user.id,
              folioId: active.folioId,
              accountId: accountIdToUse,
              amount: amountDecimal,
              type: "DEBIT",
              description,
              reference: note,
              postedAt: date,
            },
          });
        }
      }
      return results;
    });

    const mapped = createdInvestments.map((entry) => mapInvestment(entry));
    return NextResponse.json({ investment: mapped[0], investments: mapped });
  } catch (error) {
    console.error("Failed to create investment", error);
    return handleApiError(error, "Unable to create investment");
  }
}
