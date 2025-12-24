import { NextResponse } from "next/server";
import { ZodError } from "zod";
import { ingestionPayloadSchema, ingestBankStatement } from "@/lib/ai-ingestion";
import { getPrimaryUserId } from "@/lib/user";

export async function POST(request: Request) {
  try {
    const body = await request.json();
    const parsed = ingestionPayloadSchema.parse(body);
    const userId = await getPrimaryUserId();

    const result = await ingestBankStatement(parsed, userId);
    const status = parsed.dryRun ? 202 : 200;

    return NextResponse.json(result, { status });
  } catch (error) {
    if (error instanceof ZodError) {
      return NextResponse.json({ error: error.issues.map((issue) => issue.message).join(", ") }, { status: 400 });
    }
    console.error("Failed to ingest bank statement", error);
    return NextResponse.json({ error: "Failed to ingest bank statement" }, { status: 500 });
  }
}
