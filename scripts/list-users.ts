import { PrismaClient } from "../apps/web/src/generated/prisma/client";

const prisma = new PrismaClient();

async function main() {
  const users = await prisma.user.findMany({
    orderBy: { createdAt: "asc" },
    select: { email: true, name: true, role: true },
  });

  if (!users.length) {
    console.log("No users found.");
    return;
  }

  users.forEach((user, index) => {
    console.log(`${index + 1}. ${user.email} (${user.role})${user.name ? ` - ${user.name}` : ""}`);
  });
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
