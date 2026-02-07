import { NextResponse } from "next/server";
import { Prisma, Recurrence } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { buildRecurrenceSchedule } from "@/lib/recurrence";
import { handleApiError } from "@/lib/api";
import { recordAuditEvent } from "@/lib/audit";

const recurrenceOptions: Recurrence[] = ["NONE", "WEEKLY", "MONTHLY", "QUARTERLY", "YEARLY"];
const parseRecurrence = (value: unknown): Recurrence =>
  recurrenceOptions.includes(value as Recurrence) ? (value as Recurrence) : "NONE";

export async function POST(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    const payload = await request.json();
    const debitAmount = Number(payload.debitAmount);
    const creditAmount = Number(payload.creditAmount);
    const fromAccountId = typeof payload.fromAccountId === "string" ? payload.fromAccountId : "";
    const toAccountId = typeof payload.toAccountId === "string" ? payload.toAccountId : "";
    const reference = typeof payload.reference === "string" ? payload.reference : undefined;
    const recurrence = parseRecurrence(payload.recurrence);
    const recurrenceCount = Number.isFinite(Number(payload.recurrenceCount))
      ? Math.max(1, Math.floor(Number(payload.recurrenceCount)))
      : null;
    const recurrenceEndDate =
      typeof payload.recurrenceEndDate === "string" && payload.recurrenceEndDate.length
        ? new Date(payload.recurrenceEndDate)
        : null;
    const resolvedRecurrenceCount = recurrence === "NONE" ? null : recurrenceCount;
    const resolvedRecurrenceEndDate = recurrence === "NONE" ? null : recurrenceEndDate;
    const postedAt =
      typeof payload.date === "string" && payload.date.length
        ? new Date(payload.date)
        : new Date();

    if (
      !fromAccountId ||
      !toAccountId ||
      fromAccountId === toAccountId ||
      !Number.isFinite(debitAmount) ||
      !Number.isFinite(creditAmount) ||
      debitAmount <= 0 ||
      creditAmount <= 0
    ) {
      return NextResponse.json({ error: "Invalid remittance payload" }, { status: 400 });
    }

    const [fromAccount, toAccount] = await Promise.all([
      prisma.userAccount.findFirst({ where: { id: fromAccountId, folioId: active.folioId } }),
      prisma.userAccount.findFirst({ where: { id: toAccountId, folioId: active.folioId } }),
    ]);
    if (!fromAccount || !toAccount) {
      return NextResponse.json({ error: "Account not found" }, { status: 404 });
    }
    if (fromAccount.category !== "SAVINGS" || toAccount.category !== "SAVINGS") {
      return NextResponse.json({ error: "Remittances require checking accounts" }, { status: 400 });
    }
    if (fromAccount.currency === toAccount.currency) {
      return NextResponse.json({ error: "Remittances require different currencies" }, { status: 400 });
    }
    if (resolvedRecurrenceEndDate && Number.isNaN(resolvedRecurrenceEndDate.getTime())) {
      return NextResponse.json({ error: "Invalid recurrence end date" }, { status: 400 });
    }
    if (resolvedRecurrenceEndDate && resolvedRecurrenceEndDate < postedAt) {
      return NextResponse.json({ error: "Recurrence end date must be after the start date" }, { status: 400 });
    }

    const schedule = buildRecurrenceSchedule({
      startDate: postedAt,
      recurrence,
      count: resolvedRecurrenceCount,
      endDate: resolvedRecurrenceEndDate,
    });

    const outgoing = new Prisma.Decimal(debitAmount.toFixed(2));
    const incoming = new Prisma.Decimal(creditAmount.toFixed(2));
    const outgoingDescription = `Remittance to ${toAccount.name}`;
    const incomingDescription = `Remittance from ${fromAccount.name}`;

    const occurrences = await prisma.$transaction(async (tx) => {
      const results: Array<{
        transferGroup: string;
        from: { id: string; accountId: string; amount: number; type: string; postedAt: string };
        to: { id: string; accountId: string; amount: number; type: string; postedAt: string };
      }> = [];
      for (const date of schedule) {
        const transferGroup = crypto.randomUUID();
        const [debit, credit] = await Promise.all([
          tx.accountTransaction.create({
            data: {
              userId: user.id,
              folioId: active.folioId,
              accountId: fromAccount.id,
              amount: outgoing,
              type: "TRANSFER_OUT",
              description: outgoingDescription,
              reference,
              transferGroup,
              postedAt: date,
            },
          }),
          tx.accountTransaction.create({
            data: {
              userId: user.id,
              folioId: active.folioId,
              accountId: toAccount.id,
              amount: incoming,
              type: "TRANSFER_IN",
              description: incomingDescription,
              reference,
              transferGroup,
              postedAt: date,
            },
          }),
        ]);
        results.push({
          transferGroup,
          from: {
            id: debit.id,
            accountId: debit.accountId,
            amount: Number(debit.amount),
            type: debit.type,
            postedAt: debit.postedAt.toISOString(),
          },
          to: {
            id: credit.id,
            accountId: credit.accountId,
            amount: Number(credit.amount),
            type: credit.type,
            postedAt: credit.postedAt.toISOString(),
          },
        });
      }
      return results;
    });

    await recordAuditEvent({
      userId: user.id,
      folioId: active.folioId,
      action: "remittance.create",
      entityType: "accountTransaction",
      entityId: occurrences[0]?.transferGroup ?? null,
      metadata: {
        fromAccountId,
        toAccountId,
        debitAmount: Number(debitAmount.toFixed(2)),
        creditAmount: Number(creditAmount.toFixed(2)),
        recurrence,
        count: schedule.length,
      },
    });
    return NextResponse.json({
      transferGroup: occurrences[0]?.transferGroup ?? null,
      from: occurrences[0]?.from ?? null,
      to: occurrences[0]?.to ?? null,
      occurrences,
    });
  } catch (error) {
    console.error("Failed to create remittance", error);
    return handleApiError(error, "Unable to create remittance");
  }
}
