import { NextResponse } from "next/server";
import { Prisma } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";

export async function POST(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    const payload = await request.json();
    const amount = Number(payload.amount);
    const fromAccountId = typeof payload.fromAccountId === "string" ? payload.fromAccountId : "";
    const toAccountId = typeof payload.toAccountId === "string" ? payload.toAccountId : "";
    const reference = typeof payload.reference === "string" ? payload.reference : undefined;
    const description =
      typeof payload.description === "string" && payload.description.trim().length > 0
        ? payload.description.trim()
        : undefined;
    const postedAt =
      typeof payload.date === "string" && payload.date.length
        ? new Date(payload.date)
        : new Date();

    if (!fromAccountId || !toAccountId || fromAccountId === toAccountId || !Number.isFinite(amount) || amount <= 0) {
      return NextResponse.json({ error: "Invalid transfer payload" }, { status: 400 });
    }

    const [fromAccount, toAccount] = await Promise.all([
      prisma.userAccount.findFirst({ where: { id: fromAccountId, userId } }),
      prisma.userAccount.findFirst({ where: { id: toAccountId, userId } }),
    ]);
    if (!fromAccount || !toAccount) {
      return NextResponse.json({ error: "Account not found" }, { status: 404 });
    }
    if (fromAccount.currency !== toAccount.currency) {
      return NextResponse.json({ error: "Transfers require matching currencies" }, { status: 400 });
    }

    const transferGroup = crypto.randomUUID();
    const money = new Prisma.Decimal(amount.toFixed(2));
    const outgoingDescription = description ?? `Transfer to ${toAccount.name}`;
    const incomingDescription = description ?? `Transfer from ${fromAccount.name}`;

    const [outgoing, incoming] = await prisma.$transaction([
      prisma.accountTransaction.create({
        data: {
          userId,
          accountId: fromAccount.id,
          amount: money,
          type: "TRANSFER_OUT",
          description: outgoingDescription,
          reference,
          transferGroup,
          postedAt,
          cleared: false,
        },
      }),
      prisma.accountTransaction.create({
        data: {
          userId,
          accountId: toAccount.id,
          amount: money,
          type: "TRANSFER_IN",
          description: incomingDescription,
          reference,
          transferGroup,
          postedAt,
          cleared: false,
        },
      }),
    ]);

    return NextResponse.json({
      transferGroup,
      from: {
        id: outgoing.id,
        accountId: outgoing.accountId,
        amount: Number(outgoing.amount),
        type: outgoing.type,
        cleared: outgoing.cleared,
        postedAt: outgoing.postedAt.toISOString(),
      },
      to: {
        id: incoming.id,
        accountId: incoming.accountId,
        amount: Number(incoming.amount),
        type: incoming.type,
        cleared: incoming.cleared,
        postedAt: incoming.postedAt.toISOString(),
      },
    });
  } catch (error) {
    console.error("Failed to create transfer", error);
    return NextResponse.json({ error: "Unable to create transfer" }, { status: 500 });
  }
}
