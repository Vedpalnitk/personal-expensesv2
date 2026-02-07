import { PrismaClient } from "../apps/web/src/generated/prisma/client";

const prisma = new PrismaClient();

async function main() {
  const email = process.argv[2]?.trim().toLowerCase();
  if (!email) {
    throw new Error("Usage: tsx scripts/delete-user-transactions.ts <email>");
  }

  const user = await prisma.user.findUnique({ where: { email } });
  if (!user) {
    throw new Error(`User not found: ${email}`);
  }

  const userId = user.id;

  const ledger = await prisma.ledgerEntry.deleteMany({ where: { userId } });
  const expenses = await prisma.expense.deleteMany({ where: { userId } });
  const incomes = await prisma.income.deleteMany({ where: { userId } });
  const investments = await prisma.investment.deleteMany({ where: { userId } });
  const accountTx = await prisma.accountTransaction.deleteMany({ where: { userId } });
  const vendorPayments = await prisma.vendorPayment.deleteMany({ where: { userId } });
  const budgets = await prisma.monthlyGroupBudget.deleteMany({ where: { userId } });

  console.log("Deleted transactions for", email);
  console.log({
    ledgerEntries: ledger.count,
    expenses: expenses.count,
    incomes: incomes.count,
    investments: investments.count,
    accountTransactions: accountTx.count,
    vendorPayments: vendorPayments.count,
    monthlyBudgets: budgets.count,
  });
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
