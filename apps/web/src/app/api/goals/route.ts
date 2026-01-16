import { NextResponse } from "next/server";
import { Currency, Prisma, GoalStatus, GoalType } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio } from "@/lib/folio";
import { handleApiError } from "@/lib/api";
import { getOrCreateUserSettings } from "@/lib/settings";

const formatDate = (date?: Date | null) => {
  if (!date) return undefined;
  return date.toISOString().slice(0, 10);
};

const mapGoal = (goal: Awaited<ReturnType<typeof prisma.goal.findFirst>>) => {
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

export async function GET() {
  try {
    const { active } = await requireActiveFolio();
    const goals = await prisma.goal.findMany({
      where: { folioId: active.folioId },
      orderBy: [
        { status: "asc" }, // NOT_STARTED, IN_PROGRESS, ACHIEVED, ABANDONED
        { priority: "asc" }, // 1=High, 2=Medium, 3=Low
        { createdAt: "desc" },
      ],
    });
    return NextResponse.json({ goals: goals.map((goal) => mapGoal(goal)) });
  } catch (error) {
    console.error("Failed to load goals", error);
    return handleApiError(error, "Unable to load goals");
  }
}

export async function POST(request: Request) {
  try {
    const body = await request.json();
    if (!body.name || !body.targetAmount) {
      return NextResponse.json({ error: "Invalid payload: name and targetAmount required" }, { status: 400 });
    }
    const { user, active } = await requireActiveFolio();
    const settings = await getOrCreateUserSettings(user.id);
    const providedCurrency = typeof body.currency === "string" ? body.currency.toUpperCase() : null;
    const currency = Object.values(Currency).includes(providedCurrency as Currency)
      ? (providedCurrency as Currency)
      : settings.primaryCurrency;
    const goal = await prisma.goal.create({
      data: {
        userId: user.id,
        folioId: active.folioId,
        name: body.name,
        currency,
        description: body.description ?? null,
        type: (body.type ?? "SAVINGS") as GoalType,
        status: (body.status ?? "NOT_STARTED") as GoalStatus,
        targetAmount: new Prisma.Decimal(Number(body.targetAmount).toFixed(2)),
        currentAmount: body.currentAmount ? new Prisma.Decimal(Number(body.currentAmount).toFixed(2)) : new Prisma.Decimal(0),
        targetDate: body.targetDate ? new Date(body.targetDate) : null,
        priority: body.priority ?? 3,
        notes: body.notes ?? null,
        attachments: body.attachments ?? [],
      },
    });
    return NextResponse.json({ goal: mapGoal(goal) });
  } catch (error) {
    console.error("Failed to save goal", error);
    return handleApiError(error, "Unable to save goal");
  }
}
