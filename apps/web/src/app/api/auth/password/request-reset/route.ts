import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { handleApiError } from "@/lib/api";
import { generateOtpCode, hashOtp } from "@/lib/otp";
import { sendOtpEmail } from "@/lib/email";

const OTP_TTL_MINUTES = 10;
const isValidEmail = (value: string) => /.+@.+\..+/.test(value);

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";

    if (!email || !isValidEmail(email)) {
      return NextResponse.json({ error: "Email is required." }, { status: 400 });
    }

    const user = await prisma.user.findUnique({ where: { email } });
    if (!user) {
      return NextResponse.json({ ok: true });
    }

    const code = generateOtpCode();
    const expiresAt = new Date(Date.now() + OTP_TTL_MINUTES * 60 * 1000);

    await prisma.emailOtp.deleteMany({
      where: {
        email,
        purpose: "PASSWORD_RESET",
        consumedAt: null,
      },
    });

    await prisma.emailOtp.create({
      data: {
        email,
        purpose: "PASSWORD_RESET",
        codeHash: hashOtp(code),
        payload: { userId: user.id },
        expiresAt,
      },
    });

    await sendOtpEmail(email, code, "password_reset");

    // In development, always return the code for testing in the UI.
    const isDev = process.env.NODE_ENV === "development";

    return NextResponse.json({
      ok: true,
      ...(isDev ? { devCode: code } : {}),
    });
  } catch (error) {
    console.error("Failed to request password reset", error);
    return handleApiError(error, "Unable to send reset code");
  }
}
