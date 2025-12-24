import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";
import type { AccountTransactionType } from "@/generated/prisma/client";
import { ensureStatementData } from "@/lib/statement-seed";

const debitTypes: AccountTransactionType[] = ["DEBIT", "TRANSFER_OUT"];

export async function GET() {
  try {
    const userId = await getPrimaryUserId();
    await ensureStatementData(userId);

    const [accounts, transactions] = await Promise.all([
      prisma.userAccount.findMany({
        where: { userId },
        orderBy: [{ category: "asc" }, { createdAt: "asc" }],
      }),
      prisma.accountTransaction.findMany({
        where: { userId },
        orderBy: [{ postedAt: "desc" }, { createdAt: "desc" }],
        select: {
          accountId: true,
          amount: true,
          type: true,
          cleared: true,
          description: true,
          reference: true,
          postedAt: true,
          id: true,
        },
      }),
    ]);

    const balanceByAccount = new Map<
      string,
      { total: number; cleared: number }
    >();
    const adjust = (accountId: string, amount: number, cleared: boolean) => {
      const entry = balanceByAccount.get(accountId) ?? { total: 0, cleared: 0 };
      entry.total += amount;
      if (cleared) entry.cleared += amount;
      balanceByAccount.set(accountId, entry);
    };

    transactions.forEach((tx) => {
      const raw = Number(tx.amount);
      const signed = debitTypes.includes(tx.type) ? raw * -1 : raw;
      adjust(tx.accountId, signed, tx.cleared);
    });

    return NextResponse.json({
      accounts: accounts.map((account) => {
        const agg = balanceByAccount.get(account.id) ?? { total: 0, cleared: 0 };
        const pending = agg.total - agg.cleared;
        return {
          id: account.id,
          name: account.name,
          category: account.category,
          currency: account.currency,
          balance: {
            available: agg.total,
            cleared: agg.cleared,
            pending,
          },
          recent: transactions
            .filter((tx) => tx.accountId === account.id)
            .slice(0, 5)
            .map((tx) => ({
              id: tx.id,
              amount: Number(tx.amount) * (debitTypes.includes(tx.type) ? -1 : 1),
              type: tx.type,
              description: tx.description,
              reference: tx.reference,
              cleared: tx.cleared,
              postedAt: tx.postedAt.toISOString(),
            })),
        };
      }),
    });
  } catch (error) {
    console.error("Failed to load accounts", error);
    return NextResponse.json({ error: "Unable to load accounts" }, { status: 500 });
  }
}
