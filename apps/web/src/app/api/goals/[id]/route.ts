import { NextResponse } from "next/server";
import { Currency, Prisma, GoalStatus, GoalType } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { handleApiError } from "@/lib/api";

const formatDate = (date?: Date | null) => {
  if (!date) return undefined;
  return date.toISOString().slice(0, 10);
};

const mapGoal = (goal: Awaited<ReturnType<typeof prisma.goal.findUnique>>) => {
  if (!goal) return null;
  return {
    id: goal.id,
    name: goal.name,
    currency: goal.currency,
    description: goal.description,
    type: goal.type,
    status: goal.status,
    targetAmount: Number(goal.targetAmount),
    currentAmount: Number(goal.currentAmount),
    targetDate: formatDate(goal.targetDate),
    startDate: formatDate(goal.startDate),
    completedDate: formatDate(goal.completedDate),
    priority: goal.priority,
    progress: Number(goal.targetAmount) > 0 ? (Number(goal.currentAmount) / Number(goal.targetAmount)) * 100 : 0,
    notes: goal.notes,
    attachments: goal.attachments ?? [],
  };
};

export async function PUT(
  request: Request,
  {
    params,
  }: {
    params: Promise<{ id: string }>;
  },
) {
  try {
    const { active } = await requireActiveFolio();
    const body = await request.json();
    const { id } = await params;
    if (!id) {
      return NextResponse.json({ error: "Missing goal id" }, { status: 400 });
    }
    const existing = await prisma.goal.findUnique({ where: { id } });
    if (!existing || existing.folioId !== active.folioId) {
      return NextResponse.json({ error: "Goal not found" }, { status: 404 });
    }

    // Determine status based on progress
    let status = (body.status ?? undefined) as GoalStatus | undefined;
    if (body.currentAmount !== undefined && body.targetAmount !== undefined) {
      const current = Number(body.currentAmount);
      const target = Number(body.targetAmount);
      if (current >= target && status !== "ACHIEVED") {
        status = "ACHIEVED";
      } else if (current > 0 && status === "NOT_STARTED") {
        status = "IN_PROGRESS";
      }
    }

    const goal = await prisma.goal.update({
      where: { id },
      data: {
        name: body.name,
        currency:
          typeof body.currency === "string" && Object.values(Currency).includes(body.currency.toUpperCase() as Currency)
            ? (body.currency.toUpperCase() as Currency)
            : undefined,
        description: body.description ?? undefined,
        type: body.type as GoalType ?? undefined,
        status: status,
        targetAmount: body.targetAmount ? new Prisma.Decimal(Number(body.targetAmount).toFixed(2)) : undefined,
        currentAmount: body.currentAmount !== undefined ? new Prisma.Decimal(Number(body.currentAmount).toFixed(2)) : undefined,
        targetDate: body.targetDate ? new Date(body.targetDate) : undefined,
        priority: body.priority ?? undefined,
        completedDate: status === "ACHIEVED" && !body.completedDate ? new Date() : body.completedDate ? new Date(body.completedDate) : undefined,
        notes: body.notes ?? undefined,
        attachments: body.attachments ?? undefined,
      },
    });
    return NextResponse.json({ goal: mapGoal(goal) });
  } catch (error) {
    console.error("Failed to update goal", error);
    return handleApiError(error, "Unable to update goal");
  }
}

export async function DELETE(
  request: Request,
  {
    params,
  }: {
    params: Promise<{ id: string }>;
  },
) {
  try {
    const { active } = await requireActiveFolio();
    const { id } = await params;
    if (!id) {
      return NextResponse.json({ error: "Missing goal id" }, { status: 400 });
    }
    const existing = await prisma.goal.findUnique({ where: { id } });
    if (!existing || existing.folioId !== active.folioId) {
      return NextResponse.json({ error: "Goal not found" }, { status: 404 });
    }
    await prisma.goal.delete({ where: { id } });
    return NextResponse.json({ success: true });
  } catch (error) {
    console.error("Failed to delete goal", error);
    return handleApiError(error, "Unable to delete goal");
  }
}
