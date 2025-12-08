import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";
import { ensureDemoData } from "@/lib/demo-data";

const mapLedgerEntry = (entry: Awaited<ReturnType<typeof prisma.ledgerEntry.findFirst>>) => {
  if (!entry) return null;
  const dateValue = entry.date;
  return {
    id: entry.id,
    dateLabel: entry.date.toISOString(),
    dateValue: dateValue.toISOString(),
    description: entry.description,
    category: entry.category,
    amount: Number(entry.amount),
    notes: entry.notes ?? undefined,
  };
};

export async function GET() {
  try {
    const userId = await getPrimaryUserId();
    await ensureDemoData(userId);
    const entries = await prisma.ledgerEntry.findMany({
      where: { userId },
      orderBy: { date: "desc" },
    });
    return NextResponse.json({ entries: entries.map((entry) => mapLedgerEntry(entry)) });
  } catch (error) {
    console.error("Failed to load ledger", error);
    return NextResponse.json({ error: "Unable to load ledger entries" }, { status: 500 });
  }
}
