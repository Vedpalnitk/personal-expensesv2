import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { handleApiError } from "@/lib/api";
import { requireRole, requireUser } from "@/lib/auth";

export async function GET() {
  try {
    const user = await requireUser();
    requireRole(user, ["ADMIN"]);

    const [
      userRecord,
      userSettings,
      accounts,
      expenses,
      income,
      investments,
      ledger,
      goals,
      vendorPayments,
      budgets,
      categories,
      transactionCategories,
    ] = await Promise.all([
      prisma.user.findUnique({
        where: { id: user.id },
        select: { id: true, email: true, name: true, role: true, isActive: true, createdAt: true },
      }),
      prisma.userSettings.findUnique({ where: { userId: user.id } }),
      prisma.userAccount.findMany({ where: { userId: user.id } }),
      prisma.expense.findMany({ where: { userId: user.id } }),
      prisma.income.findMany({ where: { userId: user.id } }),
      prisma.investment.findMany({ where: { userId: user.id } }),
      prisma.ledgerEntry.findMany({ where: { userId: user.id } }),
      prisma.goal.findMany({ where: { userId: user.id } }),
      prisma.vendorPayment.findMany({ where: { userId: user.id } }),
      prisma.monthlyGroupBudget.findMany({ where: { userId: user.id } }),
      prisma.expenseCategory.findMany({ where: { userId: user.id } }),
      prisma.transactionCategory.findMany({ where: { userId: user.id } }),
    ]);

    const payload = {
      exportedAt: new Date().toISOString(),
      user: userRecord,
      userSettings,
      accounts,
      expenses,
      income,
      investments,
      ledger,
      goals,
      vendorPayments,
      budgets,
      categories,
      transactionCategories,
    };

    return NextResponse.json(payload, {
      headers: {
        "Content-Disposition": "attachment; filename=\"sparrow-expenses-export.json\"",
      },
    });
  } catch (error) {
    console.error("Failed to export admin data", error);
    return handleApiError(error, "Unable to export data");
  }
}
