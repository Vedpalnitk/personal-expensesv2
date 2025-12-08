-- AlterTable
ALTER TABLE "vendor_payment" ADD COLUMN     "accountId" TEXT;

-- AddForeignKey
ALTER TABLE "vendor_payment" ADD CONSTRAINT "vendor_payment_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES "user_account"("id") ON DELETE SET NULL ON UPDATE CASCADE;
