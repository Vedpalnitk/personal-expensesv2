import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

config();

const prisma = new PrismaClient();

async function checkTableStructure() {
  try {
    console.log("=== house_settings structure ===");
    const settingsColumns = await prisma.$queryRaw<Array<{ column_name: string; data_type: string }>>`
      SELECT column_name, data_type
      FROM information_schema.columns
      WHERE table_name = 'house_settings'
      ORDER BY ordinal_position
    `;
    settingsColumns.forEach((col) => {
      console.log(`  ${col.column_name}: ${col.data_type}`);
    });

    console.log("\n=== house_category structure ===");
    const categoryColumns = await prisma.$queryRaw<Array<{ column_name: string; data_type: string }>>`
      SELECT column_name, data_type
      FROM information_schema.columns
      WHERE table_name = 'house_category'
      ORDER BY ordinal_position
    `;
    categoryColumns.forEach((col) => {
      console.log(`  ${col.column_name}: ${col.data_type}`);
    });
  } catch (error) {
    console.error("Error:", error);
  } finally {
    await prisma.$disconnect();
  }
}

checkTableStructure();
