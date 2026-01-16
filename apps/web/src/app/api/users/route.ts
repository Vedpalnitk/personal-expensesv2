import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { handleApiError } from "@/lib/api";
import { hashPassword, requireRole, requireUser } from "@/lib/auth";
import type { UserRole } from "@/generated/prisma/client";

const isValidEmail = (value: string) => /.+@.+\..+/.test(value);
const allowedRoles: UserRole[] = ["ADMIN"];

export async function GET() {
  try {
    const user = await requireUser();
    requireRole(user, ["ADMIN"]);

    const users = await prisma.user.findMany({
      orderBy: { createdAt: "desc" },
      select: { id: true, email: true, name: true, role: true, isActive: true, createdAt: true },
    });

    return NextResponse.json({ users });
  } catch (error) {
    console.error("Failed to load users", error);
    return handleApiError(error, "Unable to load users");
  }
}

export async function POST(request: Request) {
  try {
    const user = await requireUser();
    requireRole(user, ["ADMIN"]);

    const body = await request.json();
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const password = typeof body.password === "string" ? body.password : "";
    const requestedRole = typeof body.role === "string" ? body.role.toUpperCase() : "MEMBER";
    const role = allowedRoles.includes(requestedRole as UserRole) ? (requestedRole as UserRole) : "MEMBER";

    if (!email || !isValidEmail(email) || !password) {
      return NextResponse.json({ error: "Email and password are required." }, { status: 400 });
    }


    const existing = await prisma.user.findUnique({ where: { email } });
    if (existing) {
      return NextResponse.json({ error: "Email already in use." }, { status: 400 });
    }

    const created = await prisma.user.create({
      data: {
        email,
        name: name || email.split("@")[0],
        passwordHash: hashPassword(password),
        role,
      },
      select: { id: true, email: true, name: true, role: true, isActive: true, createdAt: true },
    });

    return NextResponse.json({ user: created });
  } catch (error) {
    console.error("Failed to create user", error);
    return handleApiError(error, "Unable to create user");
  }
}
