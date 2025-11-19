import {
  PrismaClient,
  Prisma,
  ExpenseType,
  GoalStatus,
  GoalType,
  VendorPaymentStatus,
} from "../src/generated/prisma/client";
import { goalItems } from "../src/data/mock";

const prisma = new PrismaClient();

async function resetDatabase() {
  console.log("Resetting database...");

  // Delete in correct order to avoid foreign key violations
  try {
    await prisma.ledgerEntry.deleteMany();
  } catch (e) {
    console.log("  ledgerEntry table not found, skipping");
  }
  try {
    await prisma.expense.deleteMany();
  } catch (e) {
    console.log("  expense table not found, skipping");
  }
  try {
    await prisma.vendorPayment.deleteMany();
  } catch (e) {
    console.log("  vendorPayment table not found, skipping");
  }
  try {
    await prisma.goal.deleteMany();
  } catch (e) {
    console.log("  goal table not found, skipping");
  }
  try {
    await prisma.expenseCategory.deleteMany();
  } catch (e) {
    console.log("  expenseCategory table not found, skipping");
  }
  try {
    await prisma.transactionCategory.deleteMany();
  } catch (e) {
    console.log("  transactionCategory table not found, skipping");
  }
  try {
    await prisma.userSettings.deleteMany();
  } catch (e) {
    console.log("  userSettings table not found, skipping");
  }
  try {
    await prisma.user.deleteMany();
  } catch (e) {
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
      },
    });
    console.log(`✓ Created user: ${user.email}`);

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
    ]);
    console.log(`✓ Created ${categories.length} expense categories`);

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
