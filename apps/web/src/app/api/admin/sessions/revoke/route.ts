import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { handleApiError } from "@/lib/api";
import { requireRole, requireUser } from "@/lib/auth";

export async function POST(request: Request) {
  try {
    const user = await requireUser();
    requireRole(user, ["ADMIN"]);

    const body = await request.json().catch(() => ({}));
    const targetUserId = typeof body.userId === "string" ? body.userId : null;

    if (targetUserId) {
      await prisma.session.deleteMany({ where: { userId: targetUserId } });
      return NextResponse.json({ ok: true });
    }

    await prisma.session.deleteMany();
    return NextResponse.json({ ok: true });
  } catch (error) {
    console.error("Failed to revoke sessions", error);
    return handleApiError(error, "Unable to revoke sessions");
  }
}
