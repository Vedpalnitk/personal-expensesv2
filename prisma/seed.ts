import {
  PrismaClient,
  Prisma,
  ExpenseType,
  GoalStatus,
  GoalType,
  VendorPaymentStatus,
  Recurrence,
} from "../src/generated/prisma/client";
import { loadEnvConfig } from "@next/env";
import { pbkdf2Sync, randomBytes } from "crypto";
import { goalItems } from "../src/data/mock";
import { ensureMetadataBootstrap } from "../src/lib/metadata";

loadEnvConfig(process.cwd());

if (!process.env.DATABASE_URL) {
  throw new Error(
    [
      "Missing required env var: DATABASE_URL.",
      "Create .env from .env.example and set DATABASE_URL, or export it in your shell.",
    ].join(" "),
  );
}

const prisma = new PrismaClient();
const DEFAULT_SEED_PASSWORD = process.env.SEED_USER_PASSWORD ?? "123";
const PASSWORD_ITERATIONS = 120_000;

function hashPassword(password: string) {
  const salt = randomBytes(16);
  const derived = pbkdf2Sync(password, salt, PASSWORD_ITERATIONS, 64, "sha512");
  return `pbkdf2$${PASSWORD_ITERATIONS}$${salt.toString("hex")}$${derived.toString("hex")}`;
}

function isMissingTableError(error: unknown): boolean {
  if (error instanceof Prisma.PrismaClientKnownRequestError) {
    return error.code === "P2021";
  }
  if (error instanceof Error) {
    return /does not exist|relation .* does not exist|table .* does not exist/i.test(
      error.message,
    );
  }
  return false;
}

async function resetDatabase() {
  console.log("Resetting database...");

  // Delete in correct order to avoid foreign key violations
  try {
    await prisma.ledgerEntry.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  ledgerEntry table not found, skipping");
  }
  try {
    await prisma.income.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  income table not found, skipping");
  }
  try {
    await prisma.expense.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  expense table not found, skipping");
  }
  try {
    await prisma.vendorPayment.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  vendorPayment table not found, skipping");
  }
  try {
    await prisma.goal.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  goal table not found, skipping");
  }
  try {
    await prisma.expenseCategory.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  expenseCategory table not found, skipping");
  }
  try {
    await prisma.transactionCategory.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  transactionCategory table not found, skipping");
  }
  try {
    await prisma.userAccount.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  userAccount table not found, skipping");
  }
  try {
    await prisma.userSettings.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  userSettings table not found, skipping");
  }
  try {
    await prisma.user.deleteMany();
  } catch (error) {
    if (!isMissingTableError(error)) throw error;
    console.log("  user table not found, skipping");
  }

  console.log("✓ Database cleared");
}

async function seed() {
  try {
    await resetDatabase();

    // Create default user
    console.log("Creating default user...");
    const user = await prisma.user.create({
      data: {
        email: "user@example.com",
        name: "Default User",
        role: "OWNER",
        passwordHash: hashPassword(DEFAULT_SEED_PASSWORD),
      },
    });
    console.log(`✓ Created user: ${user.email}`);
    console.log(`✓ Seed password: ${DEFAULT_SEED_PASSWORD}`);

    // Create user settings
    console.log("Creating user settings...");
    await prisma.userSettings.create({
      data: {
        userId: user.id,
        primaryCurrency: "INR",
        secondaryCurrency: "USD",
      },
    });
    console.log("✓ Created user settings");

    // Bootstrap metadata (income + expense categories, accounts)
    console.log("Bootstrapping metadata categories...");
    await ensureMetadataBootstrap(user.id);
    console.log("✓ Categories ready");

    // Create expense categories
    console.log("Creating expense categories...");
    const categories = await Promise.all([
      prisma.expenseCategory.create({
        data: {
          userId: user.id,
          name: "Groceries",
          type: ExpenseType.MAINTENANCE,
          description: "Food and household supplies",
        },
      }),
      prisma.expenseCategory.create({
        data: {
          userId: user.id,
          name: "Utilities",
          type: ExpenseType.UTILITY,
          description: "Electricity, water, internet",
        },
      }),
      prisma.expenseCategory.create({
        data: {
          userId: user.id,
          name: "Repairs",
          type: ExpenseType.REPAIR,
          description: "Home maintenance and repairs",
        },
      }),
      prisma.expenseCategory.create({
        data: {
          userId: user.id,
          name: "Miscellaneous",
          type: ExpenseType.OTHER,
          description: "Other expenses",
        },
      }),
      prisma.expenseCategory.create({
        data: {
          userId: user.id,
          name: "Remittance to India",
          type: ExpenseType.OTHER,
          description: "Cross-border remittance transfers",
        },
      }),
    ]);
    console.log(`✓ Created ${categories.length} expense categories`);

    // Fetch transaction categories (income + expense) for cross-linking
    const transactionCategories = await prisma.transactionCategory.findMany({ where: { userId: user.id } });
    const incomeCategories = transactionCategories.filter((category) => category.kind === "INCOME");
    const wagesCategoryId =
      incomeCategories.find((category) => category.slug.startsWith("income-wages"))?.id ??
      incomeCategories[0]?.id;
    const bonusCategoryId =
      incomeCategories.find((category) => category.slug.startsWith("income-bonus"))?.id ??
      incomeCategories[1]?.id ??
      wagesCategoryId;
    const passiveCategoryId =
      incomeCategories.find((category) => category.slug.includes("interest"))?.id ??
      incomeCategories[2]?.id ??
      wagesCategoryId;
    if (!wagesCategoryId) {
      throw new Error("Income categories missing after metadata bootstrap");
    }

    console.log("Creating accounts...");
    const accounts = await Promise.all([
      prisma.userAccount.create({
        data: {
          userId: user.id,
          name: "HDFC Savings",
          category: "SAVINGS",
          currency: "INR",
        },
      }),
      prisma.userAccount.create({
        data: {
          userId: user.id,
          name: "Kotak Salary Edge",
          category: "SAVINGS",
          currency: "INR",
        },
      }),
      prisma.userAccount.create({
        data: {
          userId: user.id,
          name: "ICICI FD Ladder",
          category: "DEPOSIT",
          currency: "INR",
        },
      }),
    ]);
    console.log(`✓ Created ${accounts.length} accounts`);

    console.log("Creating income entries...");
    const incomes = await Promise.all([
      prisma.income.create({
        data: {
          userId: user.id,
          categoryId: wagesCategoryId,
          accountId: accounts[1]?.id ?? accounts[0]?.id,
          amount: new Prisma.Decimal(245000),
          currency: "INR",
          receivedDate: new Date("2025-01-31"),
          description: "Salary · January",
          notes: "Net of PF/ESI",
          recurrence: Recurrence.MONTHLY,
        },
      }),
      prisma.income.create({
        data: {
          userId: user.id,
          categoryId: bonusCategoryId ?? wagesCategoryId,
          accountId: accounts[1]?.id ?? accounts[0]?.id,
          amount: new Prisma.Decimal(75000),
          currency: "INR",
          receivedDate: new Date("2025-02-10"),
          description: "Performance bonus",
          notes: "Deferred payout released",
          recurrence: Recurrence.YEARLY,
        },
      }),
      prisma.income.create({
        data: {
          userId: user.id,
          categoryId: passiveCategoryId ?? wagesCategoryId,
          accountId: accounts[2]?.id ?? accounts[0]?.id,
          amount: new Prisma.Decimal(12500),
          currency: "INR",
          receivedDate: new Date("2025-02-05"),
          description: "Interest · FD ladder",
          notes: "Quarterly credit",
          recurrence: Recurrence.QUARTERLY,
        },
      }),
    ]);
    console.log(`✓ Created ${incomes.length} income entries`);

    console.log("Creating investment entries...");
    const investments = await Promise.all([
      prisma.investment.create({
        data: {
          userId: user.id,
          accountId: accounts[0]?.id ?? null,
          amount: new Prisma.Decimal(45000),
          currency: "INR",
          date: new Date("2025-01-20"),
          description: "Nifty 50 SIP",
          note: "Monthly index contribution",
          recurrence: Recurrence.MONTHLY,
        },
      }),
      prisma.investment.create({
        data: {
          userId: user.id,
          accountId: accounts[2]?.id ?? null,
          amount: new Prisma.Decimal(65000),
          currency: "INR",
          date: new Date("2025-02-18"),
          description: "Debt fund top-up",
          note: "Short-term allocation",
          recurrence: Recurrence.NONE,
        },
      }),
      prisma.investment.create({
        data: {
          userId: user.id,
          accountId: accounts[1]?.id ?? null,
          amount: new Prisma.Decimal(52000),
          currency: "INR",
          date: new Date("2025-03-18"),
          description: "Global ETF",
          note: "Quarterly allocation",
          recurrence: Recurrence.QUARTERLY,
        },
      }),
      prisma.investment.create({
        data: {
          userId: user.id,
          accountId: accounts[0]?.id ?? null,
          amount: new Prisma.Decimal(48000),
          currency: "INR",
          date: new Date("2025-04-18"),
          description: "Nifty Next 50 SIP",
          note: "Growth allocation",
          recurrence: Recurrence.MONTHLY,
        },
      }),
      prisma.investment.create({
        data: {
          userId: user.id,
          accountId: accounts[1]?.id ?? null,
          amount: new Prisma.Decimal(72000),
          currency: "INR",
          date: new Date("2025-05-18"),
          description: "Bluechip equity top-up",
          note: "Annual rebalance",
          recurrence: Recurrence.NONE,
        },
      }),
      prisma.investment.create({
        data: {
          userId: user.id,
          accountId: accounts[2]?.id ?? null,
          amount: new Prisma.Decimal(56000),
          currency: "INR",
          date: new Date("2025-06-18"),
          description: "International index",
          note: "Quarterly contribution",
          recurrence: Recurrence.QUARTERLY,
        },
      }),
    ]);
    console.log(`✓ Created ${investments.length} investment entries`);

    // Create goals from mock data
    console.log("Creating goals...");
    const goals = await Promise.all(
      goalItems.map((goal) =>
        prisma.goal.create({
          data: {
            userId: user.id,
            name: goal.name,
            description: goal.description,
            type: goal.type as GoalType,
            status: goal.status as GoalStatus,
            targetAmount: new Prisma.Decimal(goal.targetAmount),
            currentAmount: new Prisma.Decimal(goal.currentAmount),
            targetDate: goal.targetDate ? new Date(goal.targetDate) : null,
            priority: goal.priority,
            notes: goal.notes,
            attachments: goal.attachments,
          },
        })
      )
    );
    console.log(`✓ Created ${goals.length} goals`);

    // Create sample expenses
    console.log("Creating sample expenses...");
    const miscCategory = categories.find((c) => c.name === "Miscellaneous");
    const remittanceCategory = categories.find((c) => c.name === "Remittance to India");
    const expenses = await Promise.all([
      prisma.expense.create({
        data: {
          userId: user.id,
          categoryId: miscCategory?.id,
          date: new Date("2025-01-01"),
          description: "Inverter and generator service, foyer fixtures",
          amount: new Prisma.Decimal(12750),
          type: ExpenseType.MAINTENANCE,
          notes: "Imported from ledger spreadsheet",
          attachmentKeys: ["/docs/expenses-1.jpeg"],
          recurrence: Recurrence.YEARLY,
        },
      }),
      prisma.expense.create({
        data: {
          userId: user.id,
          categoryId: categories.find((c) => c.name === "Utilities")?.id,
          date: new Date("2024-12-15"),
          description: "Electricity bill - December",
          amount: new Prisma.Decimal(3250),
          type: ExpenseType.UTILITY,
          recurrence: Recurrence.MONTHLY,
        },
      }),
      prisma.expense.create({
        data: {
          userId: user.id,
          categoryId: categories.find((c) => c.name === "Groceries")?.id,
          date: new Date("2025-01-05"),
          description: "Monthly grocery shopping",
          amount: new Prisma.Decimal(8500),
          type: ExpenseType.MAINTENANCE,
          recurrence: Recurrence.MONTHLY,
        },
      }),
      prisma.expense.create({
        data: {
          userId: user.id,
          categoryId: remittanceCategory?.id ?? miscCategory?.id,
          date: new Date("2025-01-12"),
          description: "Remittance · Family support",
          amount: new Prisma.Decimal(52000),
          type: ExpenseType.OTHER,
          recurrence: Recurrence.MONTHLY,
        },
      }),
      prisma.expense.create({
        data: {
          userId: user.id,
          categoryId: remittanceCategory?.id ?? miscCategory?.id,
          date: new Date("2025-02-12"),
          description: "Remittance · Tuition transfer",
          amount: new Prisma.Decimal(68000),
          type: ExpenseType.OTHER,
          recurrence: Recurrence.MONTHLY,
        },
      }),
      prisma.expense.create({
        data: {
          userId: user.id,
          categoryId: remittanceCategory?.id ?? miscCategory?.id,
          date: new Date("2025-03-12"),
          description: "Remittance · Emergency fund",
          amount: new Prisma.Decimal(46000),
          type: ExpenseType.OTHER,
          recurrence: Recurrence.NONE,
        },
      }),
    ]);
    console.log(`✓ Created ${expenses.length} sample expenses`);

    // Create ledger entries
    console.log("Creating ledger entries...");
    await Promise.all(
      expenses.map((expense) =>
        prisma.ledgerEntry.create({
          data: {
            userId: user.id,
            expenseId: expense.id,
            date: expense.date,
            description: expense.description,
            category: miscCategory?.name || "Miscellaneous",
            amount: expense.amount,
            notes: expense.notes,
          },
        })
      )
    );
    console.log("✓ Created ledger entries");

    // Create sample vendor payments
    console.log("Creating vendor payments...");
    await Promise.all([
      prisma.vendorPayment.create({
        data: {
          userId: user.id,
          vendor: "Crystal Clean Services",
          service: "Monthly cleaning",
          amount: new Prisma.Decimal(2500),
          status: VendorPaymentStatus.PAID,
          method: "UPI",
          reference: "UPI-CCS-1125",
          invoiceDate: new Date("2025-01-01"),
          dueDate: new Date("2025-01-10"),
        },
      }),
      prisma.vendorPayment.create({
        data: {
          userId: user.id,
          vendor: "ApplianceCare AMC",
          service: "Annual maintenance contract",
          amount: new Prisma.Decimal(5000),
          status: VendorPaymentStatus.DUE,
          method: "Bank transfer",
          reference: "NEFT-AC-2231",
          invoiceDate: new Date("2025-01-15"),
          dueDate: new Date("2025-01-25"),
        },
      }),
    ]);
    console.log("✓ Created vendor payments");

    console.log("\n✅ Seed completed successfully!");
    console.log(`\n📊 Summary:`);
    console.log(`   Users: 1`);
    console.log(`   Goals: ${goals.length}`);
    console.log(`   Expenses: ${expenses.length}`);
    console.log(`   Accounts: ${accounts.length}`);
    console.log(`   Incomes: ${incomes.length}`);
    console.log(`   Investments: ${investments.length}`);
    console.log(`   Categories: ${categories.length}`);
    console.log(`   Vendor Payments: 2`);
  } catch (error) {
    console.error("❌ Seed failed:", error);
    throw error;
  } finally {
    await prisma.$disconnect();
  }
}

seed();
