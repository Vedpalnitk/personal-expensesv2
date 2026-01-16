-- CreateTable
CREATE TABLE "monthly_budget" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "categoryId" TEXT NOT NULL,
    "month" TIMESTAMP(3) NOT NULL,
    "amount" DECIMAL(12,2) NOT NULL,
    "currency" "Currency" NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "monthly_budget_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "monthly_budget_userId_month_idx" ON "monthly_budget"("userId", "month");

-- CreateIndex
CREATE UNIQUE INDEX "monthly_budget_userId_categoryId_month_currency_key" ON "monthly_budget"("userId", "categoryId", "month", "currency");

-- AddForeignKey
ALTER TABLE "monthly_budget" ADD CONSTRAINT "monthly_budget_userId_fkey" FOREIGN KEY ("userId") REFERENCES "user"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "monthly_budget" ADD CONSTRAINT "monthly_budget_categoryId_fkey" FOREIGN KEY ("categoryId") REFERENCES "transaction_category"("id") ON DELETE CASCADE ON UPDATE CASCADE;
