import { cookies, headers } from "next/headers";
import type { NextResponse, NextRequest } from "next/server";
import { randomBytes, pbkdf2Sync, timingSafeEqual } from "crypto";
import { prisma } from "./prisma";
import type { UserRole } from "@/generated/prisma/client";

const SESSION_COOKIE = "sparrow_session";
const SESSION_TTL_DAYS = 14;
const PASSWORD_ITERATIONS = 120_000;
const PASSWORD_KEYLEN = 64;
const PASSWORD_DIGEST = "sha512";

export class AuthError extends Error {
  status: number;

  constructor(message: string, status = 401) {
    super(message);
    this.status = status;
  }
}

const base64Url = (value: Buffer) => value.toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");

export const hashPassword = (password: string) => {
  const salt = randomBytes(16);
  const derived = pbkdf2Sync(password, salt, PASSWORD_ITERATIONS, PASSWORD_KEYLEN, PASSWORD_DIGEST);
  return `pbkdf2$${PASSWORD_ITERATIONS}$${salt.toString("hex")}$${derived.toString("hex")}`;
};

export const verifyPassword = (password: string, stored: string | null) => {
  if (!stored) return false;
  const [scheme, iterRaw, saltHex, hashHex] = stored.split("$");
  if (scheme !== "pbkdf2") return false;
  const iterations = Number(iterRaw);
  if (!Number.isFinite(iterations) || iterations <= 0) return false;
  if (!saltHex || !hashHex) return false;
  const salt = Buffer.from(saltHex, "hex");
  const expected = Buffer.from(hashHex, "hex");
  if (!salt.length || !expected.length) return false;
  try {
    const derived = pbkdf2Sync(password, salt, iterations, expected.length, PASSWORD_DIGEST);
    return derived.length === expected.length && timingSafeEqual(derived, expected);
  } catch {
    return false;
  }
};

export const createSession = async (userId: string) => {
  const token = base64Url(randomBytes(32));
  const expiresAt = new Date(Date.now() + SESSION_TTL_DAYS * 24 * 60 * 60 * 1000);
  await prisma.session.create({ data: { userId, token, expiresAt } });
  return { token, expiresAt };
};

export const destroySession = async (token: string) => {
  await prisma.session.deleteMany({ where: { token } });
};

/**
 * Get session token from cookie or Authorization header
 * Supports both web (cookie) and mobile (Bearer token) authentication
 */
const getSessionToken = async (): Promise<string | null> => {
  // First, check cookie (web clients)
  const cookieStore = await cookies();
  const cookieToken = cookieStore.get(SESSION_COOKIE)?.value;
  if (cookieToken) return cookieToken;

  // Then, check Authorization header (mobile clients)
  const headerStore = await headers();
  const authHeader = headerStore.get("Authorization");
  if (authHeader?.startsWith("Bearer ")) {
    return authHeader.slice(7);
  }

  return null;
};

export const getSessionUser = async () => {
  const token = await getSessionToken();
  if (!token) return null;
  const session = await prisma.session.findUnique({ where: { token }, include: { user: true } });
  if (!session) return null;
  if (session.expiresAt < new Date()) {
    await prisma.session.delete({ where: { token } });
    return null;
  }
  if (!session.user.isActive) return null;
  return session.user;
};

export const requireUser = async () => {
  const user = await getSessionUser();
  if (!user) throw new AuthError("Unauthorized", 401);
  return user;
};

export const requireUserId = async () => {
  const user = await requireUser();
  return user.id;
};

export const requireRole = (user: { role: UserRole }, allowed: UserRole[]) => {
  if (!allowed.includes(user.role)) {
    throw new AuthError("Forbidden", 403);
  }
};

export const setSessionCookie = (response: NextResponse, token: string, expiresAt: Date) => {
  response.cookies.set({
    name: SESSION_COOKIE,
    value: token,
    httpOnly: true,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production",
    expires: expiresAt,
    path: "/",
  });
};

export const clearSessionCookie = (response: NextResponse) => {
  response.cookies.set({
    name: SESSION_COOKIE,
    value: "",
    httpOnly: true,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production",
    maxAge: 0,
    path: "/",
  });
};
