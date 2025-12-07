import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";

export async function POST(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    const payload = await request.json();
    const ids = Array.isArray(payload?.ids)
      ? payload.ids.filter((value: unknown): value is string => typeof value === "string")
      : [];
    if (!ids.length) {
      return NextResponse.json({ error: "No transaction ids provided" }, { status: 400 });
    }
    const updated = await prisma.accountTransaction.updateMany({
      where: { userId, id: { in: ids } },
      data: { cleared: true },
    });
    return NextResponse.json({ success: true, count: updated.count });
  } catch (error) {
    console.error("Failed to clear transactions", error);
    return NextResponse.json({ error: "Unable to clear transactions" }, { status: 500 });
  }
}
