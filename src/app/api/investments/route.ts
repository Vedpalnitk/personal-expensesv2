import { NextResponse } from "next/server";
import { Prisma, Currency, Recurrence } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";
import { getOrCreateUserSettings } from "@/lib/settings";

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
    const userId = await getPrimaryUserId();
    const investments = await prisma.investment.findMany({
      where: { userId },
      include: { account: true },
      orderBy: [{ date: "desc" }, { createdAt: "desc" }],
    });
    return NextResponse.json({ investments: investments.map((investment) => mapInvestment(investment)) });
  } catch (error) {
    console.error("Failed to load investments", error);
    return NextResponse.json({ error: "Unable to load investments" }, { status: 500 });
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
    const accountId = typeof body.accountId === "string" && body.accountId.trim().length ? body.accountId : null;
    const providedCurrency = parseCurrency(body.currency);

    if (!description || !dateValue || Number.isNaN(dateValue.getTime()) || !Number.isFinite(amount) || amount <= 0) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }

    const userId = await getPrimaryUserId();
    const userSettings = await getOrCreateUserSettings(userId);

    let accountIdToUse: string | null = null;
    let accountCurrency: Currency | null = null;
    if (accountId) {
      const account = await prisma.userAccount.findFirst({ where: { id: accountId, userId } });
      if (account) {
        accountIdToUse = account.id;
        accountCurrency = account.currency;
      }
    }

    const currency = providedCurrency ?? accountCurrency ?? userSettings.primaryCurrency;
    const amountDecimal = new Prisma.Decimal(amount.toFixed(2));
    const investment = await prisma.investment.create({
      data: {
        userId,
        accountId: accountIdToUse,
        amount: amountDecimal,
        currency,
        date: dateValue,
        description,
        note,
        recurrence,
      },
    });

    await prisma.ledgerEntry.create({
      data: {
        userId,
        date: dateValue,
        description,
        category: "Investment",
        amount: amountDecimal,
        notes: note,
      },
    });

    if (accountIdToUse) {
      await prisma.accountTransaction.create({
        data: {
          userId,
          accountId: accountIdToUse,
          amount: amountDecimal,
          type: "DEBIT",
          description,
          reference: note,
          postedAt: dateValue,
          cleared: false,
        },
      });
    }

    const fullInvestment = await prisma.investment.findUnique({
      where: { id: investment.id },
      include: { account: true },
    });
    return NextResponse.json({ investment: mapInvestment(fullInvestment) });
  } catch (error) {
    console.error("Failed to create investment", error);
    return NextResponse.json({ error: "Unable to create investment" }, { status: 500 });
  }
}
