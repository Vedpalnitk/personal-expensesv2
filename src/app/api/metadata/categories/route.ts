import { NextResponse } from "next/server";
import { CategoryKind } from "@/generated/prisma/client";
import { getPrimaryUserId } from "@/lib/user";
import { createMetadataCategory, renameMetadataCategory } from "@/lib/metadata";

export async function POST(request: Request) {
  try {
    const userId = await getPrimaryUserId();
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
    const category = await createMetadataCategory(userId, kind, name);
    return NextResponse.json({ category });
  } catch (error) {
    console.error("Failed to create metadata category", error);
    return NextResponse.json({ error: "Unable to create category" }, { status: 500 });
  }
}

export async function PUT(request: Request) {
  try {
    const userId = await getPrimaryUserId();
    const payload = await request.json();
    const id = typeof payload.id === "string" ? payload.id : "";
    const name = typeof payload.name === "string" ? payload.name.trim() : "";
    if (!id || !name) {
      return NextResponse.json({ error: "Invalid payload" }, { status: 400 });
    }
    const category = await renameMetadataCategory(userId, id, name);
    return NextResponse.json({ category });
  } catch (error) {
    console.error("Failed to update metadata category", error);
    return NextResponse.json({ error: "Unable to update category" }, { status: 500 });
  }
}
