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
    const amount = Number(payload.amount);
    const fromAccountId = typeof payload.fromAccountId === "string" ? payload.fromAccountId : "";
    const toAccountId = typeof payload.toAccountId === "string" ? payload.toAccountId : "";
    const reference = typeof payload.reference === "string" ? payload.reference : undefined;
    const description =
      typeof payload.description === "string" && payload.description.trim().length > 0
        ? payload.description.trim()
        : undefined;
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

    if (!fromAccountId || !toAccountId || fromAccountId === toAccountId || !Number.isFinite(amount) || amount <= 0) {
      return NextResponse.json({ error: "Invalid transfer payload" }, { status: 400 });
    }

    const [fromAccount, toAccount] = await Promise.all([
      prisma.userAccount.findFirst({ where: { id: fromAccountId, folioId: active.folioId } }),
      prisma.userAccount.findFirst({ where: { id: toAccountId, folioId: active.folioId } }),
    ]);
    if (!fromAccount || !toAccount) {
      return NextResponse.json({ error: "Account not found" }, { status: 404 });
    }
    if (fromAccount.currency !== toAccount.currency) {
      return NextResponse.json({ error: "Transfers require matching currencies" }, { status: 400 });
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

    const money = new Prisma.Decimal(amount.toFixed(2));
    const outgoingDescription = description ?? `Transfer to ${toAccount.name}`;
    const incomingDescription = description ?? `Transfer from ${fromAccount.name}`;

    const occurrences = await prisma.$transaction(async (tx) => {
      const results: Array<{
        transferGroup: string;
        from: { id: string; accountId: string; amount: number; type: string; postedAt: string };
        to: { id: string; accountId: string; amount: number; type: string; postedAt: string };
      }> = [];
      for (const date of schedule) {
        const transferGroup = crypto.randomUUID();
        const [outgoing, incoming] = await Promise.all([
          tx.accountTransaction.create({
            data: {
              userId: user.id,
              folioId: active.folioId,
              accountId: fromAccount.id,
              amount: money,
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
              amount: money,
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
            id: outgoing.id,
            accountId: outgoing.accountId,
            amount: Number(outgoing.amount),
            type: outgoing.type,
            postedAt: outgoing.postedAt.toISOString(),
          },
          to: {
            id: incoming.id,
            accountId: incoming.accountId,
            amount: Number(incoming.amount),
            type: incoming.type,
            postedAt: incoming.postedAt.toISOString(),
          },
        });
      }
      return results;
    });

    await recordAuditEvent({
      userId: user.id,
      folioId: active.folioId,
      action: "transfer.create",
      entityType: "accountTransaction",
      entityId: occurrences[0]?.transferGroup ?? null,
      metadata: {
        fromAccountId,
        toAccountId,
        amount: Number(amount.toFixed(2)),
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
    console.error("Failed to create transfer", error);
    return handleApiError(error, "Unable to create transfer");
  }
}
