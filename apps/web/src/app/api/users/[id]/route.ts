import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { handleApiError } from "@/lib/api";
import { hashPassword, requireRole, requireUser } from "@/lib/auth";

export async function PATCH(request: Request, { params }: { params: Promise<{ id: string }> }) {
  try {
    const user = await requireUser();
    requireRole(user, ["ADMIN"]);

    const { id: targetId } = await params;
    if (!targetId) {
      return NextResponse.json({ error: "Missing user id." }, { status: 400 });
    }

    const body = await request.json().catch(() => ({}));
    const update: Record<string, unknown> = {};

    if (typeof body.isActive === "boolean") {
      update.isActive = body.isActive;
    }

    if (typeof body.password === "string" && body.password.trim()) {
      update.passwordHash = hashPassword(body.password);
    }

    if (typeof body.role === "string" && body.role.toUpperCase() === "ADMIN") {
      update.role = "ADMIN";
    }

    if (!Object.keys(update).length) {
      return NextResponse.json({ error: "No changes supplied." }, { status: 400 });
    }

    const updated = await prisma.user.update({
      where: { id: targetId },
      data: update,
      select: { id: true, email: true, name: true, role: true, isActive: true, createdAt: true },
    });

    return NextResponse.json({ user: updated });
  } catch (error) {
    console.error("Failed to update user", error);
    return handleApiError(error, "Unable to update user");
  }
}
