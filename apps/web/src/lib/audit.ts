import { prisma } from "@/lib/prisma";

type AuditEvent = {
  userId: string;
  folioId?: string | null;
  action: string;
  entityType?: string | null;
  entityId?: string | null;
  metadata?: Record<string, unknown> | null;
};

export async function recordAuditEvent(event: AuditEvent) {
  try {
    await prisma.auditLog.create({
      data: {
        userId: event.userId,
        folioId: event.folioId ?? null,
        action: event.action,
        entityType: event.entityType ?? null,
        entityId: event.entityId ?? null,
        metadata: event.metadata ?? null,
      },
    });
  } catch (error) {
    console.error("Failed to write audit log", error);
  }
}
