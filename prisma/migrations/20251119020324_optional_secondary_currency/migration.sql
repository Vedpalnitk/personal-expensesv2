-- AlterTable
ALTER TABLE "user_settings" ALTER COLUMN "secondaryCurrency" DROP NOT NULL,
ALTER COLUMN "secondaryCurrency" DROP DEFAULT;
