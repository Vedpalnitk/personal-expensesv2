/*
  Warnings:

  - You are about to drop the `monthly_budget` table. If the table is not empty, all the data it contains will be lost.

*/
-- DropForeignKey
ALTER TABLE "monthly_budget" DROP CONSTRAINT "monthly_budget_categoryId_fkey";

-- DropForeignKey
ALTER TABLE "monthly_budget" DROP CONSTRAINT "monthly_budget_userId_fkey";

-- DropTable
DROP TABLE "monthly_budget";

-- CreateTable
CREATE TABLE "monthly_group_budget" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "group" TEXT NOT NULL,
    "month" TIMESTAMP(3) NOT NULL,
    "amount" DECIMAL(12,2) NOT NULL,
    "currency" "Currency" NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "monthly_group_budget_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "monthly_group_budget_userId_month_idx" ON "monthly_group_budget"("userId", "month");

-- CreateIndex
CREATE UNIQUE INDEX "monthly_group_budget_userId_group_month_currency_key" ON "monthly_group_budget"("userId", "group", "month", "currency");

-- AddForeignKey
ALTER TABLE "monthly_group_budget" ADD CONSTRAINT "monthly_group_budget_userId_fkey" FOREIGN KEY ("userId") REFERENCES "user"("id") ON DELETE CASCADE ON UPDATE CASCADE;
