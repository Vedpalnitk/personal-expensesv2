import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio, requireFolioRole } from "@/lib/folio";
import { getOrCreateUserSettings } from "@/lib/settings";
import { AccountCategory, Currency, type AccountTransactionType } from "@/generated/prisma/client";
import { handleApiError } from "@/lib/api";
import { recordAuditEvent } from "@/lib/audit";

const debitTypes: AccountTransactionType[] = ["DEBIT", "TRANSFER_OUT"];

const resolveAllowedCurrencies = async (userId: string) => {
  const settings = await getOrCreateUserSettings(userId);
  const primary = settings.primaryCurrency;
  const secondary = settings.secondaryCurrency;
  return secondary && secondary !== primary ? [primary, secondary] : [primary];
};

export async function GET() {
  try {
    const { active } = await requireActiveFolio();

    const [accounts, transactions] = await Promise.all([
      prisma.userAccount.findMany({
        where: { folioId: active.folioId },
        orderBy: [{ category: "asc" }, { createdAt: "asc" }],
      }),
      prisma.accountTransaction.findMany({
        where: { folioId: active.folioId },
        select: {
          accountId: true,
          amount: true,
          type: true,
        },
      }),
    ]);

    const balanceByAccount = new Map<string, { total: number }>();
    const adjust = (accountId: string, amount: number) => {
      const entry = balanceByAccount.get(accountId) ?? { total: 0 };
      entry.total += amount;
      balanceByAccount.set(accountId, entry);
    };

    transactions.forEach((tx) => {
      const raw = Number(tx.amount);
      const signed = debitTypes.includes(tx.type) ? raw * -1 : raw;
      adjust(tx.accountId, signed);
    });

    return NextResponse.json({
      accounts: accounts.map((account) => {
        const agg = balanceByAccount.get(account.id) ?? { total: 0 };
        return {
          id: account.id,
          name: account.name,
          category: account.category,
          currency: account.currency,
          balance: {
            available: agg.total,
          },
        };
      }),
    });
  } catch (error) {
    console.error("Failed to load accounts", error);
    return handleApiError(error, "Unable to load accounts");
  }
}

export async function POST(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const userId = user.id;
    const folioId = active.folioId;
    const body = await request.json();
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const category = typeof body.category === "string" ? body.category : "";
    const currency = typeof body.currency === "string" ? body.currency : "";
    if (!name) {
      return NextResponse.json({ error: "Account name is required" }, { status: 400 });
    }
    if (!Object.values(AccountCategory).includes(category as AccountCategory)) {
      return NextResponse.json({ error: "Invalid account category" }, { status: 400 });
    }
    if (!Object.values(Currency).includes(currency as Currency)) {
      return NextResponse.json({ error: "Invalid currency selection" }, { status: 400 });
    }
    const allowedCurrencies = await resolveAllowedCurrencies(userId);
    if (!allowedCurrencies.includes(currency as Currency)) {
      return NextResponse.json({ error: "Currency not enabled for this workspace" }, { status: 400 });
    }

    const account = await prisma.userAccount.create({
      data: {
        userId,
        folioId,
        name,
        category: category as AccountCategory,
        currency: currency as Currency,
      },
    });
    await recordAuditEvent({
      userId,
      folioId,
      action: "account.create",
      entityType: "userAccount",
      entityId: account.id,
      metadata: { name: account.name, category: account.category, currency: account.currency },
    });
    return NextResponse.json({
      account: {
        id: account.id,
        name: account.name,
        category: account.category,
        currency: account.currency,
      },
    });
  } catch (error) {
    console.error("Failed to create account", error);
    return handleApiError(error, "Unable to create account");
  }
}

export async function PUT(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const folioId = active.folioId;
    const body = await request.json();
    const id = typeof body.id === "string" ? body.id : "";
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const currency = typeof body.currency === "string" ? body.currency : "";
    if (!id) {
      return NextResponse.json({ error: "Account id is required" }, { status: 400 });
    }
    if (!name) {
      return NextResponse.json({ error: "Account name is required" }, { status: 400 });
    }
    if (!Object.values(Currency).includes(currency as Currency)) {
      return NextResponse.json({ error: "Invalid currency selection" }, { status: 400 });
    }
    const allowedCurrencies = await resolveAllowedCurrencies(user.id);
    if (!allowedCurrencies.includes(currency as Currency)) {
      return NextResponse.json({ error: "Currency not enabled for this workspace" }, { status: 400 });
    }

    const existing = await prisma.userAccount.findFirst({ where: { id, folioId } });
    if (!existing) {
      return NextResponse.json({ error: "Account not found" }, { status: 404 });
    }
    const account = await prisma.userAccount.update({
      where: { id },
      data: { name, currency: currency as Currency },
    });
    await recordAuditEvent({
      userId: user.id,
      folioId,
      action: "account.update",
      entityType: "userAccount",
      entityId: account.id,
      metadata: { name: account.name, currency: account.currency },
    });
    return NextResponse.json({
      account: {
        id: account.id,
        name: account.name,
        category: account.category,
        currency: account.currency,
      },
    });
  } catch (error) {
    console.error("Failed to update account", error);
    return handleApiError(error, "Unable to update account");
  }
}

export async function DELETE(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const folioId = active.folioId;
    const body = await request.json();
    const id = typeof body.id === "string" ? body.id : "";
    if (!id) {
      return NextResponse.json({ error: "Account id is required" }, { status: 400 });
    }
    const existing = await prisma.userAccount.findFirst({ where: { id, folioId } });
    if (!existing) {
      return NextResponse.json({ error: "Account not found" }, { status: 404 });
    }
    await prisma.userAccount.delete({ where: { id } });
    await recordAuditEvent({
      userId: user.id,
      folioId,
      action: "account.delete",
      entityType: "userAccount",
      entityId: id,
      metadata: { name: existing.name, currency: existing.currency, category: existing.category },
    });
    return NextResponse.json({ status: "deleted" });
  } catch (error) {
    console.error("Failed to delete account", error);
    return handleApiError(error, "Unable to delete account");
  }
}
