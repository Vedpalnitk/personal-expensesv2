import { NextResponse } from "next/server";
import { getSessionUser } from "@/lib/auth";
import { getActiveFolioForUser } from "@/lib/folio";
import { handleApiError } from "@/lib/api";
import { prisma } from "@/lib/prisma";

export async function GET() {
  try {
    const user = await getSessionUser();
    if (!user) {
      return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
    }
    let activeFolio = null;
    if (user.role !== "ADMIN") {
      activeFolio = await getActiveFolioForUser(user.id);
    } else {
      try {
        activeFolio = await getActiveFolioForUser(user.id);
      } catch {
        activeFolio = null;
      }
    }
    // Check if user needs onboarding (no accounts set up)
    let needsSetup = false;
    if (activeFolio) {
      const accountCount = await prisma.userAccount.count({
        where: { folioId: activeFolio.folioId },
      });
      needsSetup = accountCount === 0;
    }

    return NextResponse.json({
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        isAdmin: user.role === "ADMIN",
      },
      activeFolio,
      needsSetup,
    });
  } catch (error) {
    console.error("Failed to load session user", error);
    return handleApiError(error, "Unable to load session user");
  }
}
