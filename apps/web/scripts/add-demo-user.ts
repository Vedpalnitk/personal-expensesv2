import { prisma } from "../src/lib/prisma";
import { pbkdf2Sync, randomBytes } from "crypto";

const PASSWORD_ITERATIONS = 120_000;

function hashPassword(password: string) {
  const salt = randomBytes(16);
  const derived = pbkdf2Sync(password, salt, PASSWORD_ITERATIONS, 64, "sha512");
  return `pbkdf2$${PASSWORD_ITERATIONS}$${salt.toString("hex")}$${derived.toString("hex")}`;
}

async function main() {
  const email = "user@example.com";
  const password = "123";

  // Check if user exists
  const existing = await prisma.user.findUnique({ where: { email } });
  if (existing) {
    console.log(`User ${email} already exists`);
    return;
  }

  // Create user
  const user = await prisma.user.create({
    data: {
      email,
      name: "Demo User",
      role: "OWNER",
      passwordHash: hashPassword(password),
    },
  });

  console.log(`Created user: ${user.email}`);
  console.log(`Password: ${password}`);
}

main()
  .catch(console.error)
  .finally(() => prisma.$disconnect());
