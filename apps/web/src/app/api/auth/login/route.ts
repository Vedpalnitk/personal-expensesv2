import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { createSession, setSessionCookie, verifyPassword } from "@/lib/auth";
import { handleApiError } from "@/lib/api";

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const password = typeof body.password === "string" ? body.password : "";
    if (!email || !password) {
      return NextResponse.json({ error: "Email and password are required." }, { status: 400 });
    }

    const user = await prisma.user.findUnique({ where: { email } });
    const passwordOk = user ? verifyPassword(password, user.passwordHash) : false;
    if (!user) {
      return NextResponse.json({ error: "Invalid credentials." }, { status: 401 });
    }
    if (!user.isActive) {
      return NextResponse.json({ error: "Account disabled. Contact an admin." }, { status: 403 });
    }
    if (!passwordOk) {
      return NextResponse.json({ error: "Invalid credentials." }, { status: 401 });
    }

    const session = await createSession(user.id);
    // Include token in response body for mobile clients
    // Web clients will use the HTTP-only cookie instead
    const response = NextResponse.json({
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        role: user.role,
        avatarUrl: user.avatarUrl,
        createdAt: user.createdAt,
      },
      token: session.token, // For mobile clients
    });
    setSessionCookie(response, session.token, session.expiresAt);
    return response;
  } catch (error) {
    console.error("Failed to login", error);
    return handleApiError(error, "Unable to login");
  }
}
