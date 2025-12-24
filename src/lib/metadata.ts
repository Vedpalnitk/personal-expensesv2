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

async function generateUniqueSlug(userId: string, kind: CategoryKind, base: string, excludeId?: string) {
  let attempt = 0;
  let current = base || slugify(`${kind}-category`);
  while (true) {
    const existing = await prisma.transactionCategory.findFirst({
      where: {
        userId,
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

export async function ensureMetadataBootstrap(userId: string) {
  const existingMetadata = await prisma.transactionCategory.findMany({ where: { userId } });
  const slugSet = new Set(existingMetadata.map((entry) => entry.slug));
  const metadataById = new Map(existingMetadata.map((entry) => [entry.id, entry]));

  const expenseCategories = await prisma.expenseCategory.findMany({ where: { userId } });
  for (const category of expenseCategories) {
    const baseSlug = slugify(`expense-${category.name}`);
    const slug = slugSet.has(baseSlug) ? await generateUniqueSlug(userId, EXPENSE_KIND, baseSlug) : baseSlug;

    // Create transaction category for existing expense category if it doesn't exist
    if (!Array.from(metadataById.values()).some(m => m.name === category.name && m.kind === EXPENSE_KIND)) {
      const metadata = await createOrGetMetadata(userId, EXPENSE_KIND, category.name, slug);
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
      where: { userId, kind, slug: baseSlug },
    });
    if (existingBySlug) {
      slugSet.add(baseSlug);
      metadataById.set(existingBySlug.id, existingBySlug);
      continue;
    }

    const metadata = await createOrGetMetadata(userId, kind, template.name, baseSlug);
    slugSet.add(baseSlug);
    metadataById.set(metadata.id, metadata);
  }
}

async function createOrGetMetadata(userId: string, kind: CategoryKind, name: string, slug: string) {
  try {
    return await prisma.transactionCategory.create({
      data: {
        userId,
        kind,
        name,
        slug,
        isSystem: true,
        isActive: true,
      },
    });
  } catch (error) {
    if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === "P2002") {
      const existing = await prisma.transactionCategory.findFirst({ where: { userId, kind, slug } });
      if (existing) return existing;
    }
    throw error;
  }
}

export async function createMetadataCategory(userId: string, kind: CategoryKind, name: string) {
  const baseSlug = slugify(`${kind}-${name}`);
  const slug = await generateUniqueSlug(userId, kind, baseSlug);
  const metadata = await prisma.transactionCategory.create({
    data: {
      userId,
      kind,
      name,
      slug,
      isSystem: false,
      isActive: true,
    },
  });
  return metadata;
}

export async function renameMetadataCategory(userId: string, categoryId: string, name: string) {
  const metadata = await prisma.transactionCategory.findUnique({
    where: { id: categoryId },
  });
  if (!metadata || metadata.userId !== userId) {
    throw new Error("Category not found");
  }
  const baseSlug = slugify(`${metadata.kind}-${name}`);
  const slug = await generateUniqueSlug(userId, metadata.kind, baseSlug, metadata.id);
  const updated = await prisma.transactionCategory.update({
    where: { id: categoryId },
    data: { name, slug },
  });
  return updated;
}
