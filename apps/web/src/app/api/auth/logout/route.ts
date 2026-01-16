import { NextResponse } from "next/server";
import { cookies } from "next/headers";
import { clearSessionCookie, destroySession } from "@/lib/auth";
import { handleApiError } from "@/lib/api";

export async function POST() {
  try {
    const cookieStore = await cookies();
    const token = cookieStore.get("sparrow_session")?.value;
    if (token) {
      await destroySession(token);
    }
    const response = NextResponse.json({ success: true });
    clearSessionCookie(response);
    return response;
  } catch (error) {
    console.error("Failed to logout", error);
    return handleApiError(error, "Unable to logout");
  }
}
