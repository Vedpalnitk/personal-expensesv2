import { config } from "dotenv";
import { PrismaClient } from "../src/generated/prisma/client";

// Load environment variables
config();

const prisma = new PrismaClient();

async function checkRecreationCategories() {
  try {
    // Get the first user
    const user = await prisma.user.findFirst();
    if (!user) {
      console.log("No user found in database");
      return;
    }

    // Get all categories
    const categories = await prisma.transactionCategory.findMany({
      where: { userId: user.id },
      orderBy: [{ slug: "asc" }],
    });

    console.log("\n=== All Categories (grouped by slug prefix) ===\n");

    const recreationCats = categories.filter(cat =>
      cat.slug.includes('recreation') ||
      cat.slug.includes('gym') ||
      cat.slug.includes('advait') ||
      cat.slug.includes('salon') ||
      cat.slug.includes('miscellaneous')
    );

    console.log("Recreation-related categories:");
    for (const cat of recreationCats) {
      console.log(`  Name: ${cat.name}`);
      console.log(`  Slug: ${cat.slug}`);
      console.log(`  ID: ${cat.id}`);
      console.log("");
    }

    console.log("\n=== Categories with 'Other' related slugs ===\n");
    const otherCats = categories.filter(cat => cat.slug.includes('other') || cat.name.toLowerCase().includes('other'));
    for (const cat of otherCats) {
      console.log(`  Name: ${cat.name}`);
      console.log(`  Slug: ${cat.slug}`);
      console.log(`  ID: ${cat.id}`);
      console.log("");
    }

  } catch (error) {
    console.error("Error:", error);
  } finally {
    await prisma.$disconnect();
  }
}

checkRecreationCategories();
