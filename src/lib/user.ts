import { prisma } from "./prisma";

const DEFAULT_USER = {
  email: "user@example.com",
  name: "Default User",
};

export async function getPrimaryUserId() {
  const existing = await prisma.user.findFirst({ select: { id: true } });
  if (existing) return existing.id;
  const created = await prisma.user.create({ data: DEFAULT_USER });
  return created.id;
}
