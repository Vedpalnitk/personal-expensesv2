import { NextResponse } from "next/server";
import { randomUUID } from "crypto";
import { Prisma } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { requireActiveFolio, requireFolioRole } from "@/lib/folio";
import { handleApiError } from "@/lib/api";

const parseMonthStart = (value?: string | null) => {
  if (!value) return null;
  const [yearPart, monthPart] = value.split("-");
  const year = Number(yearPart);
  const month = Number(monthPart);
  if (!Number.isFinite(year) || !Number.isFinite(month)) return null;
  return new Date(Date.UTC(year, month - 1, 1));
};

export async function GET(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await ensureMetadataBootstrap(user.id, active.folioId);
    const { searchParams } = new URL(request.url);
    const monthParam = searchParams.get("month");
    const currencyParam = searchParams.get("currency");
    const currency = currencyParam ? currencyParam.toUpperCase() : undefined;
    const monthStart = parseMonthStart(monthParam) ?? parseMonthStart(new Date().toISOString().slice(0, 7));
    if (!monthStart) {
      return NextResponse.json({ error: "Invalid month format. Use YYYY-MM." }, { status: 400 });
    }
    const filters: Prisma.Sql[] = [
      Prisma.sql`"folioId" = ${active.folioId}`,
      Prisma.sql`month <= ${monthStart}`,
    ];
    if (currency) {
      filters.push(Prisma.sql`currency = ${currency}::"Currency"`);
    }
    const budgets = await prisma.$queryRaw<
      {
        id: string;
        group: string;
        month: Date;
        amount: Prisma.Decimal;
        currency: string;
      }[]
    >(Prisma.sql`
      SELECT DISTINCT ON ("group", currency) id, "group", month, amount, currency
      FROM monthly_group_budget
      WHERE ${Prisma.join(filters, " AND ")}
      ORDER BY "group" ASC, currency ASC, month DESC, "updatedAt" DESC
    `);
    return NextResponse.json({
      budgets: budgets.map((budget) => ({
        id: budget.id,
        group: budget.group,
        month: budget.month.toISOString(),
        amount: Number(budget.amount),
        currency: budget.currency,
      })),
    });
  } catch (error) {
    console.error("Failed to load budgets", error);
    return handleApiError(error, "Unable to load budgets");
  }
}

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const amount = Number(body.amount);
    const group = typeof body.group === "string" ? body.group : null;
    const currencyRaw = typeof body.currency === "string" ? body.currency : null;
    const currency = currencyRaw ? currencyRaw.toUpperCase() : null;
    const monthStart = parseMonthStart(body.month);
    if (!group || !currency || !monthStart || Number.isNaN(amount) || amount < 0) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    await ensureMetadataBootstrap(user.id, active.folioId);

    const amountDecimal = new Prisma.Decimal(amount.toFixed(2));
    const budgetId = randomUUID();
    const budgets = await prisma.$queryRaw<
      {
        id: string;
        group: string;
        month: Date;
        amount: Prisma.Decimal;
        currency: string;
      }[]
    >(Prisma.sql`
      INSERT INTO monthly_group_budget (id, "userId", "folioId", "group", month, amount, currency, "createdAt", "updatedAt")
      VALUES (${budgetId}, ${user.id}, ${active.folioId}, ${group}, ${monthStart}, ${amountDecimal}, ${currency}::"Currency", NOW(), NOW())
      ON CONFLICT ("folioId", "group", month, currency)
      DO UPDATE SET amount = EXCLUDED.amount, "updatedAt" = NOW()
      RETURNING id, "group", month, amount, currency
    `);
    const budget = budgets[0];
    if (!budget) {
      return NextResponse.json({ error: "Unable to save budget" }, { status: 500 });
    }

    return NextResponse.json({
      budget: {
        id: budget.id,
        group: budget.group,
        month: budget.month.toISOString(),
        amount: Number(budget.amount),
        currency: budget.currency,
      },
    });
  } catch (error) {
    console.error("Failed to save budget", error);
    return handleApiError(error, "Unable to save budget");
  }
}

export async function DELETE(request: Request) {
  try {
    const body = await request.json();
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const id = typeof body.id === "string" ? body.id : null;
    if (id) {
      await prisma.$executeRaw(Prisma.sql`
        DELETE FROM monthly_group_budget
        WHERE id = ${id} AND "folioId" = ${active.folioId}
      `);
      return NextResponse.json({ status: "deleted" });
    }
    const group = typeof body.group === "string" ? body.group : null;
    const currency = typeof body.currency === "string" ? body.currency : null;
    const monthStart = parseMonthStart(body.month);
    if (!group || !currency || !monthStart) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    await prisma.$executeRaw(Prisma.sql`
      DELETE FROM monthly_group_budget
      WHERE "folioId" = ${active.folioId}
        AND "group" = ${group}
        AND month = ${monthStart}
        AND currency = ${currency}::"Currency"
    `);
    return NextResponse.json({ status: "deleted" });
  } catch (error) {
    console.error("Failed to delete budget", error);
    return handleApiError(error, "Unable to delete budget");
  }
}
