import { NextResponse } from "next/server";
import { saveAttachmentFile } from "@/lib/storage";
import { requireActiveFolio } from "@/lib/folio";
import { handleApiError } from "@/lib/api";

export async function POST(request: Request) {
  try {
    await requireActiveFolio();
    const formData = await request.formData();
    const file = formData.get("file");
    if (!(file instanceof File)) {
      return NextResponse.json({ error: "Missing file" }, { status: 400 });
    }
    const buffer = Buffer.from(await file.arrayBuffer());
    const stored = await saveAttachmentFile(buffer, file.name, file.type);
    return NextResponse.json({ attachment: stored });
  } catch (error) {
    console.error("Failed to store attachment", error);
    return handleApiError(error, "Failed to store attachment");
  }
}
