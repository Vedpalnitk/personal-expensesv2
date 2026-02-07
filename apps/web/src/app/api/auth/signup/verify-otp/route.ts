import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { handleApiError } from "@/lib/api";
import { createSession, setSessionCookie } from "@/lib/auth";
import { verifyOtp } from "@/lib/otp";

const OTP_MAX_ATTEMPTS = 5;
const isValidEmail = (value: string) => /.+@.+\..+/.test(value);

type SignupPayload = {
  name: string;
  passwordHash: string;
};

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const code = typeof body.code === "string" ? body.code.trim() : "";

    if (!email || !isValidEmail(email) || !code) {
      return NextResponse.json({ error: "Email and code are required." }, { status: 400 });
    }

    const otp = await prisma.emailOtp.findFirst({
      where: {
        email,
        purpose: "SIGNUP",
        consumedAt: null,
      },
      orderBy: { createdAt: "desc" },
    });

    if (!otp) {
      return NextResponse.json({ error: "Verification code not found." }, { status: 400 });
    }

    if (otp.expiresAt < new Date()) {
      await prisma.emailOtp.update({ where: { id: otp.id }, data: { consumedAt: new Date() } });
      return NextResponse.json({ error: "Verification code expired." }, { status: 400 });
    }

    if (otp.attempts >= OTP_MAX_ATTEMPTS) {
      return NextResponse.json({ error: "Too many attempts. Request a new code." }, { status: 429 });
    }

    if (!verifyOtp(code, otp.codeHash)) {
      await prisma.emailOtp.update({
        where: { id: otp.id },
        data: { attempts: otp.attempts + 1 },
      });
      return NextResponse.json({ error: "Invalid verification code." }, { status: 400 });
    }

    const payload = otp.payload as SignupPayload | null;
    if (!payload?.passwordHash) {
      return NextResponse.json({ error: "Signup payload missing." }, { status: 400 });
    }

    const existing = await prisma.user.findUnique({ where: { email } });
    if (existing) {
      return NextResponse.json({ error: "Email already in use." }, { status: 400 });
    }

    const user = await prisma.$transaction(async (tx) => {
      const createdUser = await tx.user.create({
        data: {
          email,
          name: payload.name || email.split("@")[0],
          passwordHash: payload.passwordHash,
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
          primaryCurrency: "USD",
          secondaryCurrency: null,
        },
      });
      await tx.emailOtp.update({
        where: { id: otp.id },
        data: { consumedAt: new Date() },
      });
      return createdUser;
    });

    const session = await createSession(user.id);
    const response = NextResponse.json({
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        role: user.role,
      },
    });
    setSessionCookie(response, session.token, session.expiresAt);
    return response;
  } catch (error) {
    console.error("Failed to verify signup OTP", error);
    return handleApiError(error, "Unable to verify code");
  }
}
