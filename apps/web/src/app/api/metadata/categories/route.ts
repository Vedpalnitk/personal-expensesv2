import { NextResponse } from "next/server";
import { CategoryKind } from "@/generated/prisma/client";
import { requireActiveFolio, requireFolioRole } from "@/lib/folio";
import { createMetadataCategory, renameMetadataCategory } from "@/lib/metadata";
import { handleApiError } from "@/lib/api";

export async function POST(request: Request) {
  try {
    const { user, active } = await requireActiveFolio();
    await requireFolioRole(user.id, active.folioId, ["OWNER"]);
    const payload = await request.json();
    const name = typeof payload.name === "string" ? payload.name.trim() : "";
    const kind =
      payload.kind === "INCOME"
        ? CategoryKind.INCOME
        : payload.kind === "EXPENSE"
          ? CategoryKind.EXPENSE
          : null;
    if (!name || !kind) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    const category = await createMetadataCategory(user.id, active.folioId, kind, name);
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
    const category = await renameMetadataCategory(user.id, active.folioId, id, name);
    return NextResponse.json({ category });
  } catch (error) {
    console.error("Failed to update metadata category", error);
    return handleApiError(error, "Unable to update category");
  }
}
