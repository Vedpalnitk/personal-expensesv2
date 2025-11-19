import { Currency } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";

export async function getOrCreateUserSettings(userId: string) {
  const existing = await prisma.userSettings.findUnique({ where: { userId } });
  if (existing) return existing;
  return prisma.userSettings.create({
    data: {
      userId,
      primaryCurrency: Currency.INR,
      secondaryCurrency: Currency.USD,
    },
  });
}
