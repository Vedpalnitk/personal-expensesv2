import { Prisma } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { getOrCreateUserSettings } from "@/lib/settings";
import { getActiveFolioForUser } from "@/lib/folio";

const INR_ACCOUNTS = [
  { id: "acct-demo-inr-1", name: "HDFC Savings", category: "SAVINGS" as const },
  { id: "acct-demo-inr-2", name: "ICICI FD Ladder", category: "DEPOSIT" as const },
  { id: "acct-demo-inr-3", name: "Zerodha Investments", category: "INVESTMENT" as const },
];

const USD_ACCOUNTS = [
  { id: "acct-demo-usd-1", name: "Chase Checking", category: "SAVINGS" as const },
  { id: "acct-demo-usd-2", name: "Fidelity Brokerage", category: "INVESTMENT" as const },
];

export async function ensureDemoData(userId: string) {
  const [txCount, expenseCount, incomeCount] = await Promise.all([
    prisma.accountTransaction.count({ where: { userId } }),
    prisma.expense.count({ where: { userId } }),
    prisma.income.count({ where: { userId } }),
  ]);
  if (txCount > 0 && expenseCount > 0 && incomeCount > 0) return;

  await getOrCreateUserSettings(userId);
  const { folioId } = await getActiveFolioForUser(userId);
  await ensureMetadataBootstrap(userId, folioId);

  const now = new Date();
  const lastMonth = new Date(now.getFullYear(), now.getMonth() - 1, 15);
  const thisMonth = new Date(now.getFullYear(), now.getMonth(), 5);

  await prisma.userSettings.upsert({
    where: { userId },
    update: { primaryCurrency: "INR", secondaryCurrency: "USD" },
    create: { userId, primaryCurrency: "INR", secondaryCurrency: "USD" },
  });

  await prisma.userAccount.createMany({
    data: [
      ...INR_ACCOUNTS.map((account) => ({ ...account, userId, folioId, currency: "INR" as const })),
      ...USD_ACCOUNTS.map((account) => ({ ...account, userId, folioId, currency: "USD" as const })),
    ],
    skipDuplicates: true,
  });

  const expenseCategoryMap = new Map<string, string>();
  const expenseSeeds = [
    { name: "Groceries", description: "Household groceries", type: "MAINTENANCE" as const },
    { name: "Utilities", description: "Power, water, internet", type: "UTILITY" as const },
    { name: "Subscriptions", description: "USD SaaS stack", type: "OTHER" as const },
  ];
  for (const seed of expenseSeeds) {
    const existing = await prisma.expenseCategory.findFirst({ where: { userId, name: seed.name } });
    if (existing) {
      expenseCategoryMap.set(seed.name, existing.id);
      continue;
    }
    const created = await prisma.expenseCategory.create({
      data: {
        userId,
        folioId,
        name: seed.name,
        description: seed.description,
        type: seed.type,
      },
    });
    expenseCategoryMap.set(seed.name, created.id);
  }

  const incomeCategories = await prisma.transactionCategory.findMany({
    where: { userId, kind: "INCOME", isActive: true },
    orderBy: { name: "asc" },
  });
  const wageCategory = incomeCategories.find((c) => c.slug.includes("wages")) ?? incomeCategories[0];
  const bonusCategory = incomeCategories.find((c) => c.slug.includes("bonus")) ?? wageCategory;
  const passiveCategory = incomeCategories.find((c) => c.slug.includes("interest")) ?? wageCategory;

  await prisma.income.createMany({
    data: [
      {
        id: "income-demo-inr-salary",
        userId,
        folioId,
        categoryId: wageCategory?.id ?? incomeCategories[0]?.id,
        accountId: INR_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("120000"),
        currency: "INR",
        receivedDate: thisMonth,
        description: "Salary · INR",
        recurrence: "MONTHLY",
      },
      {
        id: "income-demo-inr-bonus",
        userId,
        folioId,
        categoryId: bonusCategory?.id ?? incomeCategories[1]?.id ?? wageCategory?.id,
        accountId: INR_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("25000"),
        currency: "INR",
        receivedDate: lastMonth,
        description: "Quarterly bonus",
        recurrence: "QUARTERLY",
      },
      {
        id: "income-demo-usd-contract",
        userId,
        folioId,
        categoryId: passiveCategory?.id ?? incomeCategories[2]?.id ?? wageCategory?.id,
        accountId: USD_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("3200"),
        currency: "USD",
        receivedDate: thisMonth,
        description: "Consulting retainer",
        recurrence: "MONTHLY",
      },
    ],
    skipDuplicates: true,
  });

  await prisma.expense.createMany({
    data: [
      {
        id: "expense-demo-groceries",
        userId,
        folioId,
        categoryId: expenseCategoryMap.get("Groceries") ?? undefined,
        date: thisMonth,
        description: "Grocery restock + produce",
        amount: new Prisma.Decimal("8200"),
        type: "MAINTENANCE",
        notes: "Household run rate",
        recurrence: "MONTHLY",
        accountId: INR_ACCOUNTS[0].id,
      },
      {
        id: "expense-demo-utilities",
        userId,
        folioId,
        categoryId: expenseCategoryMap.get("Utilities") ?? undefined,
        date: lastMonth,
        description: "Power + broadband",
        amount: new Prisma.Decimal("5400"),
        type: "UTILITY",
        recurrence: "MONTHLY",
        accountId: INR_ACCOUNTS[0].id,
      },
      {
        id: "expense-demo-saas",
        userId,
        folioId,
        categoryId: expenseCategoryMap.get("Subscriptions") ?? undefined,
        date: thisMonth,
        description: "SaaS subscriptions (USD)",
        amount: new Prisma.Decimal("199"),
        type: "OTHER",
        recurrence: "MONTHLY",
        accountId: USD_ACCOUNTS[0].id,
      },
    ],
    skipDuplicates: true,
  });

  await prisma.ledgerEntry.createMany({
    data: [
      {
        id: "ledger-demo-groceries",
        userId,
        folioId,
        expenseId: "expense-demo-groceries",
        date: thisMonth,
        description: "Grocery restock + produce",
        category: "Groceries",
        amount: new Prisma.Decimal("8200"),
        notes: "Demo entry",
      },
      {
        id: "ledger-demo-utilities",
        userId,
        folioId,
        expenseId: "expense-demo-utilities",
        date: lastMonth,
        description: "Power + broadband",
        category: "Utilities",
        amount: new Prisma.Decimal("5400"),
        notes: "Demo entry",
      },
      {
        id: "ledger-demo-saas",
        userId,
        folioId,
        expenseId: "expense-demo-saas",
        date: thisMonth,
        description: "SaaS subscriptions (USD)",
        category: "Subscriptions",
        amount: new Prisma.Decimal("199"),
        notes: "Demo entry",
      },
    ],
    skipDuplicates: true,
  });

  await prisma.vendorPayment.createMany({
    data: [
      {
        id: "vendor-demo-1",
        userId,
        folioId,
        vendor: "Crystal Clean Services",
        service: "Monthly cleaning",
        amount: new Prisma.Decimal("2500"),
        status: "PAID",
        method: "UPI",
        reference: "UPI-CCS-1125",
        invoiceDate: thisMonth,
        dueDate: thisMonth,
        accountId: INR_ACCOUNTS[0].id,
      },
      {
        id: "vendor-demo-2",
        userId,
        folioId,
        vendor: "SaaS Suite",
        service: "Team tools",
        amount: new Prisma.Decimal("180"),
        status: "DUE",
        method: "Card",
        reference: "CARD-SUB-2025",
        invoiceDate: thisMonth,
        dueDate: new Date(thisMonth.getFullYear(), thisMonth.getMonth(), thisMonth.getDate() + 7),
        accountId: USD_ACCOUNTS[0].id,
      },
    ],
    skipDuplicates: true,
  });

  const transferGroup = "demo-transfer-1";
  await prisma.accountTransaction.createMany({
    data: [
      {
        id: "tx-demo-inr-salary",
        userId,
        folioId,
        accountId: INR_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("120000"),
        type: "CREDIT",
        description: "Salary · INR",
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-inr-groceries",
        userId,
        folioId,
        accountId: INR_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("8200"),
        type: "DEBIT",
        description: "Grocery restock + produce",
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-inr-utilities",
        userId,
        folioId,
        accountId: INR_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("5400"),
        type: "DEBIT",
        description: "Power + broadband",
        postedAt: lastMonth,
      },
      {
        id: "tx-demo-inr-transfer-out",
        userId,
        folioId,
        accountId: INR_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("20000"),
        type: "TRANSFER_OUT",
        description: "Move to FD ladder",
        reference: "FD-2025-01",
        transferGroup,
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-inr-transfer-in",
        userId,
        folioId,
        accountId: INR_ACCOUNTS[1].id,
        amount: new Prisma.Decimal("20000"),
        type: "TRANSFER_IN",
        description: "Move to FD ladder",
        reference: "FD-2025-01",
        transferGroup,
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-usd-income",
        userId,
        folioId,
        accountId: USD_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("3200"),
        type: "CREDIT",
        description: "Consulting retainer",
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-usd-saas",
        userId,
        folioId,
        accountId: USD_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("199"),
        type: "DEBIT",
        description: "SaaS subscriptions (USD)",
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-inr-invest-transfer-out",
        userId,
        folioId,
        accountId: INR_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("30000"),
        type: "TRANSFER_OUT",
        description: "Move to Zerodha",
        reference: "INV-INR-1",
        transferGroup: "demo-inr-invest-1",
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-inr-invest-transfer-in",
        userId,
        folioId,
        accountId: INR_ACCOUNTS[2].id,
        amount: new Prisma.Decimal("30000"),
        type: "TRANSFER_IN",
        description: "Move to Zerodha",
        reference: "INV-INR-1",
        transferGroup: "demo-inr-invest-1",
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-usd-invest-transfer-out",
        userId,
        folioId,
        accountId: USD_ACCOUNTS[0].id,
        amount: new Prisma.Decimal("1200"),
        type: "TRANSFER_OUT",
        description: "Brokerage sweep",
        reference: "INV-USD-1",
        transferGroup: "demo-usd-invest-1",
        postedAt: thisMonth,
      },
      {
        id: "tx-demo-usd-invest-transfer-in",
        userId,
        folioId,
        accountId: USD_ACCOUNTS[1].id,
        amount: new Prisma.Decimal("1200"),
        type: "TRANSFER_IN",
        description: "Brokerage sweep",
        reference: "INV-USD-1",
        transferGroup: "demo-usd-invest-1",
        postedAt: thisMonth,
      },
    ],
    skipDuplicates: true,
  });
}
