import type { CategoryKind } from "@/generated/prisma/client";
import { Prisma } from "@/generated/prisma/client";
import blueprint from "@/data/category-blueprints.json";
import { prisma } from "@/lib/prisma";
import { slugify } from "@/lib/slug";

type BlueprintCategory = {
  key: string;
  name: string;
  kind: "INCOME" | "EXPENSE";
  group: string;
};

const templates = blueprint as BlueprintCategory[];

const INCOME_KIND: CategoryKind = "INCOME";
const EXPENSE_KIND: CategoryKind = "EXPENSE";

async function generateUniqueSlug(folioId: string, kind: CategoryKind, base: string, excludeId?: string) {
  let attempt = 0;
  let current = base || slugify(`${kind}-category`);
  while (true) {
    const existing = await prisma.transactionCategory.findFirst({
      where: {
        folioId,
        kind,
        slug: current,
        ...(excludeId
          ? {
              NOT: {
                id: excludeId,
              },
            }
          : {}),
      },
      select: { id: true },
    });
    if (!existing) return current;
    attempt += 1;
    current = `${base}-${attempt + 1}`;
  }
}

export async function ensureMetadataBootstrap(userId: string, folioId: string) {
  const existingMetadata = await prisma.transactionCategory.findMany({ where: { folioId } });
  const slugSet = new Set(existingMetadata.map((entry) => entry.slug));
  const metadataById = new Map(existingMetadata.map((entry) => [entry.id, entry]));

  const expenseCategories = await prisma.expenseCategory.findMany({ where: { folioId } });
  for (const category of expenseCategories) {
    const baseSlug = slugify(`expense-${category.name}`);
    const slug = slugSet.has(baseSlug) ? await generateUniqueSlug(folioId, EXPENSE_KIND, baseSlug) : baseSlug;

    // Create transaction category for existing expense category if it doesn't exist
    if (!Array.from(metadataById.values()).some(m => m.name === category.name && m.kind === EXPENSE_KIND)) {
      const metadata = await createOrGetMetadata(userId, folioId, EXPENSE_KIND, category.name, slug);
      metadataById.set(metadata.id, metadata);
      slugSet.add(slug);
    }
  }

  for (const template of templates) {
    const kind = template.kind === "INCOME" ? INCOME_KIND : EXPENSE_KIND;
    const baseSlug = template.key || slugify(`${template.kind}-${template.name}`);

    // Skip if this category already exists (check by slug)
    if (slugSet.has(baseSlug)) {
      continue;
    }

    // Also check if category with same userId, kind, and slug already exists in database
    const existingBySlug = await prisma.transactionCategory.findFirst({
      where: { folioId, kind, slug: baseSlug },
    });
    if (existingBySlug) {
      slugSet.add(baseSlug);
      metadataById.set(existingBySlug.id, existingBySlug);
      continue;
    }

    const metadata = await createOrGetMetadata(userId, folioId, kind, template.name, baseSlug);
    slugSet.add(baseSlug);
    metadataById.set(metadata.id, metadata);
  }
}

async function createOrGetMetadata(userId: string, folioId: string, kind: CategoryKind, name: string, slug: string) {
  try {
    return await prisma.transactionCategory.create({
      data: {
        userId,
        folioId,
        kind,
        name,
        slug,
        isSystem: true,
        isActive: true,
      },
    });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") {
      const existing = await prisma.transactionCategory.findFirst({ where: { folioId, kind, slug } });
      if (existing) return existing;
    }
    throw error;
  }
}

export async function createMetadataCategory(userId: string, folioId: string, kind: CategoryKind, name: string) {
  const baseSlug = slugify(`${kind}-${name}`);
  const slug = await generateUniqueSlug(folioId, kind, baseSlug);
  try {
    return await prisma.transactionCategory.create({
      data: {
        userId,
        folioId,
        kind,
        name,
        slug,
        isSystem: false,
        isActive: true,
      },
    });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") {
      const existing = await prisma.transactionCategory.findFirst({ where: { folioId, kind, slug } });
      if (existing) return existing;
    }
    throw error;
  }
}

export async function createMetadataCategoryWithGroup(
  userId: string,
  folioId: string,
  kind: CategoryKind,
  name: string,
  group: string,
) {
  const slug = slugify(`${kind}-${group}-${name}`);
  try {
    return await prisma.transactionCategory.create({
      data: {
        userId,
        folioId,
        kind,
        name,
        slug,
        isSystem: false,
        isActive: true,
      },
    });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") {
      const existing = await prisma.transactionCategory.findFirst({ where: { folioId, kind, slug } });
      if (existing) return existing;
    }
    throw error;
  }
}

export async function renameMetadataCategory(
  userId: string,
  folioId: string,
  categoryId: string,
  name: string,
  groupHint?: string | null,
) {
  const metadata = await prisma.transactionCategory.findUnique({
    where: { id: categoryId },
  });
  if (!metadata || metadata.userId !== userId || metadata.folioId !== folioId) {
    throw new Error("Category not found");
  }
  const normalizedGroup = groupHint?.trim();
  const baseSlug =
    metadata.kind === "EXPENSE" && normalizedGroup
      ? slugify(`${metadata.kind}-${normalizedGroup}-${name}`)
      : slugify(`${metadata.kind}-${name}`);
  const slug = await generateUniqueSlug(folioId, metadata.kind, baseSlug, metadata.id);
  const updated = await prisma.transactionCategory.update({
    where: { id: categoryId },
    data: { name, slug },
  });
  return updated;
}
