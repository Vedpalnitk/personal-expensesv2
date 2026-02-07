import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { handleApiError } from "@/lib/api";
import { hashPassword } from "@/lib/auth";
import { verifyOtp } from "@/lib/otp";

const OTP_MAX_ATTEMPTS = 5;
const isValidEmail = (value: string) => /.+@.+\..+/.test(value);

type ResetPayload = {
  userId: string;
};

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const code = typeof body.code === "string" ? body.code.trim() : "";
    const password = typeof body.password === "string" ? body.password : "";

    if (!email || !isValidEmail(email) || !code || !password) {
      return NextResponse.json({ error: "Email, code, and new password are required." }, { status: 400 });
    }

    const otp = await prisma.emailOtp.findFirst({
      where: {
        email,
        purpose: "PASSWORD_RESET",
        consumedAt: null,
      },
      orderBy: { createdAt: "desc" },
    });

    if (!otp) {
      return NextResponse.json({ error: "Reset code not found." }, { status: 400 });
    }

    if (otp.expiresAt < new Date()) {
      await prisma.emailOtp.update({ where: { id: otp.id }, data: { consumedAt: new Date() } });
      return NextResponse.json({ error: "Reset code expired." }, { status: 400 });
    }

    if (otp.attempts >= OTP_MAX_ATTEMPTS) {
      return NextResponse.json({ error: "Too many attempts. Request a new code." }, { status: 429 });
    }

    if (!verifyOtp(code, otp.codeHash)) {
      await prisma.emailOtp.update({
        where: { id: otp.id },
        data: { attempts: otp.attempts + 1 },
      });
      return NextResponse.json({ error: "Invalid reset code." }, { status: 400 });
    }

    const payload = otp.payload as ResetPayload | null;
    const userId = payload?.userId;
    if (!userId) {
      return NextResponse.json({ error: "Reset payload missing." }, { status: 400 });
    }

    await prisma.$transaction(async (tx) => {
      await tx.user.update({
        where: { id: userId },
        data: { passwordHash: hashPassword(password) },
      });
      await tx.session.deleteMany({ where: { userId } });
      await tx.emailOtp.update({
        where: { id: otp.id },
        data: { consumedAt: new Date() },
      });
    });

    return NextResponse.json({ ok: true });
  } catch (error) {
    console.error("Failed to verify password reset", error);
    return handleApiError(error, "Unable to reset password");
  }
}
