import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { requireActiveFolio, requireFolioRole } from "@/lib/folio";
import { handleApiError } from "@/lib/api";

export async function GET(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER", "MEMBER"]);
    const { searchParams } = new URL(request.url);
    const limit = Math.min(50, Math.max(1, Number(searchParams.get("limit") || 20)));

    const runs = await prisma.ingestionRun.findMany({
      where: { folioId: active.folioId },
      orderBy: { createdAt: "desc" },
      take: limit,
      include: {
        account: true,
      },
    });

    return NextResponse.json({
      runs: runs.map((run) => ({
        id: run.id,
        createdAt: run.createdAt.toISOString(),
        sourceType: run.sourceType,
        currency: run.currency,
        dryRun: run.dryRun,
        createdCount: run.createdCount,
        modelUsed: run.modelUsed,
        usedLlm: run.usedLlm,
        warnings: run.warnings,
        accountId: run.accountId,
        accountName: run.account?.name ?? null,
      })),
    });
  } catch (error) {
    console.error("Failed to load ingestion runs", error);
    return handleApiError(error, "Unable to load ingestion runs");
  }
}
