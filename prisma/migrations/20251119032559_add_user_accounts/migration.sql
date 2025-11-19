-- CreateEnum
CREATE TYPE "AccountCategory" AS ENUM ('SAVINGS', 'DEPOSIT', 'INVESTMENT', 'CREDIT_CARD');

-- CreateTable
CREATE TABLE "user_account" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "category" "AccountCategory" NOT NULL,
    "currency" "Currency" NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "user_account_pkey" PRIMARY KEY ("id")
);

-- AddForeignKey
ALTER TABLE "user_account" ADD CONSTRAINT "user_account_userId_fkey" FOREIGN KEY ("userId") REFERENCES "user"("id") ON DELETE CASCADE ON UPDATE CASCADE;
