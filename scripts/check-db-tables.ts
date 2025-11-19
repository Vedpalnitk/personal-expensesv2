import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

config();

const prisma = new PrismaClient();

async function checkTables() {
  try {
    const result = await prisma.$queryRaw<Array<{ tablename: string }>>`
      SELECT tablename
      FROM pg_tables
      WHERE schemaname = 'public'
      ORDER BY tablename
    `;

    console.log("=== Database Tables ===");
    result.forEach((row) => {
      console.log(`  - ${row.tablename}`);
    });

    console.log(`\nTotal: ${result.length} tables`);
  } catch (error) {
    console.error("Error:", error);
  } finally {
    await prisma.$disconnect();
  }
}

checkTables();
