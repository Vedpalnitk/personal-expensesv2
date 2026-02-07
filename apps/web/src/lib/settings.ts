import { Currency } from "@/generated/prisma/client";
import { prisma } from "@/lib/prisma";

export async function getOrCreateUserSettings(userId: string) {
  return prisma.userSettings.upsert({
    where: { userId },
    update: {},
    create: {
      userId,
      activeFolioId: null,
      primaryCurrency: Currency.USD,
      secondaryCurrency: null,
    },
  });
}
