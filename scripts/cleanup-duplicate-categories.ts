import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

// Load environment variables
config();

const prisma = new PrismaClient();

async function cleanupDuplicates() {
  try {
    console.log("Starting cleanup of duplicate categories...");

    const users = await prisma.user.findMany({
      select: { id: true, name: true },
    });

    for (const user of users) {
      console.log(`\nProcessing user: ${user.name || user.id}`);

      // Find all categories for this user
      const categories = await prisma.transactionCategory.findMany({
        where: { userId: user.id },
        orderBy: { createdAt: "asc" },
      });

      // Group by name and kind to find duplicates
      const nameGroups = new Map<string, typeof categories>();
      for (const category of categories) {
        const key = `${category.kind}-${category.name}`;
        if (!nameGroups.has(key)) {
          nameGroups.set(key, []);
        }
        nameGroups.get(key)!.push(category);
      }

      // Process duplicates
      for (const [key, group] of nameGroups.entries()) {
        if (group.length > 1) {
          console.log(`  Found ${group.length} duplicates for: ${key}`);

          // Keep the first one (oldest), delete the rest
          const [keep, ...remove] = group;
          console.log(`    Keeping: ${keep.name} (${keep.id})`);

          for (const duplicate of remove) {
            console.log(`    Removing: ${duplicate.name} (${duplicate.id})`);

            // Delete the duplicate
            await prisma.transactionCategory.delete({
              where: { id: duplicate.id },
            });
          }
        }
      }
    }

    console.log("\nCleanup completed successfully!");
  } catch (error) {
    console.error("Error during cleanup:", error);
    throw error;
  } finally {
    await prisma.$disconnect();
  }
}

cleanupDuplicates();
