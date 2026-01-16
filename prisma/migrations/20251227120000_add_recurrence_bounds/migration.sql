-- Add recurrence end controls for scheduled entries
ALTER TABLE "expense" ADD COLUMN "recurrenceEndDate" TIMESTAMP(3);
ALTER TABLE "expense" ADD COLUMN "recurrenceCount" INTEGER;

ALTER TABLE "income" ADD COLUMN "recurrenceEndDate" TIMESTAMP(3);
ALTER TABLE "income" ADD COLUMN "recurrenceCount" INTEGER;

ALTER TABLE "investment" ADD COLUMN "recurrenceEndDate" TIMESTAMP(3);
ALTER TABLE "investment" ADD COLUMN "recurrenceCount" INTEGER;
