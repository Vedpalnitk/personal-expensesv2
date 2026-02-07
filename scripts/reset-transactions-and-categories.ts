import { PrismaClient } from "../apps/web/src/generated/prisma/client";
import categoryBlueprints from "../apps/web/src/data/category-blueprints.json";

const prisma = new PrismaClient();

type BlueprintCategory = {
  key: string;
  name: string;
  kind: "INCOME" | "EXPENSE";
  group: string;
};

async function resetTransactions() {
  await prisma.ledgerEntry.deleteMany();
  await prisma.expense.deleteMany();
  await prisma.income.deleteMany();
  await prisma.investment.deleteMany();
  await prisma.accountTransaction.deleteMany();
  await prisma.vendorPayment.deleteMany();
  await prisma.monthlyGroupBudget.deleteMany();
}

async function refreshTransactionCategories() {
  const folios = await prisma.folio.findMany({ select: { id: true } });
  const templates = categoryBlueprints as BlueprintCategory[];
  const blueprintSlugs = new Set(templates.map((template) => template.key));

  for (const folio of folios) {
    const owner = await prisma.folioMembership.findFirst({
      where: { folioId: folio.id, role: "OWNER" },
      select: { userId: true },
    });
    const fallbackMember =
      owner ??
      (await prisma.folioMembership.findFirst({
        where: { folioId: folio.id },
        select: { userId: true },
      }));

    if (!fallbackMember) continue;

    await prisma.transactionCategory.updateMany({
      where: { folioId: folio.id },
      data: { isActive: false },
    });

    await prisma.transactionCategory.deleteMany({
      where: {
        folioId: folio.id,
        slug: { notIn: Array.from(blueprintSlugs) },
      },
    });

    for (const template of templates) {
      const existing = await prisma.transactionCategory.findFirst({
        where: {
          folioId: folio.id,
          kind: template.kind,
          slug: template.key,
        },
      });

      if (existing) {
        await prisma.transactionCategory.update({
          where: { id: existing.id },
          data: {
            name: template.name,
            isActive: true,
            isSystem: true,
          },
        });
        continue;
      }

      await prisma.transactionCategory.create({
        data: {
          userId: fallbackMember.userId,
          folioId: folio.id,
          kind: template.kind,
          name: template.name,
          slug: template.key,
          isSystem: true,
          isActive: true,
        },
      });
    }
  }
}

async function main() {
  if (process.env.NODE_ENV !== "development") {
    throw new Error("Reset script is restricted to development environments.");
  }
  if (process.env.RESET_ALLOW !== "true") {
    throw new Error("Set RESET_ALLOW=true to run this script.");
  }
  console.log("Deleting transaction data...");
  await resetTransactions();
  console.log("Refreshing transaction categories...");
  await refreshTransactionCategories();
  console.log("Done.");
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
