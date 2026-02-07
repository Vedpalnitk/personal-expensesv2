-- CreateTable
CREATE TABLE "ingestion_run" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "folioId" TEXT NOT NULL,
    "accountId" TEXT,
    "sourceType" TEXT NOT NULL,
    "currency" "Currency",
    "dryRun" BOOLEAN NOT NULL DEFAULT true,
    "createdCount" INTEGER NOT NULL DEFAULT 0,
    "modelUsed" TEXT,
    "usedLlm" BOOLEAN NOT NULL DEFAULT false,
    "warnings" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "ingestion_run_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "ingestion_run_userId_createdAt_idx" ON "ingestion_run"("userId", "createdAt");

-- CreateIndex
CREATE INDEX "ingestion_run_folioId_createdAt_idx" ON "ingestion_run"("folioId", "createdAt");

-- AddForeignKey
ALTER TABLE "ingestion_run" ADD CONSTRAINT "ingestion_run_userId_fkey" FOREIGN KEY ("userId") REFERENCES "user"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ingestion_run" ADD CONSTRAINT "ingestion_run_folioId_fkey" FOREIGN KEY ("folioId") REFERENCES "folio"("id") ON DELETE CASCADE ON UPDATE CASCADE;
