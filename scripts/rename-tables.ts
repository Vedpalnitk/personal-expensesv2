import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

config();

const prisma = new PrismaClient();

async function renameTables() {
  try {
    console.log("Renaming house_settings to currency_settings...");
    await prisma.$executeRaw`ALTER TABLE house_settings RENAME TO currency_settings`;
    console.log("✓ Renamed house_settings to currency_settings");

    console.log("\nRenaming house_category to transaction_category...");
    await prisma.$executeRaw`ALTER TABLE house_category RENAME TO transaction_category`;
    console.log("✓ Renamed house_category to transaction_category");

    console.log("\n✅ Migration completed successfully!");
  } catch (error) {
    console.error("❌ Migration failed:", error);
    throw error;
  } finally {
    await prisma.$disconnect();
  }
}

renameTables();
