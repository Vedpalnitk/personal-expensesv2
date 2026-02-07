import { NextResponse } from "next/server";
import { CategoryKind } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio, requireFolioRole } from "@/lib/folio";
import blueprint from "@/data/category-blueprints.json";
import { slugify } from "@/lib/slug";
import { createMetadataCategory, createMetadataCategoryWithGroup, renameMetadataCategory } from "@/lib/metadata";
import { handleApiError } from "@/lib/api";
import { recordAuditEvent } from "@/lib/audit";

export async function POST(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const payload = await request.json();
    const name = typeof payload.name === "string" ? payload.name.trim() : "";
    const group = typeof payload.group === "string" ? payload.group.trim() : "";
    const kind =
      payload.kind === "INCOME"
        ? CategoryKind.INCOME
        : payload.kind === "EXPENSE"
          ? CategoryKind.EXPENSE
          : null;
    if (!name || !kind) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    const blueprintGroups = Array.from(
      new Set(
        (blueprint as Array<{ kind: string; group: string }>[])
          .filter((item) => item.kind === "EXPENSE")
          .map((item) => item.group),
      ),
    );
    const groupSlugMap = new Map(blueprintGroups.map((value) => [slugify(value), value]));

    let category;
    if (kind === CategoryKind.EXPENSE) {
      const normalizedGroup = slugify(group);
      const allowedGroup = groupSlugMap.get(normalizedGroup);
      if (!allowedGroup) {
        return NextResponse.json({ error: "Invalid group selection" }, { status: 400 });
      }
      const existing = await prisma.transactionCategory.findFirst({
        where: {
          folioId: active.folioId,
          kind,
          name: { equals: name, mode: "insensitive" },
          slug: { startsWith: `expense-${normalizedGroup}-` },
        },
      });
      if (existing) {
        return NextResponse.json({ category: existing });
      }
      category = await createMetadataCategoryWithGroup(user.id, active.folioId, kind, name, allowedGroup);
    } else {
      const existing = await prisma.transactionCategory.findFirst({
        where: {
          folioId: active.folioId,
          kind,
          name: { equals: name, mode: "insensitive" },
        },
      });
      if (existing) {
        return NextResponse.json({ category: existing });
      }
      category = await createMetadataCategory(user.id, active.folioId, kind, name);
    }
    await recordAuditEvent({
      userId: user.id,
      folioId: active.folioId,
      action: "category.create",
      entityType: "transactionCategory",
      entityId: category.id,
      metadata: { name: category.name, kind: category.kind, slug: category.slug },
    });
    return NextResponse.json({ category });
  } catch (error) {
    console.error("Failed to create metadata category", error);
    return handleApiError(error, "Unable to create category");
  }
}

export async function PUT(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const payload = await request.json();
    const id = typeof payload.id === "string" ? payload.id : "";
    const name = typeof payload.name === "string" ? payload.name.trim() : "";
    if (!id || !name) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    const existingCategory = await prisma.transactionCategory.findFirst({
      where: { id, folioId: active.folioId },
    });
    if (!existingCategory) {
      return NextResponse.json({ error: "Category not found" }, { status: 404 });
    }
    const blueprintGroups = Array.from(
      new Set(
        (blueprint as Array<{ kind: string; group: string }>[])
          .filter((item) => item.kind === "EXPENSE")
          .map((item) => item.group),
      ),
    );
    const groupSlugMap = new Map(blueprintGroups.map((value) => [slugify(value), value]));
    const groupSlugs = Array.from(groupSlugMap.keys()).sort((a, b) => b.length - a.length);
    const expenseGroupSlug = groupSlugs.find((slug) => existingCategory.slug.startsWith(`expense-${slug}-`));
    const expenseGroup = expenseGroupSlug ? groupSlugMap.get(expenseGroupSlug) : null;

    const duplicate = await prisma.transactionCategory.findFirst({
      where: {
        folioId: active.folioId,
        kind: existingCategory.kind,
        name: { equals: name, mode: "insensitive" },
        ...(existingCategory.kind === CategoryKind.EXPENSE && expenseGroupSlug
          ? { slug: { startsWith: `expense-${expenseGroupSlug}-` } }
          : {}),
        NOT: { id },
      },
    });
    if (duplicate) {
      return NextResponse.json({ error: "Category with this name already exists." }, { status: 400 });
    }

    const category = await renameMetadataCategory(
      user.id,
      active.folioId,
      id,
      name,
      existingCategory.kind === CategoryKind.EXPENSE ? expenseGroup : null,
    );
    if (existingCategory.kind === CategoryKind.EXPENSE) {
      await prisma.expenseCategory.updateMany({
        where: { folioId: active.folioId, name: existingCategory.name },
        data: { name: category.name },
      });
      await prisma.ledgerEntry.updateMany({
        where: { folioId: active.folioId, category: existingCategory.name },
        data: { category: category.name },
      });
    }
    await recordAuditEvent({
      userId: user.id,
      folioId: active.folioId,
      action: "category.rename",
      entityType: "transactionCategory",
      entityId: category.id,
      metadata: { from: existingCategory.name, to: category.name, kind: category.kind },
    });
    return NextResponse.json({ category });
  } catch (error) {
    console.error("Failed to update metadata category", error);
    return handleApiError(error, "Unable to update category");
  }
}
