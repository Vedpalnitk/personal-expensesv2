import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

config();

const prisma = new PrismaClient();

async function checkGoalStructure() {
  try {
    console.log("=== goal structure ===");
    const columns = await prisma.$queryRaw<Array<{ column_name: string; data_type: string }>>`
      SELECT column_name, data_type
      FROM information_schema.columns
      WHERE table_name = 'goal'
      ORDER BY ordinal_position
    `;
    columns.forEach((col) => {
      console.log(`  ${col.column_name}: ${col.data_type}`);
    });
  } catch (error) {
    console.error("Error:", error);
  } finally {
    await prisma.$disconnect();
  }
}

checkGoalStructure();
