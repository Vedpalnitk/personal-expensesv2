"use server";

import { prisma } from "@/lib/prisma";
import { AuthError, requireUser } from "@/lib/auth";
import { getOrCreateUserSettings } from "@/lib/settings";
import type { FolioRole } from "@/generated/prisma/client";

export type ActiveFolio = {
  folioId: string;
  folioName: string;
  role: FolioRole;
};

export async function getActiveFolioForUser(userId: string): Promise<ActiveFolio> {
  const settings = await getOrCreateUserSettings(userId);
  const memberships = await prisma.folioMembership.findMany({
    where: { userId },
    include: { folio: true },
    orderBy: { createdAt: "asc" },
  });
  if (!memberships.length) {
    const user = await prisma.user.findUnique({ where: { id: userId } });
    if (!user || user.role === "ADMIN") {
      throw new AuthError("No folio membership found.", 403);
    }
    const created = await prisma.$transaction(async (tx) => {
      const folio = await tx.folio.create({
        data: { name: `${user.name ?? "Owner"}'s folio` },
      });
      await tx.folioMembership.create({
        data: {
          userId,
          folioId: folio.id,
          role: "OWNER",
        },
      });
      await tx.userSettings.update({
        where: { userId },
        data: { activeFolioId: folio.id },
      });
      return folio;
    });
    return {
      folioId: created.id,
      folioName: created.name,
      role: "OWNER",
    };
  }

  let active = settings.activeFolioId
    ? memberships.find((membership) => membership.folioId === settings.activeFolioId)
    : null;

  if (!active) {
    active =
      memberships.find((membership) => membership.role === "OWNER") ?? memberships[0];
    await prisma.userSettings.update({
      where: { userId },
      data: { activeFolioId: active.folioId },
    });
  }

  return {
    folioId: active.folioId,
    folioName: active.folio.name,
    role: active.role,
  };
}

export async function requireActiveFolio() {
  const user = await requireUser();
  const active = await getActiveFolioForUser(user.id);
  return { user, active };
}

export async function requireFolioRole(
  userId: string,
  folioId: string,
  allowed: FolioRole[],
) {
  const membership = await prisma.folioMembership.findUnique({
    where: { userId_folioId: { userId, folioId } },
  });
  if (!membership || !allowed.includes(membership.role)) {
    throw new AuthError("Forbidden", 403);
  }
  return membership;
}
