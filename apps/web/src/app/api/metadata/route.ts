import { NextResponse } from "next/server";
import type { Currency } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio, requireFolioRole } from "@/lib/folio";
import { getOrCreateUserSettings } from "@/lib/settings";
import { ensureMetadataBootstrap } from "@/lib/metadata";
import { handleApiError } from "@/lib/api";
import { recordAuditEvent } from "@/lib/audit";

const currencyOptions: Currency[] = ["INR", "USD", "EUR", "GBP", "SGD"];

export async function GET() {
  try {
    const { user, active } = await requireActiveFolio();
    await ensureMetadataBootstrap(user.id, active.folioId);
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
      setup: {
        checklistDismissed: settings.setupChecklistDismissed,
        currencyConfirmed: settings.setupCurrencyConfirmed,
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
    const settings = await getOrCreateUserSettings(userId);
    const nextPrimary = typeof payload.primaryCurrency === "string" ? (payload.primaryCurrency as Currency) : null;
    const nextSecondary =
      typeof payload.secondaryCurrency === "string" && payload.secondaryCurrency.length > 0
        ? (payload.secondaryCurrency as Currency)
        : payload.secondaryCurrency === null
          ? null
          : null;
    const selectedIds = Array.isArray(payload.selectedCategoryIds)
      ? payload.selectedCategoryIds.filter((value: unknown): value is string => typeof value === "string")
      : null;
    if (nextPrimary && !currencyOptions.includes(nextPrimary)) {
      return NextResponse.json({ error: "Invalid currency selection" }, { status: 400 });
    }
    if (nextSecondary && !currencyOptions.includes(nextSecondary)) {
      return NextResponse.json({ error: "Invalid currency selection" }, { status: 400 });
    }
    if (nextPrimary && nextSecondary && nextPrimary === nextSecondary) {
      return NextResponse.json({ error: "Currencies must be distinct" }, { status: 400 });
    }

    const updated = await prisma.userSettings.upsert({
      where: { userId: userId },
      update: {
        ...(nextPrimary ? { primaryCurrency: nextPrimary } : {}),
        ...(payload.secondaryCurrency !== undefined ? { secondaryCurrency: nextSecondary } : {}),
        ...(typeof payload.setupChecklistDismissed === "boolean"
          ? { setupChecklistDismissed: payload.setupChecklistDismissed }
          : {}),
        ...(typeof payload.setupCurrencyConfirmed === "boolean"
          ? { setupCurrencyConfirmed: payload.setupCurrencyConfirmed }
          : {}),
      },
      create: {
        userId,
        primaryCurrency: nextPrimary ?? settings.primaryCurrency,
        secondaryCurrency: payload.secondaryCurrency !== undefined ? nextSecondary : settings.secondaryCurrency,
        setupChecklistDismissed: Boolean(payload.setupChecklistDismissed),
        setupCurrencyConfirmed: Boolean(payload.setupCurrencyConfirmed),
      },
    });
    if (nextPrimary || payload.secondaryCurrency !== undefined) {
      await recordAuditEvent({
        userId,
        folioId: active.folioId,
        action: "settings.currency.update",
        entityType: "userSettings",
        entityId: updated.id,
        metadata: { primary: updated.primaryCurrency, secondary: updated.secondaryCurrency },
      });
    }
    if (typeof payload.setupChecklistDismissed === "boolean") {
      await recordAuditEvent({
        userId,
        folioId: active.folioId,
        action: "settings.checklist.dismiss",
        entityType: "userSettings",
        entityId: updated.id,
        metadata: { dismissed: payload.setupChecklistDismissed },
      });
    }
    if (typeof payload.setupCurrencyConfirmed === "boolean") {
      await recordAuditEvent({
        userId,
        folioId: active.folioId,
        action: "settings.currency.confirm",
        entityType: "userSettings",
        entityId: updated.id,
        metadata: { confirmed: payload.setupCurrencyConfirmed },
      });
    }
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
      await recordAuditEvent({
        userId,
        folioId: active.folioId,
        action: "category.selection.update",
        entityType: "transactionCategory",
        metadata: { selectedIds },
      });
    }

    return NextResponse.json({
      success: true,
      settings: updated,
    });
  } catch (error) {
    console.error("Failed to update metadata", error);
    return handleApiError(error, "Unable to update metadata");
  }
}
