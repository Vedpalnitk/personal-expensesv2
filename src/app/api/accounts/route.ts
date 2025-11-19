import { NextResponse } from "next/server";
import type { AccountCategory, Currency } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";

const accountCategories: AccountCategory[] = ["SAVINGS", "DEPOSIT", "INVESTMENT", "CREDIT_CARD"];

const isAccountCategory = (value: unknown): value is AccountCategory =>
  typeof value === "string" && accountCategories.includes(value as AccountCategory);

const isCurrency = (value: unknown): value is Currency =>
  typeof value === "string" && ["INR", "USD", "EUR", "GBP", "SGD"].includes(value);

export async function GET() {
  try {
    const userId = await getPrimaryUserId();
    const accounts = await prisma.userAccount.findMany({
      where: { userId },
      orderBy: [{ category: "asc" }, { createdAt: "asc" }],
    });
    return NextResponse.json({ accounts });
  } catch (error) {
    console.error("Failed to load accounts", error);
    return NextResponse.json({ error: "Unable to load accounts" }, { status: 500 });
  }
}

export async function POST(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    const payload = await request.json();
    const name = typeof payload.name === "string" ? payload.name.trim() : "";
    const category = payload.category;
    const currency = payload.currency;
    if (!name) {
      return NextResponse.json({ error: "Account name is required" }, { status: 400 });
    }
    if (!isAccountCategory(category)) {
      return NextResponse.json({ error: "Invalid account category" }, { status: 400 });
    }
    if (!isCurrency(currency)) {
      return NextResponse.json({ error: "Invalid currency" }, { status: 400 });
    }
    const account = await prisma.userAccount.create({
      data: {
        userId,
        name,
        category,
        currency,
      },
    });
    return NextResponse.json({ account });
  } catch (error) {
    console.error("Failed to create account", error);
    return NextResponse.json({ error: "Unable to create account" }, { status: 500 });
  }
}

export async function PUT(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    const payload = await request.json();
    const id = typeof payload.id === "string" ? payload.id : "";
    const name = typeof payload.name === "string" ? payload.name.trim() : "";
    const currency = payload.currency;
    if (!id) {
      return NextResponse.json({ error: "Account id is required" }, { status: 400 });
    }
    if (!name && !currency) {
      return NextResponse.json({ error: "Nothing to update" }, { status: 400 });
    }
    const existing = await prisma.userAccount.findUnique({ where: { id } });
    if (!existing || existing.userId !== userId) {
      return NextResponse.json({ error: "Account not found" }, { status: 404 });
    }
    const data: { name?: string; currency?: Currency } = {};
    if (name) data.name = name;
    if (currency) {
      if (!isCurrency(currency)) {
        return NextResponse.json({ error: "Invalid currency" }, { status: 400 });
      }
      data.currency = currency;
    }
    const account = await prisma.userAccount.update({
      where: { id },
      data,
    });
    return NextResponse.json({ account });
  } catch (error) {
    console.error("Failed to update account", error);
    return NextResponse.json({ error: "Unable to update account" }, { status: 500 });
  }
}

export async function DELETE(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    const payload = await request.json();
    const id = typeof payload.id === "string" ? payload.id : "";
    if (!id) {
      return NextResponse.json({ error: "Account id is required" }, { status: 400 });
    }
    const existing = await prisma.userAccount.findUnique({ where: { id } });
    if (!existing || existing.userId !== userId) {
      return NextResponse.json({ error: "Account not found" }, { status: 404 });
    }
    await prisma.userAccount.delete({ where: { id } });
    return NextResponse.json({ success: true });
  } catch (error) {
    console.error("Failed to delete account", error);
    return NextResponse.json({ error: "Unable to delete account" }, { status: 500 });
  }
}
