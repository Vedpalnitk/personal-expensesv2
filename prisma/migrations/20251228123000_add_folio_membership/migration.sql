-- Add folio + membership model (safe backfill)

CREATE TYPE "FolioRole" AS ENUM ('OWNER', 'MEMBER');

CREATE TABLE "folio" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "folio_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "folio_membership" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "folioId" TEXT NOT NULL,
    "role" "FolioRole" NOT NULL DEFAULT 'MEMBER',
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "folio_membership_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "folio_membership_userId_folioId_key" ON "folio_membership"("userId", "folioId");
CREATE INDEX "folio_membership_folioId_idx" ON "folio_membership"("folioId");

ALTER TABLE "folio_membership" ADD CONSTRAINT "folio_membership_userId_fkey" FOREIGN KEY ("userId") REFERENCES "user"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "folio_membership" ADD CONSTRAINT "folio_membership_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "user_settings" ADD COLUMN "activeFolioId" TEXT;

ALTER TABLE "expense_category" ADD COLUMN "folioId" TEXT;
ALTER TABLE "expense" ADD COLUMN "folioId" TEXT;
ALTER TABLE "goal" ADD COLUMN "folioId" TEXT;
ALTER TABLE "vendor_payment" ADD COLUMN "folioId" TEXT;
ALTER TABLE "ledger_entry" ADD COLUMN "folioId" TEXT;
ALTER TABLE "transaction_category" ADD COLUMN "folioId" TEXT;
ALTER TABLE "monthly_group_budget" ADD COLUMN "folioId" TEXT;
ALTER TABLE "income" ADD COLUMN "folioId" TEXT;
ALTER TABLE "user_account" ADD COLUMN "folioId" TEXT;
ALTER TABLE "account_transaction" ADD COLUMN "folioId" TEXT;
ALTER TABLE "investment" ADD COLUMN "folioId" TEXT;

-- Backfill folios (one per user) + memberships
INSERT INTO "folio" ("id", "name", "createdAt", "updatedAt")
SELECT
  'folio-' || id,
  COALESCE(name, split_part(email, '@', 1)) || ' folio',
  NOW(),
  NOW()
FROM "user"
ON CONFLICT ("id") DO NOTHING;

INSERT INTO "folio_membership" ("id", "userId", "folioId", "role", "createdAt", "updatedAt")
SELECT
  'mem-' || id,
  id,
  'folio-' || id,
  'OWNER',
  NOW(),
  NOW()
FROM "user"
WHERE role <> 'ADMIN'
ON CONFLICT ("userId", "folioId") DO NOTHING;

UPDATE "user_settings"
SET "activeFolioId" = 'folio-' || "userId"
WHERE "activeFolioId" IS NULL;

UPDATE "expense" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "income" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "investment" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "ledger_entry" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "expense_category" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "transaction_category" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "user_account" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "account_transaction" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "vendor_payment" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "goal" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;
UPDATE "monthly_group_budget" SET "folioId" = 'folio-' || "userId" WHERE "folioId" IS NULL;

-- Drop old user-based indexes
DROP INDEX IF EXISTS "expense_category_userId_name_key";
DROP INDEX IF EXISTS "transaction_category_userId_kind_slug_key";
DROP INDEX IF EXISTS "monthly_group_budget_userId_group_month_currency_key";
DROP INDEX IF EXISTS "monthly_group_budget_userId_month_idx";

-- Enforce folioId required
ALTER TABLE "expense_category" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "expense" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "goal" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "vendor_payment" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "ledger_entry" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "transaction_category" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "monthly_group_budget" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "income" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "user_account" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "account_transaction" ALTER COLUMN "folioId" SET NOT NULL;
ALTER TABLE "investment" ALTER COLUMN "folioId" SET NOT NULL;

-- New indexes / unique constraints
CREATE UNIQUE INDEX "expense_category_folioId_name_key" ON "expense_category"("folioId", "name");
CREATE INDEX "expense_category_folioId_idx" ON "expense_category"("folioId");
CREATE INDEX "expense_folioId_date_idx" ON "expense"("folioId", "date");
CREATE INDEX "goal_folioId_idx" ON "goal"("folioId");
CREATE INDEX "vendor_payment_folioId_idx" ON "vendor_payment"("folioId");
CREATE INDEX "ledger_entry_folioId_date_idx" ON "ledger_entry"("folioId", "date");
CREATE UNIQUE INDEX "transaction_category_folioId_kind_slug_key" ON "transaction_category"("folioId", "kind", "slug");
CREATE INDEX "transaction_category_folioId_idx" ON "transaction_category"("folioId");
CREATE UNIQUE INDEX "monthly_group_budget_folioId_group_month_currency_key" ON "monthly_group_budget"("folioId", "group", "month", "currency");
CREATE INDEX "monthly_group_budget_folioId_month_idx" ON "monthly_group_budget"("folioId", "month");
CREATE INDEX "income_folioId_receivedDate_idx" ON "income"("folioId", "receivedDate");
CREATE INDEX "user_account_folioId_idx" ON "user_account"("folioId");
CREATE INDEX "account_transaction_folioId_accountId_idx" ON "account_transaction"("folioId", "accountId");
CREATE INDEX "investment_folioId_date_idx" ON "investment"("folioId", "date");

-- Foreign keys for folioId
ALTER TABLE "user_settings" ADD CONSTRAINT "user_settings_activeFolioId_fkey" FOREIGN KEY ("activeFolioId") REFERENCES "folio"("id") ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE "expense_category" ADD CONSTRAINT "expense_category_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "expense" ADD CONSTRAINT "expense_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "goal" ADD CONSTRAINT "goal_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "vendor_payment" ADD CONSTRAINT "vendor_payment_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ledger_entry" ADD CONSTRAINT "ledger_entry_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "transaction_category" ADD CONSTRAINT "transaction_category_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "monthly_group_budget" ADD CONSTRAINT "monthly_group_budget_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "income" ADD CONSTRAINT "income_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "user_account" ADD CONSTRAINT "user_account_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "account_transaction" ADD CONSTRAINT "account_transaction_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "investment" ADD CONSTRAINT "investment_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;

