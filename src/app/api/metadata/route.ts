import { NextResponse } from "next/server";
import type { Currency } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { getPrimaryUserId } from "@/lib/user";
import { getOrCreateUserSettings } from "@/lib/settings";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { ensureStatementData } from "@/lib/statement-seed";

const currencyOptions: Currency[] = ["INR", "USD", "EUR", "GBP", "SGD"];

export async function GET() {
  try {
    const userId = await getPrimaryUserId();
    await ensureMetadataBootstrap(userId);
    await ensureStatementData(userId);
    const settings = await getOrCreateUserSettings(userId);
    const categories = await prisma.transactionCategory.findMany({
      where: { userId },
      orderBy: [{ kind: "asc" }, { name: "asc" }],
    });
    const accounts = await prisma.userAccount.findMany({
      where: { userId },
      orderBy: [{ category: "asc" }, { createdAt: "asc" }],
    });
    const accountCurrencies = Array.from(new Set(accounts.map((account) => account.currency)));

    let selectedPrimary = settings.primaryCurrency;
    let selectedSecondary = settings.secondaryCurrency ?? null;
    if (!accountCurrencies.includes(selectedPrimary) && accountCurrencies.length > 0) {
      selectedPrimary = accountCurrencies[0];
    }
    if (!selectedSecondary && accountCurrencies.length > 1) {
      selectedSecondary = accountCurrencies.find((cur) => cur !== selectedPrimary) ?? null;
    }
    if (selectedPrimary !== settings.primaryCurrency || selectedSecondary !== settings.secondaryCurrency) {
      await prisma.userSettings.update({
        where: { userId },
        data: { primaryCurrency: selectedPrimary, secondaryCurrency: selectedSecondary },
      });
    }

    return NextResponse.json({
      currencies: {
        available: currencyOptions,
        selected: {
          primary: selectedPrimary,
          secondary: selectedSecondary,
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
            isActive: category.isActive,
          })),
        expense: categories
          .filter((category) => category.kind === "EXPENSE")
          .map((category) => ({
            id: category.id,
            name: category.name,
            kind: category.kind,
            isSystem: category.isSystem,
            slug: category.slug,
            isActive: category.isActive,
          })),
      },
      accounts: accounts.map((account) => ({
        id: account.id,
        name: account.name,
        category: account.category,
        currency: account.currency,
      })),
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
      secondary:
        typeof payload.secondaryCurrency === "string" && payload.secondaryCurrency.length > 0
          ? (payload.secondaryCurrency as Currency)
          : null,
    };
    const selectedIds = Array.isArray(payload.selectedCategoryIds)
      ? payload.selectedCategoryIds.filter((value: unknown): value is string => typeof value === "string")
      : null;
    if (!currencyOptions.includes(currencies.primary)) {
      return NextResponse.json({ error: "Invalid currency selection" }, { status: 400 });
    }
    if (currencies.secondary && !currencyOptions.includes(currencies.secondary)) {
      return NextResponse.json({ error: "Invalid currency selection" }, { status: 400 });
    }
    if (currencies.secondary && currencies.primary === currencies.secondary) {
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
    if (selectedIds) {
      await prisma.transactionCategory.updateMany({
        where: { userId },
        data: { isActive: false },
      });
      if (selectedIds.length > 0) {
        await prisma.transactionCategory.updateMany({
          where: { userId, id: { in: selectedIds } },
          data: { isActive: true },
        });
      }
    }

    return NextResponse.json({
      success: true,
      settings,
    });
  } catch (error) {
    console.error("Failed to update metadata", error);
    return NextResponse.json({ error: "Unable to update metadata" }, { status: 500 });
  }
}
