import { NextResponse } from "next/server";
import type { Currency } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio, requireFolioRole } from "@/lib/folio";
import { getOrCreateUserSettings } from "@/lib/settings";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { ensureStatementData } from "@/lib/statement-seed";
import { handleApiError } from "@/lib/api";

const currencyOptions: Currency[] = ["INR", "USD", "EUR", "GBP", "SGD"];

export async function GET() {
  try {
    const { user, active } = await requireActiveFolio();
    await ensureMetadataBootstrap(user.id, active.folioId);
    await ensureStatementData(user.id, active.folioId);
    const settings = await getOrCreateUserSettings(user.id);
    const categories = await prisma.transactionCategory.findMany({
      where: { folioId: active.folioId },
      orderBy: [{ kind: "asc" }, { name: "asc" }],
    });
    const accounts = await prisma.userAccount.findMany({
      where: { folioId: active.folioId },
      orderBy: [{ category: "asc" }, { createdAt: "asc" }],
    });
    let selectedPrimary = settings.primaryCurrency;
    let selectedSecondary = settings.secondaryCurrency ?? null;
    if (!currencyOptions.includes(selectedPrimary)) {
      selectedPrimary = currencyOptions[0];
    }
    if (selectedSecondary && !currencyOptions.includes(selectedSecondary)) {
      selectedSecondary = null;
    }
    if (selectedSecondary === selectedPrimary) {
      selectedSecondary = null;
    }
    if (selectedPrimary !== settings.primaryCurrency || selectedSecondary !== settings.secondaryCurrency) {
      await prisma.userSettings.update({
        where: { userId: user.id },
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
    return handleApiError(error, "Unable to load metadata");
  }
}

export async function POST(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const userId = user.id;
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
      where: { userId: userId },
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
        where: { folioId: active.folioId },
        data: { isActive: false },
      });
      if (selectedIds.length > 0) {
        await prisma.transactionCategory.updateMany({
          where: { folioId: active.folioId, id: { in: selectedIds } },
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
    return handleApiError(error, "Unable to update metadata");
  }
}
