import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { createSession, hashPassword, setSessionCookie } from "@/lib/auth";
import { handleApiError } from "@/lib/api";

const isValidEmail = (value: string) => /.+@.+\..+/.test(value);

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const password = typeof body.password === "string" ? body.password : "";

    if (!email || !isValidEmail(email) || !password) {
      return NextResponse.json({ error: "Email and password are required." }, { status: 400 });
    }

    const existingCount = await prisma.user.count();
    if (existingCount > 0) {
      return NextResponse.json({ error: "Owner already configured." }, { status: 400 });
    }

    const user = await prisma.$transaction(async (tx) => {
      const createdUser = await tx.user.create({
        data: {
          email,
          name: name || email.split("@")[0],
          passwordHash: hashPassword(password),
          role: "OWNER",
        },
      });
      const folio = await tx.folio.create({
        data: {
          name: `${createdUser.name ?? "Owner"}'s folio`,
        },
      });
      await tx.folioMembership.create({
        data: {
          userId: createdUser.id,
          folioId: folio.id,
          role: "OWNER",
        },
      });
      await tx.userSettings.create({
        data: {
          userId: createdUser.id,
          activeFolioId: folio.id,
          primaryCurrency: "INR",
          secondaryCurrency: null,
        },
      });
      return createdUser;
    });

    const session = await createSession(user.id);
    // Include token in response body for mobile clients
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
    console.error("Failed to setup owner", error);
    return handleApiError(error, "Unable to setup owner");
  }
}

export async function GET() {
  try {
    const count = await prisma.user.count();
    return NextResponse.json({ setupRequired: count === 0 });
  } catch (error) {
    console.error("Failed to check setup status", error);
    return handleApiError(error, "Unable to check setup status");
  }
}
