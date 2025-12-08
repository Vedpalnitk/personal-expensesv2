import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

// Load environment variables
config();

const prisma = new PrismaClient();

async function resetCategories() {
  try {
    console.log("Resetting categories to match blueprint...");

    const users = await prisma.user.findMany({
      select: { id: true, name: true },
    });

    for (const user of users) {
      console.log(`\nProcessing user: ${user.name || user.id}`);

      // Delete all existing transaction categories
      const deleteResult = await prisma.transactionCategory.deleteMany({
        where: { userId: user.id },
      });
      console.log(`  Deleted ${deleteResult.count} existing transaction categories`);

      // Also delete all expense categories to reset
      const deleteExpenseResult = await prisma.expenseCategory.deleteMany({
        where: { userId: user.id },
      });
      console.log(`  Deleted ${deleteExpenseResult.count} existing expense categories`);
    }

    console.log("\nCategories reset complete!");
    console.log("Next time you load the metadata page, the bootstrap function will create the new categories from the updated blueprint.");
  } catch (error) {
    console.error("Error during reset:", error);
    throw error;
  } finally {
    await prisma.$disconnect();
  }
}

resetCategories();
