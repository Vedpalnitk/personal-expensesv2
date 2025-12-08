-- AlterTable
ALTER TABLE "expense" ADD COLUMN     "accountId" TEXT;

-- AddForeignKey
ALTER TABLE "expense" ADD CONSTRAINT "expense_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES "user_account"("id") ON DELETE SET NULL ON UPDATE CASCADE;
