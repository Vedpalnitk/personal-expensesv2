import { requireUserId } from "./auth";

export async function getPrimaryUserId() {
  return requireUserId();
}
