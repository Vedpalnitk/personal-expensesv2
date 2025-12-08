import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

// Load environment variables
config();

const prisma = new PrismaClient();

async function debugCategories() {
  try {
    const user = await prisma.user.findFirst();
    if (!user) {
      console.log("No user found in database");
      return;
    }

    const categories = await prisma.transactionCategory.findMany({
      where: { userId: user.id },
      orderBy: [{ kind: "asc" }, { name: "asc" }, { createdAt: "asc" }],
    });

    console.log("\n=== All Transaction Categories ===");
    for (const cat of categories) {
      console.log(`ID: ${cat.id}`);
      console.log(`  Name: ${cat.name}`);
      console.log(`  Slug: ${cat.slug}`);
      console.log(`  Kind: ${cat.kind}`);
      console.log(`  Created: ${cat.createdAt}`);
      console.log("");
    }

    // Group by name and kind
    const groups = new Map<string, typeof categories>();
    for (const cat of categories) {
      const key = `${cat.kind}-${cat.name}`;
      if (!groups.has(key)) {
        groups.set(key, []);
      }
      groups.get(key)!.push(cat);
    }

    console.log("\n=== Duplicates by Name ===");
    for (const [key, group] of groups.entries()) {
      if (group.length > 1) {
        console.log(`${key}: ${group.length} entries`);
        for (const cat of group) {
          console.log(`  - Slug: ${cat.slug}, ID: ${cat.id}`);
        }
      }
    }
  } catch (error) {
    console.error("Error:", error);
  } finally {
    await prisma.$disconnect();
  }
}

debugCategories();
