import { NextResponse } from "next/server";
import { Prisma } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { createMetadataCategory, ensureMetadataBootstrap } from "@/lib/metadata";
import { handleApiError } from "@/lib/api";
import { recordAuditEvent } from "@/lib/audit";

type LedgerEntryWithRelations = Prisma.LedgerEntryGetPayload<{
  include: { expense: { include: { account: true } } };
}>;

type LedgerUpdatePayload = {
  id: string;
  entryType?: "EXPENSE" | "INCOME" | "INVESTMENT";
  date?: string;
  description?: string;
  category?: string;
  amount?: number;
  notes?: string | null;
};

type StatementAccountTx = {
  accountName: string;
  currency: string;
  type: string;
};

type IncomeWithRelations = Prisma.IncomeGetPayload<{ include: { category: true; account: true } }>;
type InvestmentWithAccount = Prisma.InvestmentGetPayload<{ include: { account: true } }>;
type TransferWithAccount = Prisma.AccountTransactionGetPayload<{ include: { account: true } }>;

const makeInvestmentCurrencyLookup = async (folioId: string) => {
  const investments = await prisma.investment.findMany({
    where: { folioId },
    select: { date: true, description: true, amount: true, currency: true },
  });
  const lookup = new Map<string, string>();
  const keys = new Set<string>();
  investments.forEach((investment) => {
    const key = `${investment.date.toISOString()}|${investment.description}|${investment.amount.toFixed(2)}`;
    lookup.set(key, investment.currency);
    keys.add(key);
  });
  return { lookup, keys };
};

const makeStatementAccountTxLookup = async (folioId: string) => {
  const txs = await prisma.accountTransaction.findMany({
    where: { folioId, id: { startsWith: "accttx-" } },
    select: {
      id: true,
      type: true,
      account: {
        select: {
          name: true,
          currency: true,
        },
      },
    },
  });
  const lookup = new Map<string, StatementAccountTx>();
  txs.forEach((tx) => {
    if (!tx.account) return;
    lookup.set(tx.id, { accountName: tx.account.name, currency: tx.account.currency, type: tx.type });
  });
  return lookup;
};

const mapLedgerEntry = (
  entry: LedgerEntryWithRelations,
  investmentCurrencyLookup: Map<string, string>,
  statementAccountTxLookup: Map<string, StatementAccountTx>,
) => {
  if (!entry) return null;
  const dateValue = entry.date;
  const fallbackInvestmentCurrency = investmentCurrencyLookup.get(
    `${entry.date.toISOString()}|${entry.description}|${entry.amount.toFixed(2)}`,
  );
  const fallbackStatementTx =
    entry.id.startsWith("leg-")
      ? statementAccountTxLookup.get(`accttx-${entry.id.slice("leg-".length)}`)
      : undefined;
  const currency =
    entry.expense?.account?.currency ?? fallbackInvestmentCurrency ?? fallbackStatementTx?.currency ?? null;
  const paidBy = entry.expense?.account?.name ?? fallbackStatementTx?.accountName ?? "Personal";
  const kind = entry.expenseId
    ? "EXPENSE"
    : fallbackInvestmentCurrency
      ? "INVESTMENT"
      : fallbackStatementTx?.type === "CREDIT"
        ? "INCOME"
        : "EXPENSE";
  return {
    id: entry.id,
    dateLabel: entry.date.toISOString(),
    dateValue: dateValue.toISOString(),
    description: entry.description,
    category: entry.category,
    amount: Number(entry.amount),
    currency,
    notes: entry.notes ?? undefined,
    paidBy,
    kind,
  };
};

async function ensureExpenseCategory(userId: string, folioId: string, name: string) {
  const normalizedName = name.trim() || "General";
  const existingMetadata = await prisma.transactionCategory.findFirst({
    where: { folioId, kind: "EXPENSE", name: normalizedName },
  });
  const metadata = existingMetadata ?? (await createMetadataCategory(userId, folioId, "EXPENSE", normalizedName));
  const existingExpenseCategory = await prisma.expenseCategory.findFirst({
    where: { folioId, name: metadata.name },
  });
  if (existingExpenseCategory) return existingExpenseCategory;
  return prisma.expenseCategory.create({
    data: {
      userId,
      folioId,
      name: metadata.name,
      description: `${metadata.name} (via ledger edit)`,
      type: "OTHER",
    },
  });
}

async function ensureIncomeCategory(userId: string, folioId: string, name: string) {
  const normalizedName = name.trim() || "Income";
  const existing = await prisma.transactionCategory.findFirst({
    where: { folioId, kind: "INCOME", name: normalizedName },
  });
  if (existing) return existing;
  return createMetadataCategory(userId, folioId, "INCOME", normalizedName);
}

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

const mapIncomeLedgerRow = (income: IncomeWithRelations) => ({
  id: `income:${income.id}`,
  dateLabel: income.receivedDate.toISOString(),
  dateValue: income.receivedDate.toISOString(),
  description: income.description,
  category: income.category.name,
  amount: Number(income.amount),
  currency: income.currency,
  notes: income.notes ?? undefined,
  paidBy: income.account?.name ?? "Personal",
  kind: "INCOME" as const,
});

const mapInvestmentLedgerRow = (investment: InvestmentWithAccount) => ({
  id: `investment:${investment.id}`,
  dateLabel: investment.date.toISOString(),
  dateValue: investment.date.toISOString(),
  description: investment.description,
  category: "Investment",
  amount: Number(investment.amount),
  currency: investment.currency,
  notes: investment.note ?? undefined,
  paidBy: investment.account?.name ?? "Personal",
  kind: "INVESTMENT" as const,
});

const mapTransferLedgerRow = (transfer: TransferWithAccount) => {
  const description = transfer.description;
  const isRemittance = description.toLowerCase().includes("remittance");
  const signedAmount = transfer.type === "TRANSFER_OUT" ? -Number(transfer.amount) : Number(transfer.amount);
  return {
    id: `transfer:${transfer.id}`,
    dateLabel: transfer.postedAt.toISOString(),
    dateValue: transfer.postedAt.toISOString(),
    description,
    category: isRemittance ? "Remittance" : "Transfer",
    amount: signedAmount,
    currency: transfer.account.currency,
    notes: transfer.reference ?? undefined,
    paidBy: transfer.account.name,
    kind: "TRANSFER" as const,
  };
};

function parseLedgerRowId(raw: string): { kind: "ledger" | "income" | "investment" | "transfer"; id: string } {
  if (raw.startsWith("income:")) return { kind: "income", id: raw.slice("income:".length) };
  if (raw.startsWith("investment:")) return { kind: "investment", id: raw.slice("investment:".length) };
  if (raw.startsWith("transfer:")) return { kind: "transfer", id: raw.slice("transfer:".length) };
  return { kind: "ledger", id: raw };
}

export async function GET() {
  try {
    const { active } = await requireActiveFolio();
    const [investmentCurrencyResult, statementAccountTxLookup] = await Promise.all([
      makeInvestmentCurrencyLookup(active.folioId),
      makeStatementAccountTxLookup(active.folioId),
    ]);
    const { lookup: investmentCurrencyLookup, keys: investmentKeys } = investmentCurrencyResult;
    const entries = await prisma.ledgerEntry.findMany({
      where: { folioId: active.folioId },
      orderBy: { date: "desc" },
      include: {
        expense: {
          include: {
            account: true,
          },
        },
      },
    });

    const [incomes, investments, transfers] = await Promise.all([
      prisma.income.findMany({
        where: { folioId: active.folioId },
        include: { category: true, account: true },
        orderBy: [{ receivedDate: "desc" }, { createdAt: "desc" }],
      }),
      prisma.investment.findMany({
        where: { folioId: active.folioId },
        include: { account: true },
        orderBy: [{ date: "desc" }, { createdAt: "desc" }],
      }),
      prisma.accountTransaction.findMany({
        where: { folioId: active.folioId, type: { in: ["TRANSFER_OUT", "TRANSFER_IN"] } },
        include: { account: true },
        orderBy: { postedAt: "desc" },
      }),
    ]);

    const ledgerRows = entries
      .filter((entry) => {
        if (entry.expenseId) return true;
        const key = `${entry.date.toISOString()}|${entry.description}|${entry.amount.toFixed(2)}`;
        return !investmentKeys.has(key);
      })
      .map((entry) =>
        mapLedgerEntry(entry as LedgerEntryWithRelations, investmentCurrencyLookup, statementAccountTxLookup),
      )
      .filter((row): row is NonNullable<typeof row> => Boolean(row));

    const incomeRows = incomes.map(mapIncomeLedgerRow);
    const investmentRows = investments.map(mapInvestmentLedgerRow);
    const transferRows = transfers.map(mapTransferLedgerRow);

    const merged = [...ledgerRows, ...incomeRows, ...investmentRows, ...transferRows].sort(
      (a, b) => new Date(b.dateValue).getTime() - new Date(a.dateValue).getTime(),
    );

    return NextResponse.json({ entries: merged });
  } catch (error) {
    console.error("Failed to load ledger", error);
    return handleApiError(error, "Unable to load ledger entries");
  }
}

export async function PATCH(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await ensureMetadataBootstrap(user.id, active.folioId);
    const payload = (await request.json()) as LedgerUpdatePayload;

    const rawId = typeof payload.id === "string" ? payload.id : "";
    if (!rawId) {
      return NextResponse.json({ error: "Ledger entry id is required" }, { status: 400 });
    }

    const parsedId = parseLedgerRowId(rawId);

    const nextDate =
      typeof payload.date === "string" && payload.date.trim().length
        ? new Date(payload.date)
        : undefined;
    if (nextDate && Number.isNaN(nextDate.getTime())) {
      return NextResponse.json({ error: "Invalid date" }, { status: 400 });
    }
    const nextDescription =
      typeof payload.description === "string" && payload.description.trim().length
        ? payload.description.trim()
        : undefined;
    const nextCategory =
      typeof payload.category === "string" && payload.category.trim().length
        ? payload.category.trim()
        : undefined;
    const nextAmount =
      typeof payload.amount === "number" && Number.isFinite(payload.amount) && payload.amount > 0
        ? payload.amount
        : undefined;
    const nextNotes =
      payload.notes === null || typeof payload.notes === "string"
        ? payload.notes
        : undefined;
    const entryType =
      payload.entryType === "INCOME" || payload.entryType === "INVESTMENT" || payload.entryType === "EXPENSE"
        ? payload.entryType
        : null;

    if (parsedId.kind === "income") {
      if (entryType && entryType !== "INCOME") {
        return NextResponse.json({ error: "Income rows can only be updated as income." }, { status: 400 });
      }

      const existingIncome = await prisma.income.findUnique({
        where: { id: parsedId.id },
        include: { category: true, account: true },
      });
      if (!existingIncome || existingIncome.folioId !== active.folioId) {
        return NextResponse.json({ error: "Income entry not found" }, { status: 404 });
      }

      const category = nextCategory ? await ensureIncomeCategory(user.id, active.folioId, nextCategory) : null;
      const updatedIncome = await prisma.income.update({
        where: { id: existingIncome.id },
        data: {
          receivedDate: nextDate,
          description: nextDescription,
          amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
          notes: nextNotes,
          categoryId: category ? category.id : undefined,
        },
        include: { category: true, account: true },
      });

      if (updatedIncome.id.startsWith("inc-") && updatedIncome.accountId) {
        const suffix = updatedIncome.id.slice("inc-".length);
        const accountTxId = `accttx-${suffix}`;
        await prisma.accountTransaction.updateMany({
          where: { folioId: active.folioId, id: accountTxId, accountId: updatedIncome.accountId },
          data: {
            type: "CREDIT",
            postedAt: nextDate ?? undefined,
            description: nextDescription ?? undefined,
            amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
            reference: nextNotes === undefined ? undefined : nextNotes,
          },
        });
      } else if (existingIncome.accountId) {
        await prisma.accountTransaction.updateMany({
          where: {
            folioId: active.folioId,
            accountId: existingIncome.accountId,
            type: "CREDIT",
            transferGroup: null,
            postedAt: existingIncome.receivedDate,
            amount: existingIncome.amount,
            description: existingIncome.description,
          },
          data: {
            postedAt: nextDate ?? undefined,
            description: nextDescription ?? undefined,
            amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
            reference: nextNotes === undefined ? undefined : nextNotes,
          },
        });
      }

      await recordAuditEvent({
        userId: user.id,
        folioId: active.folioId,
        action: "ledger.update.income",
        entityType: "income",
        entityId: updatedIncome.id,
        metadata: { amount: Number(updatedIncome.amount), category: updatedIncome.category?.name },
      });
      return NextResponse.json({
        entry: mapIncomeLedgerRow(updatedIncome),
        income: mapIncomeEntry(updatedIncome),
      });
    }

    if (parsedId.kind === "investment") {
      if (entryType && entryType !== "INVESTMENT") {
        return NextResponse.json({ error: "Investment rows can only be updated as investment." }, { status: 400 });
      }

      const existingInvestment = await prisma.investment.findUnique({
        where: { id: parsedId.id },
        include: { account: true },
      });
      if (!existingInvestment || existingInvestment.folioId !== active.folioId) {
        return NextResponse.json({ error: "Investment entry not found" }, { status: 404 });
      }

      const updatedInvestment = await prisma.investment.update({
        where: { id: existingInvestment.id },
        data: {
          date: nextDate,
          description: nextDescription,
          amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
          note: nextNotes,
        },
        include: { account: true },
      });

      if (updatedInvestment.accountId) {
        await prisma.accountTransaction.updateMany({
          where: {
            folioId: active.folioId,
            accountId: updatedInvestment.accountId,
            type: "DEBIT",
            transferGroup: null,
            postedAt: existingInvestment.date,
            amount: existingInvestment.amount,
            description: existingInvestment.description,
          },
          data: {
            postedAt: nextDate ?? undefined,
            description: nextDescription ?? undefined,
            amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
            reference: nextNotes === undefined ? undefined : nextNotes,
          },
        });
      }

      await prisma.ledgerEntry.deleteMany({
        where: {
          folioId: active.folioId,
          expenseId: null,
          category: "Investment",
          date: existingInvestment.date,
          description: existingInvestment.description,
          amount: existingInvestment.amount,
        },
      });

      await recordAuditEvent({
        userId: user.id,
        folioId: active.folioId,
        action: "ledger.update.investment",
        entityType: "investment",
        entityId: updatedInvestment.id,
        metadata: { amount: Number(updatedInvestment.amount), description: updatedInvestment.description },
      });
      return NextResponse.json({
        entry: mapInvestmentLedgerRow(updatedInvestment),
        investment: mapInvestment(updatedInvestment),
      });
    }

    if (parsedId.kind === "transfer") {
      return NextResponse.json({ error: "Transfer rows are read-only." }, { status: 400 });
    }

    const existing = await prisma.ledgerEntry.findUnique({
      where: { id: parsedId.id },
      include: { expense: { include: { account: true } } },
    });
    if (!existing || existing.folioId !== active.folioId) {
      return NextResponse.json({ error: "Ledger entry not found" }, { status: 404 });
    }

    if (entryType && entryType !== "EXPENSE") {
      if (!existing.expenseId || !existing.expense?.accountId || !existing.expense?.account?.currency) {
        return NextResponse.json(
          { error: "Can only convert statement-backed expense entries to income/investment." },
          { status: 400 },
        );
      }

      const effectiveDate = nextDate ?? existing.date;
      const effectiveDescription = nextDescription ?? existing.description;
      const effectiveAmount =
        nextAmount !== undefined ? nextAmount : Number(existing.amount);
      const effectiveNotes = nextNotes !== undefined ? nextNotes : existing.notes ?? null;
      const categoryName = nextCategory ?? existing.category;
      const suffix = existing.id.startsWith("leg-") ? existing.id.slice("leg-".length) : null;
      const accountTxId = suffix ? `accttx-${suffix}` : null;

      if (entryType === "INCOME") {
        const incomeCategory = await ensureIncomeCategory(user.id, active.folioId, categoryName || "Income");
        const createdIncome = await prisma.income.create({
          data: {
            userId: user.id,
            folioId: active.folioId,
            categoryId: incomeCategory.id,
            accountId: existing.expense.accountId,
            amount: new Prisma.Decimal(effectiveAmount.toFixed(2)),
            currency: existing.expense.account.currency,
            receivedDate: effectiveDate,
            description: effectiveDescription,
            notes: effectiveNotes,
            recurrence: "NONE",
          },
          include: { category: true, account: true },
        });

        await prisma.ledgerEntry.update({
          where: { id: existing.id },
          data: {
            expenseId: null,
            date: effectiveDate,
            description: effectiveDescription,
            category: incomeCategory.name,
            amount: new Prisma.Decimal(effectiveAmount.toFixed(2)),
            notes: effectiveNotes,
          },
        });

      if (accountTxId) {
        await prisma.accountTransaction.updateMany({
          where: { folioId: active.folioId, id: accountTxId, accountId: existing.expense.accountId },
          data: {
            type: "CREDIT",
            postedAt: effectiveDate,
            description: effectiveDescription,
            amount: new Prisma.Decimal(effectiveAmount.toFixed(2)),
            reference: effectiveNotes,
          },
        });
      } else {
        await prisma.accountTransaction.updateMany({
          where: {
            folioId: active.folioId,
            accountId: existing.expense.accountId,
            type: "DEBIT",
            transferGroup: null,
            postedAt: existing.expense.date,
            amount: existing.expense.amount,
            description: existing.expense.description,
          },
          data: {
            type: "CREDIT",
            postedAt: effectiveDate,
            description: effectiveDescription,
            amount: new Prisma.Decimal(effectiveAmount.toFixed(2)),
            reference: effectiveNotes,
          },
        });
      }

        await prisma.expense.delete({ where: { id: existing.expenseId } });

        const [investmentCurrencyResult, statementAccountTxLookup] = await Promise.all([
          makeInvestmentCurrencyLookup(active.folioId),
          makeStatementAccountTxLookup(active.folioId),
        ]);
        const investmentCurrencyLookup = investmentCurrencyResult.lookup;
        const refreshed = await prisma.ledgerEntry.findUnique({
          where: { id: existing.id },
          include: { expense: { include: { account: true } } },
        });
        const mapped = mapLedgerEntry(
          refreshed as LedgerEntryWithRelations,
          investmentCurrencyLookup,
          statementAccountTxLookup,
        );
        await recordAuditEvent({
          userId: user.id,
          folioId: active.folioId,
          action: "ledger.convert.to_income",
          entityType: "ledgerEntry",
          entityId: existing.id,
          metadata: { amount: effectiveAmount, category: incomeCategory.name },
        });
        return NextResponse.json({
          entry: mapped,
          deletedExpenseId: existing.expenseId,
          income: mapIncomeEntry(createdIncome),
        });
      }

      const createdInvestment = await prisma.investment.create({
        data: {
          userId: user.id,
          folioId: active.folioId,
          accountId: existing.expense.accountId,
          amount: new Prisma.Decimal(effectiveAmount.toFixed(2)),
          currency: existing.expense.account.currency,
          date: effectiveDate,
          description: effectiveDescription,
          note: effectiveNotes,
          recurrence: "NONE",
        },
        include: { account: true },
      });

      await prisma.ledgerEntry.update({
        where: { id: existing.id },
        data: {
          expenseId: null,
          date: effectiveDate,
          description: effectiveDescription,
          category: "Investment",
          amount: new Prisma.Decimal(effectiveAmount.toFixed(2)),
          notes: effectiveNotes,
        },
      });

      if (accountTxId) {
        await prisma.accountTransaction.updateMany({
          where: { folioId: active.folioId, id: accountTxId, accountId: existing.expense.accountId },
          data: {
            type: "DEBIT",
            postedAt: effectiveDate,
            description: effectiveDescription,
            amount: new Prisma.Decimal(effectiveAmount.toFixed(2)),
            reference: createdInvestment.id,
          },
        });
      } else {
        await prisma.accountTransaction.updateMany({
          where: {
            folioId: active.folioId,
            accountId: existing.expense.accountId,
            type: "DEBIT",
            transferGroup: null,
            postedAt: existing.expense.date,
            amount: existing.expense.amount,
            description: existing.expense.description,
          },
          data: {
            postedAt: effectiveDate,
            description: effectiveDescription,
            amount: new Prisma.Decimal(effectiveAmount.toFixed(2)),
            reference: effectiveNotes,
          },
        });
      }

      await prisma.expense.delete({ where: { id: existing.expenseId } });

      const [investmentCurrencyLookup, statementAccountTxLookup] = await Promise.all([
        makeInvestmentCurrencyLookup(active.folioId).then((result) => result.lookup),
        makeStatementAccountTxLookup(active.folioId),
      ]);
      const refreshed = await prisma.ledgerEntry.findUnique({
        where: { id: existing.id },
        include: { expense: { include: { account: true } } },
      });
      const mapped = mapLedgerEntry(
        refreshed as LedgerEntryWithRelations,
        investmentCurrencyLookup,
        statementAccountTxLookup,
      );
      await recordAuditEvent({
        userId: user.id,
        folioId: active.folioId,
        action: "ledger.convert.to_investment",
        entityType: "ledgerEntry",
        entityId: existing.id,
        metadata: { amount: effectiveAmount, description: effectiveDescription },
      });
      return NextResponse.json({
        entry: mapped,
        deletedExpenseId: existing.expenseId,
        investment: mapInvestment(createdInvestment),
      });
    }

    const nextExpenseCategory =
      existing.expenseId && nextCategory ? await ensureExpenseCategory(user.id, active.folioId, nextCategory) : null;

    const ledgerUpdate: Prisma.LedgerEntryUpdateInput = {
      date: nextDate,
      description: nextDescription,
      category: nextExpenseCategory ? nextExpenseCategory.name : nextCategory,
      amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
      notes: nextNotes,
    };

    const updatedExpense = existing.expenseId
      ? await prisma.expense.update({
          where: { id: existing.expenseId },
          data: {
            date: nextDate,
            description: nextDescription,
            amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
            notes: nextNotes === undefined ? undefined : nextNotes,
            categoryId: nextExpenseCategory ? nextExpenseCategory.id : undefined,
          },
          include: { category: true },
        })
      : null;

    const updatedLedger = await prisma.ledgerEntry.update({
      where: { id: existing.id },
      data: ledgerUpdate,
      include: { expense: { include: { account: true } } },
    });

    if (existing.expenseId && updatedExpense?.accountId && existing.id.startsWith("leg-")) {
      const suffix = existing.id.slice("leg-".length);
      const accountTxId = `accttx-${suffix}`;
      await prisma.accountTransaction.updateMany({
        where: { folioId: active.folioId, id: accountTxId, accountId: updatedExpense.accountId },
        data: {
          postedAt: nextDate ?? undefined,
          description: nextDescription ?? undefined,
          amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
          reference: nextNotes === undefined ? undefined : nextNotes,
        },
      });
    } else if (existing.expenseId && updatedExpense?.accountId) {
      await prisma.accountTransaction.updateMany({
        where: {
          folioId: active.folioId,
          accountId: updatedExpense.accountId,
          type: "DEBIT",
          transferGroup: null,
          postedAt: existing.expense?.date,
          amount: existing.expense?.amount,
          description: existing.expense?.description,
        },
        data: {
          postedAt: nextDate ?? undefined,
          description: nextDescription ?? undefined,
          amount: nextAmount !== undefined ? new Prisma.Decimal(nextAmount.toFixed(2)) : undefined,
          reference: nextNotes === undefined ? undefined : nextNotes,
        },
      });
    }

    const [investmentCurrencyResult, statementAccountTxLookup] = await Promise.all([
      makeInvestmentCurrencyLookup(active.folioId),
      makeStatementAccountTxLookup(active.folioId),
    ]);
    const investmentCurrencyLookup = investmentCurrencyResult.lookup;
    const mapped = mapLedgerEntry(
      updatedLedger as LedgerEntryWithRelations,
      investmentCurrencyLookup,
      statementAccountTxLookup,
    );
    await recordAuditEvent({
      userId: user.id,
      folioId: active.folioId,
      action: "ledger.update.expense",
      entityType: "ledgerEntry",
      entityId: existing.id,
      metadata: { amount: nextAmount ?? Number(existing.amount), category: ledgerUpdate.category },
    });
    return NextResponse.json({
      entry: mapped,
      expense: updatedExpense
        ? {
            id: updatedExpense.id,
            date: updatedExpense.date.toISOString(),
            description: updatedExpense.description,
            category: updatedExpense.category?.name ?? mapped?.category ?? "Miscellaneous",
            amount: Number(updatedExpense.amount),
            notes: updatedExpense.notes ?? undefined,
          }
        : null,
    });
  } catch (error) {
    console.error("Failed to update ledger entry", error);
    return handleApiError(error, "Unable to update ledger entry");
  }
}

export async function DELETE(request: Request) {
  try {
    const { active } = await requireActiveFolio();
    const payload = await request.json();
    const rawId = typeof payload.id === "string" ? payload.id : "";
    if (!rawId) {
      return NextResponse.json({ error: "Ledger entry id is required" }, { status: 400 });
    }
    const parsedId = parseLedgerRowId(rawId);

    if (parsedId.kind === "transfer") {
      return NextResponse.json({ error: "Transfer rows are read-only." }, { status: 400 });
    }

    if (parsedId.kind === "income") {
      const existingIncome = await prisma.income.findUnique({
        where: { id: parsedId.id },
        include: { account: true },
      });
      if (!existingIncome || existingIncome.folioId !== active.folioId) {
        return NextResponse.json({ error: "Income entry not found" }, { status: 404 });
      }
      if (existingIncome.id.startsWith("inc-")) {
        const suffix = existingIncome.id.slice("inc-".length);
        const accountTxId = `accttx-${suffix}`;
        await prisma.accountTransaction.deleteMany({ where: { folioId: active.folioId, id: accountTxId } });
      } else if (existingIncome.accountId) {
        await prisma.accountTransaction.deleteMany({
          where: {
            folioId: active.folioId,
            accountId: existingIncome.accountId,
            type: "CREDIT",
            transferGroup: null,
            postedAt: existingIncome.receivedDate,
            amount: existingIncome.amount,
            description: existingIncome.description,
          },
        });
      }
      await prisma.income.delete({ where: { id: existingIncome.id } });
      await recordAuditEvent({
        userId: user.id,
        folioId: active.folioId,
        action: "ledger.delete.income",
        entityType: "income",
        entityId: existingIncome.id,
        metadata: { amount: Number(existingIncome.amount), description: existingIncome.description },
      });
      return NextResponse.json({
        success: true,
        deletedEntryId: rawId,
        deletedIncomeId: existingIncome.id,
      });
    }

    if (parsedId.kind === "investment") {
      const existingInvestment = await prisma.investment.findUnique({
        where: { id: parsedId.id },
        include: { account: true },
      });
      if (!existingInvestment || existingInvestment.folioId !== active.folioId) {
        return NextResponse.json({ error: "Investment entry not found" }, { status: 404 });
      }
      if (existingInvestment.accountId) {
        await prisma.accountTransaction.deleteMany({
          where: {
            folioId: active.folioId,
            accountId: existingInvestment.accountId,
            type: "DEBIT",
            transferGroup: null,
            postedAt: existingInvestment.date,
            amount: existingInvestment.amount,
            description: existingInvestment.description,
          },
        });
      }
      await prisma.ledgerEntry.deleteMany({
        where: {
          folioId: active.folioId,
          expenseId: null,
          category: "Investment",
          date: existingInvestment.date,
          description: existingInvestment.description,
          amount: existingInvestment.amount,
        },
      });
      await prisma.investment.delete({ where: { id: existingInvestment.id } });
      await recordAuditEvent({
        userId: user.id,
        folioId: active.folioId,
        action: "ledger.delete.investment",
        entityType: "investment",
        entityId: existingInvestment.id,
        metadata: { amount: Number(existingInvestment.amount), description: existingInvestment.description },
      });
      return NextResponse.json({
        success: true,
        deletedEntryId: rawId,
        deletedInvestmentId: existingInvestment.id,
      });
    }

    const existing = await prisma.ledgerEntry.findUnique({
      where: { id: parsedId.id },
      include: { expense: { include: { account: true } } },
    });
    if (!existing || existing.folioId !== active.folioId) {
      return NextResponse.json({ error: "Ledger entry not found" }, { status: 404 });
    }

    const accountTxId = existing.id.startsWith("leg-") ? `accttx-${existing.id.slice("leg-".length)}` : null;

    await prisma.$transaction(async (tx) => {
      if (accountTxId) {
        await tx.accountTransaction.deleteMany({ where: { folioId: active.folioId, id: accountTxId } });
      } else if (existing.expenseId && existing.expense?.accountId) {
        await tx.accountTransaction.deleteMany({
          where: {
            folioId: active.folioId,
            accountId: existing.expense.accountId,
            type: "DEBIT",
            transferGroup: null,
            postedAt: existing.expense.date,
            amount: existing.expense.amount,
            description: existing.expense.description,
          },
        });
      }
      if (existing.expenseId) {
        await tx.expense.delete({ where: { id: existing.expenseId } });
      }
      await tx.ledgerEntry.delete({ where: { id: existing.id } });
    });

    await recordAuditEvent({
      userId: user.id,
      folioId: active.folioId,
      action: "ledger.delete.expense",
      entityType: "ledgerEntry",
      entityId: existing.id,
      metadata: { amount: Number(existing.amount), description: existing.description },
    });
    return NextResponse.json({
      success: true,
      deletedEntryId: rawId,
      deletedExpenseId: existing.expenseId ?? null,
    });
  } catch (error) {
    console.error("Failed to delete ledger entry", error);
    return handleApiError(error, "Unable to delete ledger entry");
  }
}
