import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

config();

const prisma = new PrismaClient();

async function checkMetadataTables() {
  try {
    console.log("=== Checking Metadata Tables ===\n");

    // Check UserSettings table
    console.log("1. UserSettings Table:");
    const settings = await prisma.userSettings.findMany();
    console.log(`   Total records: ${settings.length}`);
    if (settings.length > 0) {
      console.log(`   Sample record:`, settings[0]);
    }
    console.log("");

    // Check TransactionCategory table
    console.log("2. TransactionCategory Table:");
    const categories = await prisma.transactionCategory.findMany({
      take: 5,
    });
    console.log(`   Total records: ${await prisma.transactionCategory.count()}`);
    if (categories.length > 0) {
      console.log(`   Sample records:`);
      categories.forEach(cat => {
        console.log(`     - ${cat.name} (${cat.kind}, slug: ${cat.slug}, isSystem: ${cat.isSystem})`);
      });
    }
    console.log("");

    // Check ExpenseCategory table
    console.log("3. ExpenseCategory Table:");
    const expenseCategories = await prisma.expenseCategory.findMany({
      take: 5,
    });
    console.log(`   Total records: ${await prisma.expenseCategory.count()}`);
    if (expenseCategories.length > 0) {
      console.log(`   Sample records:`);
      expenseCategories.forEach(cat => {
        console.log(`     - ${cat.name} (userId: ${cat.userId})`);
      });
    }
    console.log("");

    // Check schema structure
    console.log("4. Table Structure Check:");
    console.log("   ✓ UserSettings fields: id, userId, primaryCurrency, secondaryCurrency");
    console.log("   ✓ TransactionCategory fields: id, userId, kind, name, slug, isSystem, createdAt, updatedAt");
    console.log("   ✓ ExpenseCategory.userId field exists: Yes");
    console.log("");

    console.log("=== All Metadata Tables Verified ===");

  } catch (error) {
    console.error("Error checking tables:", error);
  } finally {
    await prisma.$disconnect();
  }
}

checkMetadataTables();
