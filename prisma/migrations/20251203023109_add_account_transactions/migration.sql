-- CreateEnum
CREATE TYPE "AccountTransactionType" AS ENUM ('DEBIT', 'CREDIT', 'TRANSFER_OUT', 'TRANSFER_IN');

-- CreateTable
CREATE TABLE "account_transaction" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "accountId" TEXT NOT NULL,
    "amount" DECIMAL(14,2) NOT NULL,
    "type" "AccountTransactionType" NOT NULL,
    "description" TEXT NOT NULL,
    "reference" TEXT,
    "cleared" BOOLEAN NOT NULL DEFAULT false,
    "transferGroup" TEXT,
    "postedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "account_transaction_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "account_transaction_userId_accountId_idx" ON "account_transaction"("userId", "accountId");

-- CreateIndex
CREATE INDEX "account_transaction_transferGroup_idx" ON "account_transaction"("transferGroup");

-- AddForeignKey
ALTER TABLE "account_transaction" ADD CONSTRAINT "account_transaction_userId_fkey" FOREIGN KEY ("userId") REFERENCES "user"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "account_transaction" ADD CONSTRAINT "account_transaction_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES "user_account"("id") ON DELETE CASCADE ON UPDATE CASCADE;
