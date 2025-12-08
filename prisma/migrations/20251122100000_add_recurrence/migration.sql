-- Add recurrence enum and columns
CREATE TYPE "Recurrence" AS ENUM ('NONE', 'WEEKLY', 'MONTHLY', 'QUARTERLY', 'YEARLY');

ALTER TABLE "expense" ADD COLUMN "recurrence" "Recurrence" NOT NULL DEFAULT 'NONE';
ALTER TABLE "income" ADD COLUMN "recurrence" "Recurrence" NOT NULL DEFAULT 'NONE';

