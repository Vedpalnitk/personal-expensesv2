-- Drop cleared flag now that reconciliation is removed.
ALTER TABLE "account_transaction" DROP COLUMN "cleared";
