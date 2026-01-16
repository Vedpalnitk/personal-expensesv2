import { NextResponse } from "next/server";
import { getSessionUser } from "@/lib/auth";
import { getActiveFolioForUser } from "@/lib/folio";
import { handleApiError } from "@/lib/api";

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
    return NextResponse.json({
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        isAdmin: user.role === "ADMIN",
      },
      activeFolio,
    });
  } catch (error) {
    console.error("Failed to load session user", error);
    return handleApiError(error, "Unable to load session user");
  }
}
