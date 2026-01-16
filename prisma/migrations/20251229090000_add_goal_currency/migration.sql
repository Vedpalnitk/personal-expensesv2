ALTER TABLE "goal"
ADD COLUMN "currency" "Currency" NOT NULL DEFAULT 'INR';

UPDATE "goal" AS g
SET "currency" = COALESCE(us."primaryCurrency", 'INR')
FROM "user_settings" AS us
WHERE g."userId" = us."userId";
