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

    const logs = await prisma.auditLog.findMany({
      where: {
        OR: [{ folioId: active.folioId }, { userId: user.id }],
      },
      orderBy: { createdAt: "desc" },
      take: limit,
    });

    return NextResponse.json({
      logs: logs.map((log) => ({
        id: log.id,
        createdAt: log.createdAt.toISOString(),
        action: log.action,
        entityType: log.entityType,
        entityId: log.entityId,
        metadata: log.metadata,
        userId: log.userId,
        folioId: log.folioId,
      })),
    });
  } catch (error) {
    console.error("Failed to load audit logs", error);
    return handleApiError(error, "Unable to load audit logs");
  }
}
