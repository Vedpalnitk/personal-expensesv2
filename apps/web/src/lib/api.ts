import { NextResponse } from "next/server";
import { AuthError } from "./auth";

export const handleApiError = (error: unknown, fallbackMessage: string) => {
  if (error instanceof AuthError) {
    return NextResponse.json({ error: error.message }, { status: error.status });
  }
  return NextResponse.json({ error: fallbackMessage }, { status: 500 });
};
