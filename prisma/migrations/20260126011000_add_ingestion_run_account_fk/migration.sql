-- AddForeignKey
ALTER TABLE "ingestion_run" ADD CONSTRAINT "ingestion_run_accountId_fkey" FOREIGN KEY ("accountId") REFERENCES "user_account"("id") ON DELETE SET NULL ON UPDATE CASCADE;
