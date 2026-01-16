import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { AuthError, hashPassword, requireUser } from "@/lib/auth";
import { requireActiveFolio, requireFolioRole } from "@/lib/folio";
import { handleApiError } from "@/lib/api";

const isValidEmail = (value: string) => /.+@.+\..+/.test(value);

export async function POST(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const password = typeof body.password === "string" ? body.password : "";

    if (!email || !isValidEmail(email)) {
      return NextResponse.json({ error: "Valid email is required." }, { status: 400 });
    }

    let targetUser = await prisma.user.findUnique({ where: { email } });
    if (targetUser?.role === "ADMIN") {
      throw new AuthError("Admin accounts cannot join folios.", 403);
    }

    if (!targetUser) {
      if (!password) {
        return NextResponse.json({ error: "Password required for new member." }, { status: 400 });
      }
      targetUser = await prisma.user.create({
        data: {
          email,
          name: name || email.split("@")[0],
          passwordHash: hashPassword(password),
          role: "MEMBER",
        },
      });
      await prisma.userSettings.create({
        data: {
          userId: targetUser.id,
          activeFolioId: active.folioId,
          primaryCurrency: "INR",
          secondaryCurrency: null,
        },
      });
    }

    const existingMembership = await prisma.folioMembership.findUnique({
      where: { userId_folioId: { userId: targetUser.id, folioId: active.folioId } },
    });
    if (existingMembership) {
      return NextResponse.json({ error: "User is already a member." }, { status: 400 });
    }

    const membership = await prisma.folioMembership.create({
      data: {
        userId: targetUser.id,
        folioId: active.folioId,
        role: "MEMBER",
      },
    });

    return NextResponse.json({
      member: {
        id: membership.id,
        userId: targetUser.id,
        email: targetUser.email,
        name: targetUser.name,
        role: membership.role,
      },
    });
  } catch (error) {
    console.error("Failed to add folio member", error);
    return handleApiError(error, "Unable to add member");
  }
}

export async function GET() {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER", "MEMBER"]);
    const memberships = await prisma.folioMembership.findMany({
      where: { folioId: active.folioId },
      include: { user: true },
      orderBy: { createdAt: "asc" },
    });
    return NextResponse.json({
      members: memberships.map((membership) => ({
        id: membership.id,
        userId: membership.userId,
        role: membership.role,
        email: membership.user.email,
        name: membership.user.name,
        isActive: membership.user.isActive,
        createdAt: membership.createdAt.toISOString(),
      })),
    });
  } catch (error) {
    console.error("Failed to load folio members", error);
    return handleApiError(error, "Unable to load members");
  }
}

export async function PATCH(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const body = await request.json();
    const targetUserId = typeof body.userId === "string" ? body.userId : "";
    const nextRole = body.role === "OWNER" ? "OWNER" : body.role === "MEMBER" ? "MEMBER" : null;
    if (!targetUserId || !nextRole) {
      return NextResponse.json({ error: "Invalid payload." }, { status: 400 });
    }

    const membership = await prisma.folioMembership.findUnique({
      where: { userId_folioId: { userId: targetUserId, folioId: active.folioId } },
    });
    if (!membership) {
      return NextResponse.json({ error: "Member not found." }, { status: 404 });
    }

    if (nextRole === "OWNER") {
      await prisma.folioMembership.updateMany({
        where: { folioId: active.folioId },
        data: { role: "MEMBER" },
      });
    }

    const updated = await prisma.folioMembership.update({
      where: { id: membership.id },
      data: { role: nextRole },
    });

    return NextResponse.json({ member: { id: updated.id, userId: updated.userId, role: updated.role } });
  } catch (error) {
    console.error("Failed to update member role", error);
    return handleApiError(error, "Unable to update member role");
  }
}

export async function DELETE(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const body = await request.json();
    const targetUserId = typeof body.userId === "string" ? body.userId : "";
    if (!targetUserId) {
      return NextResponse.json({ error: "Missing user id." }, { status: 400 });
    }

    const membership = await prisma.folioMembership.findUnique({
      where: { userId_folioId: { userId: targetUserId, folioId: active.folioId } },
    });
    if (!membership) {
      return NextResponse.json({ error: "Member not found." }, { status: 404 });
    }

    if (membership.role === "OWNER") {
      const otherOwners = await prisma.folioMembership.count({
        where: { folioId: active.folioId, role: "OWNER" },
      });
      if (otherOwners <= 1) {
        return NextResponse.json({ error: "Cannot remove the only owner." }, { status: 400 });
      }
    }

    await prisma.folioMembership.delete({ where: { id: membership.id } });
    return NextResponse.json({ success: true });
  } catch (error) {
    console.error("Failed to remove folio member", error);
    return handleApiError(error, "Unable to remove member");
  }
}
