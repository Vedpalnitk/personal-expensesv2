import { NextResponse } from "next/server";
import type { Currency } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";
import { getOrCreateUserSettings } from "@/lib/settings";
import { ensureMetadataBootstrap } from "@/lib/metadata";

const currencyOptions: Currency[] = ["INR", "USD", "EUR", "GBP", "SGD"];

export async function GET() {
  try {
    const userId = await getPrimaryUserId();
    await ensureMetadataBootstrap(userId);
    const settings = await getOrCreateUserSettings(userId);
    const categories = await prisma.transactionCategory.findMany({
      where: { userId },
      orderBy: [{ kind: "asc" }, { name: "asc" }],
    });
    return NextResponse.json({
      currencies: {
        available: currencyOptions,
        selected: {
          primary: settings.primaryCurrency,
          secondary: settings.secondaryCurrency,
        },
      },
      categories: {
        income: categories
          .filter((category) => category.kind === "INCOME")
          .map((category) => ({
            id: category.id,
            name: category.name,
            kind: category.kind,
            isSystem: category.isSystem,
            slug: category.slug,
          })),
        expense: categories
          .filter((category) => category.kind === "EXPENSE")
          .map((category) => ({
            id: category.id,
            name: category.name,
            kind: category.kind,
            isSystem: category.isSystem,
            slug: category.slug,
          })),
      },
    });
  } catch (error) {
    console.error("Failed to load metadata", error);
    return NextResponse.json({ error: "Unable to load metadata" }, { status: 500 });
  }
}

export async function POST(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    const payload = await request.json();
    const currencies = {
      primary: payload.primaryCurrency as Currency,
      secondary: payload.secondaryCurrency as Currency,
    };
    if (!currencyOptions.includes(currencies.primary) || !currencyOptions.includes(currencies.secondary)) {
      return NextResponse.json({ error: "Invalid currency selection" }, { status: 400 });
    }
    if (currencies.primary === currencies.secondary) {
      return NextResponse.json({ error: "Currencies must be distinct" }, { status: 400 });
    }

    const settings = await prisma.userSettings.upsert({
      where: { userId },
      update: {
        primaryCurrency: currencies.primary,
        secondaryCurrency: currencies.secondary,
      },
      create: {
        userId,
        primaryCurrency: currencies.primary,
        secondaryCurrency: currencies.secondary,
      },
    });

    return NextResponse.json({
      success: true,
      settings,
    });
  } catch (error) {
    console.error("Failed to update metadata", error);
    return NextResponse.json({ error: "Unable to update metadata" }, { status: 500 });
  }
}
