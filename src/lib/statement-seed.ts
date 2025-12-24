import crypto from "node:crypto";
import fs from "node:fs/promises";
import path from "node:path";
import {
  AccountCategory,
  AccountTransactionType,
  Currency,
  ExpenseType,
  Prisma,
} from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { createMetadataCategory, ensureMetadataBootstrap } from "@/lib/metadata";
import { getOrCreateUserSettings } from "@/lib/settings";
import { slugify } from "@/lib/slug";

type StatementTransaction = {
  date: string;
  description: string;
  amount: number;
  type: string;
  category?: string;
  reference?: string;
};

type ParsedStatement = {
  accountType?: string;
  accountNumber?: string;
  statementPeriod?: { start?: string; end?: string };
  openingBalance?: number | null;
  closingBalance?: number | null;
  transactions: StatementTransaction[];
};

type StatementFile = { fileName: string; data: ParsedStatement };

const STATEMENT_DIR = path.join(process.cwd(), "docs", "stmnt_json");

export async function ensureStatementData(userId: string) {
  const statements = await readStatements();
  if (!statements.length) return;

  const allowedAccountIds = statements.map((statement) => computeAccountId(statement));
  await purgeDemoData(userId);
  await maybePurgeNonStatementAccounts(userId, allowedAccountIds);

  await ensureMetadataBootstrap(userId);
  const settings = await getOrCreateUserSettings(userId);

  const seenCurrencies: Currency[] = [];
  const upsertedAccounts = [];
  for (const statement of statements) {
    const currency = detectCurrency(statement, settings.primaryCurrency);
    if (!seenCurrencies.includes(currency)) seenCurrencies.push(currency);
    const account = await upsertAccount(userId, statement, currency);
    upsertedAccounts.push({ account, statement, currency });
  }

  const hasStatementSeed = await prisma.accountTransaction.findFirst({
    where: { userId, accountId: { in: allowedAccountIds } },
    select: { id: true },
  });

  if (!hasStatementSeed) {
    for (const { account, statement, currency } of upsertedAccounts) {
      await persistTransactions(userId, account, currency, statement.data.transactions);
    }
  }

  await prisma.userSettings.update({
    where: { userId },
    data: {
      primaryCurrency: seenCurrencies[0] ?? settings.primaryCurrency,
      secondaryCurrency: seenCurrencies[1] ?? seenCurrencies[0] ?? settings.secondaryCurrency ?? null,
    },
  });
}

async function purgeDemoData(userId: string) {
  await Promise.all([
    prisma.accountTransaction.deleteMany({
      where: {
        userId,
        OR: [
          { id: { startsWith: "tx-demo" } },
          { accountId: { startsWith: "acct-demo" } },
        ],
      },
    }),
    prisma.expense.deleteMany({
      where: { userId, id: { startsWith: "expense-demo" } },
    }),
    prisma.income.deleteMany({
      where: { userId, id: { startsWith: "income-demo" } },
    }),
    prisma.vendorPayment.deleteMany({
      where: { userId, id: { startsWith: "vendor-demo" } },
    }),
    prisma.ledgerEntry.deleteMany({
      where: { userId, id: { startsWith: "ledger-demo" } },
    }),
    prisma.userAccount.deleteMany({
      where: { userId, id: { startsWith: "acct-demo" } },
    }),
  ]);
}

async function purgeNonStatementAccounts(userId: string, allowedAccountIds: string[]) {
  await Promise.all([
    prisma.accountTransaction.deleteMany({
      where: { userId, NOT: { accountId: { in: allowedAccountIds } } },
    }),
    prisma.expense.deleteMany({
      where: { userId, accountId: { notIn: allowedAccountIds } },
    }),
    prisma.income.deleteMany({
      where: { userId, accountId: { notIn: allowedAccountIds } },
    }),
    prisma.investment.deleteMany({
      where: { userId, accountId: { notIn: allowedAccountIds } },
    }),
    prisma.vendorPayment.deleteMany({
      where: { userId, accountId: { notIn: allowedAccountIds } },
    }),
  ]);
  await prisma.userAccount.deleteMany({
    where: { userId, id: { notIn: allowedAccountIds } },
  });
}

async function maybePurgeNonStatementAccounts(userId: string, allowedAccountIds: string[]) {
  const extras = await prisma.userAccount.findMany({
    where: { userId, id: { notIn: allowedAccountIds } },
    select: { id: true, name: true },
  });
  if (!extras.length) return;

  const knownDummyNames = new Set([
    "HDFC Savings",
    "Kotak Salary Edge",
    "ICICI FD Ladder",
    "Zerodha Investments",
    "Fidelity Brokerage",
    "Household Pool",
  ]);
  const allExtrasAreDummy = extras.every(
    (acct) => acct.id.startsWith("acct-demo") || knownDummyNames.has(acct.name),
  );
  if (!allExtrasAreDummy) return;

  await purgeNonStatementAccounts(userId, allowedAccountIds);
}

async function readStatements(): Promise<StatementFile[]> {
  try {
    const files = await fs.readdir(STATEMENT_DIR);
    const results: StatementFile[] = [];
    for (const fileName of files) {
      if (!fileName.endsWith(".json")) continue;
      try {
        const raw = await fs.readFile(path.join(STATEMENT_DIR, fileName), "utf8");
        const parsed = JSON.parse(raw) as ParsedStatement;
        if (!parsed?.transactions || !Array.isArray(parsed.transactions)) continue;
        results.push({ fileName, data: parsed });
      } catch (error) {
        console.warn(`statement-seed: failed to parse ${fileName}`, error);
      }
    }
    return results;
  } catch (error) {
    console.warn("statement-seed: unable to read statement directory", error);
    return [];
  }
}

function detectCurrency(statement: StatementFile, fallback?: Currency | null): Currency {
  const lower = statement.fileName.toLowerCase();
  if (lower.includes("chase")) return Currency.USD;
  if (lower.includes("amzn")) return Currency.USD;
  if (lower.includes("optransaction")) return Currency.INR;

  const largest = Math.max(
    ...statement.data.transactions.map((txn) => Math.abs(Number(txn.amount) || 0)),
    0,
  );
  if (largest > 50000) return Currency.INR;
  return fallback ?? Currency.INR;
}

function mapAccountCategory(accountType?: string | null): AccountCategory {
  if (!accountType) return "SAVINGS";
  const normalized = accountType.toLowerCase();
  if (normalized.includes("credit")) return "CREDIT_CARD";
  if (normalized.includes("invest")) return "INVESTMENT";
  if (normalized.includes("deposit")) return "DEPOSIT";
  return "SAVINGS";
}

function deriveAccountName(statement: StatementFile): string {
  const last4 = statement.data.accountNumber?.slice(-4);
  const suffix = last4 ? `•${last4}` : "account";
  const lower = statement.fileName.toLowerCase();
  if (lower.includes("chase-amzn")) return `Chase Amazon ${suffix}`;
  if (lower.includes("chase-cc")) return `Chase Card ${suffix}`;
  if (lower.includes("chase-chk")) return `Chase Checking ${suffix}`;
  if (lower.includes("optransaction")) return `Operating Checking ${suffix}`;
  if (statement.data.accountType) {
    const label = statement.data.accountType.replace(/_/g, " ");
    return `${titleCase(label)} ${suffix}`;
  }
  return `Statement ${suffix}`;
}

function computeAccountId(statement: StatementFile) {
  const accountCategory = mapAccountCategory(statement.data.accountType);
  return `acct-${slugify(`${statement.data.accountNumber ?? statement.fileName}-${accountCategory}`)}`;
}

async function upsertAccount(userId: string, statement: StatementFile, currency: Currency) {
  const name = deriveAccountName(statement);
  const accountCategory = mapAccountCategory(statement.data.accountType);
  const accountId = computeAccountId(statement);

  return prisma.userAccount.upsert({
    where: { id: accountId },
    update: { name, category: accountCategory, currency },
    create: { id: accountId, userId, name, category: accountCategory, currency },
  });
}

async function persistTransactions(
  userId: string,
  account: { id: string; category: AccountCategory },
  currency: Currency,
  transactions: StatementTransaction[],
) {
  for (const txn of transactions) {
    const postedAt = safeDate(txn.date);
    if (!postedAt) continue;
    const numericAmount = Math.abs(Number(txn.amount));
    if (!Number.isFinite(numericAmount) || numericAmount === 0) continue;

    const accountTxId = deterministicId("accttx", account.id, txn);
    const txType = normalizeType(txn.type);
    const amountDecimal = new Prisma.Decimal(numericAmount.toFixed(2));

    await createAccountTransaction({
      id: accountTxId,
      userId,
      accountId: account.id,
      amount: amountDecimal,
      type: txType,
      description: txn.description || "Statement transaction",
      reference: txn.reference ?? txn.category ?? undefined,
      postedAt,
      cleared: false,
    });

    const classification = classifyTransaction(txn, account.category, txType);
    if (!classification) continue;

    if (classification.kind === "INCOME") {
      const category = await ensureIncomeCategory(userId, classification.name);
      await createIncome({
        id: deterministicId("inc", account.id, txn),
        userId,
        categoryId: category.id,
        accountId: account.id,
        amount: amountDecimal,
        currency,
        receivedDate: postedAt,
        description: txn.description || classification.name,
        notes: txn.category,
      });
      continue;
    }

    const expenseCategory = await ensureExpenseCategory(userId, classification.name);
    const expense = await createExpense({
      id: deterministicId("exp", account.id, txn),
      userId,
      categoryId: expenseCategory.id,
      accountId: account.id,
      date: postedAt,
      description: txn.description || classification.name,
      amount: amountDecimal,
      notes: txn.category,
    });
    await createLedgerEntry({
      id: deterministicId("leg", account.id, txn),
      userId,
      expenseId: expense.id,
      date: postedAt,
      description: txn.description || classification.name,
      category: expenseCategory.name,
      amount: amountDecimal,
      notes: txn.category,
    });
  }
}

function normalizeType(value?: string | null): AccountTransactionType {
  const normalized = (value ?? "").toLowerCase();
  if (normalized === "credit") return "CREDIT";
  return "DEBIT";
}

function classifyTransaction(
  txn: StatementTransaction,
  accountCategory: AccountCategory,
  txType: AccountTransactionType,
): { kind: "INCOME" | "EXPENSE"; name: string } | null {
  const text = `${txn.description ?? ""} ${txn.category ?? ""}`.toLowerCase();

  // Card payments are balance-settling; skip creating income/expense entries.
  if (accountCategory === "CREDIT_CARD" && txType === "CREDIT" && text.includes("payment")) {
    return null;
  }

  if (txType === "CREDIT") {
    return { kind: "INCOME", name: deriveIncomeCategory(text, txn.category) };
  }
  return { kind: "EXPENSE", name: deriveExpenseCategory(text, txn.category) };
}

function deriveIncomeCategory(text: string, rawCategory?: string) {
  if (text.includes("payroll") || text.includes("salary")) return "Salary";
  if (text.includes("bonus")) return "Bonus";
  if (text.includes("interest")) return "Interest";
  if (text.includes("refund") || text.includes("rebate")) return "Refunds";
  if (text.includes("transfer")) return "Transfers";
  if (text.includes("deposit")) return "Deposits";
  return titleCase(rawCategory ?? "Income");
}

function deriveExpenseCategory(text: string, rawCategory?: string) {
  if (text.includes("grocery") || text.includes("walmart") || text.includes("publix")) return "Groceries";
  if (text.includes("amazon")) return "Shopping";
  if (text.includes("insurance")) return "Insurance";
  if (text.includes("loan")) return "Loan Payments";
  if (text.includes("travel") || text.includes("hotel")) return "Travel";
  if (text.includes("fuel") || text.includes("gas")) return "Transport";
  if (text.includes("dining") || text.includes("restaurant")) return "Dining";
  if (text.includes("utility") || text.includes("spectrum") || text.includes("duke")) return "Utilities";
  if (text.includes("payment")) return "Payments";
  return titleCase(rawCategory ?? "General");
}

async function createAccountTransaction(data: Parameters<typeof prisma.accountTransaction.create>[0]["data"]) {
  try {
    await prisma.accountTransaction.create({ data });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") return;
    throw error;
  }
}

async function ensureExpenseCategory(userId: string, name: string) {
  const normalizedName = name.trim() || "General";
  const existingExpense = await prisma.expenseCategory.findFirst({ where: { userId, name: normalizedName } });
  if (existingExpense) return existingExpense;

  const existingMetadata = await prisma.transactionCategory.findFirst({
    where: { userId, kind: "EXPENSE", name: normalizedName },
  });
  if (!existingMetadata) {
    await createMetadataCategory(userId, "EXPENSE", normalizedName);
  }

  return prisma.expenseCategory.create({
    data: {
      userId,
      name: normalizedName,
      description: `${normalizedName} (from statement import)`,
      type: ExpenseType.OTHER,
    },
  });
}

async function ensureIncomeCategory(userId: string, name: string) {
  const normalizedName = name.trim() || "Income";
  const existing = await prisma.transactionCategory.findFirst({
    where: { userId, kind: "INCOME", name: normalizedName },
  });
  if (existing) return existing;
  return createMetadataCategory(userId, "INCOME", normalizedName);
}

async function createIncome(data: Parameters<typeof prisma.income.create>[0]["data"]) {
  try {
    await prisma.income.create({ data });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") return;
    throw error;
  }
}

async function createExpense(data: Parameters<typeof prisma.expense.create>[0]["data"]) {
  try {
    return await prisma.expense.create({ data });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") {
      const existing = await prisma.expense.findFirst({
        where: {
          userId: data.userId,
          description: data.description,
          date: data.date,
          amount: data.amount,
        },
      });
      if (existing) return existing;
    }
    throw error;
  }
}

async function createLedgerEntry(data: Parameters<typeof prisma.ledgerEntry.create>[0]["data"]) {
  try {
    await prisma.ledgerEntry.create({ data });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") return;
    throw error;
  }
}

function safeDate(value?: string | null) {
  if (!value) return null;
  const parsed = new Date(value);
  return Number.isNaN(parsed.getTime()) ? null : parsed;
}

function deterministicId(prefix: string, accountId: string, txn: StatementTransaction) {
  const hash = crypto
    .createHash("sha256")
    .update([accountId, txn.date, txn.description, txn.amount, txn.type, txn.category].join("|"))
    .digest("hex")
    .slice(0, 18);
  return `${prefix}-${hash}`;
}

function titleCase(value: string) {
  return value
    .split(/\s+/)
    .filter(Boolean)
    .map((part) => part.charAt(0).toUpperCase() + part.slice(1).toLowerCase())
    .join(" ");
}
