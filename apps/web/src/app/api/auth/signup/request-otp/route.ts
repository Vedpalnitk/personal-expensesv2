import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { handleApiError } from "@/lib/api";
import { hashPassword } from "@/lib/auth";
import { generateOtpCode, hashOtp } from "@/lib/otp";
import { sendOtpEmail } from "@/lib/email";

const OTP_TTL_MINUTES = 10;
const isValidEmail = (value: string) => /.+@.+\..+/.test(value);

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const password = typeof body.password === "string" ? body.password : "";

    if (!email || !isValidEmail(email) || !password) {
      return NextResponse.json({ error: "Name, email, and password are required." }, { status: 400 });
    }

    const existing = await prisma.user.findUnique({ where: { email } });
    if (existing) {
      return NextResponse.json({ error: "Email already in use." }, { status: 400 });
    }

    const code = generateOtpCode();
    const expiresAt = new Date(Date.now() + OTP_TTL_MINUTES * 60 * 1000);

    await prisma.emailOtp.deleteMany({
      where: {
        email,
        purpose: "SIGNUP",
        consumedAt: null,
      },
    });

    await prisma.emailOtp.create({
      data: {
        email,
        purpose: "SIGNUP",
        codeHash: hashOtp(code),
        payload: {
          name: name || email.split("@")[0],
          passwordHash: hashPassword(password),
        },
        expiresAt,
      },
    });

    await sendOtpEmail(email, code, "signup");

    // In development, always return the code for testing in the UI.
    const isDev = process.env.NODE_ENV === "development";

    return NextResponse.json({
      ok: true,
      ...(isDev ? { devCode: code } : {}),
    });
  } catch (error) {
    console.error("Failed to request signup OTP", error);
    return handleApiError(error, "Unable to send verification code");
  }
}
