import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { AuthError, requireUser } from "@/lib/auth";
import { getOrCreateUserSettings } from "@/lib/settings";
import { getActiveFolioForUser, requireFolioRole } from "@/lib/folio";
import { handleApiError } from "@/lib/api";

export async function GET() {
  try {
    const user = await requireUser();
    const settings = await getOrCreateUserSettings(user.id);
    const memberships = await prisma.folioMembership.findMany({
      where: { userId: user.id },
      include: { folio: true },
      orderBy: { createdAt: "asc" },
    });

    return NextResponse.json({
      activeFolioId: settings.activeFolioId,
      folios: memberships.map((membership) => ({
        id: membership.folioId,
        name: membership.folio.name,
        role: membership.role,
        isActive: membership.folioId === settings.activeFolioId,
      })),
    });
  } catch (error) {
    console.error("Failed to load folios", error);
    return handleApiError(error, "Unable to load folios");
  }
}

export async function POST(request: Request) {
  try {
    const user = await requireUser();
    if (user.role === "ADMIN") {
      throw new AuthError("Admins cannot create folios.", 403);
    }
    const body = await request.json().catch(() => ({}));
    const name = typeof body.name === "string" ? body.name.trim() : "";

    const existingOwner = await prisma.folioMembership.findFirst({
      where: { userId: user.id, role: "OWNER" },
    });
    if (existingOwner) {
      return NextResponse.json({ error: "Owner already has an active folio." }, { status: 400 });
    }

    const created = await prisma.$transaction(async (tx) => {
      const folio = await tx.folio.create({
        data: { name: name || `${user.name ?? "Owner"}'s folio` },
      });
      await tx.folioMembership.create({
        data: {
          userId: user.id,
          folioId: folio.id,
          role: "OWNER",
        },
      });
      await tx.userSettings.upsert({
        where: { userId: user.id },
        update: { activeFolioId: folio.id },
        create: {
          userId: user.id,
          activeFolioId: folio.id,
          primaryCurrency: "USD",
          secondaryCurrency: null,
        },
      });
      return folio;
    });

    return NextResponse.json({
      folio: {
        id: created.id,
        name: created.name,
        role: "OWNER",
        isActive: true,
      },
    });
  } catch (error) {
    console.error("Failed to create folio", error);
    return handleApiError(error, "Unable to create folio");
  }
}

export async function PATCH(request: Request) {
  try {
    const user = await requireUser();
    const body = await request.json();
    const folioId = typeof body.folioId === "string" ? body.folioId : "";
    if (!folioId) {
      return NextResponse.json({ error: "Missing folio id." }, { status: 400 });
    }

    await requireFolioRole(user.id, folioId, ["OWNER", "MEMBER"]);
    const settings = await prisma.userSettings.upsert({
      where: { userId: user.id },
      update: { activeFolioId: folioId },
      create: {
        userId: user.id,
        activeFolioId: folioId,
        primaryCurrency: "USD",
        secondaryCurrency: null,
      },
    });
    const active = await getActiveFolioForUser(user.id);

    return NextResponse.json({ activeFolioId: settings.activeFolioId, activeFolio: active });
  } catch (error) {
    console.error("Failed to switch folio", error);
    return handleApiError(error, "Unable to switch folio");
  }
}
