import { NextResponse } from "next/server";
import { ZodError } from "zod";
import { ingestionPayloadSchema, ingestBankStatement } from "@/lib/ai-ingestion";
import { requireActiveFolio } from "@/lib/folio";
import { handleApiError } from "@/lib/api";

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const parsed = ingestionPayloadSchema.parse(body);
    const { user, active } = await requireActiveFolio();

    const result = await ingestBankStatement(parsed, user.id, active.folioId);
    const status = parsed.dryRun ? 202 : 200;

    return NextResponse.json(result, { status });
  } catch (error) {
    if (error instanceof ZodError) {
      return NextResponse.json({ error: error.issues.map((issue) => issue.message).join(", ") }, { status: 400 });
    }
    console.error("Failed to ingest bank statement", error);
    return handleApiError(error, "Failed to ingest bank statement");
  }
}
