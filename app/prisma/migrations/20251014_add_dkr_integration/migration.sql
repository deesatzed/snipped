-- CreateTable
CREATE TABLE "knowledge_units" (
    "id" TEXT NOT NULL,
    "snippetId" TEXT NOT NULL,
    "kuId" TEXT NOT NULL,
    "category" TEXT NOT NULL,
    "content" TEXT NOT NULL,
    "evidence" JSONB NOT NULL,
    "entities" JSONB NOT NULL,
    "relations" JSONB NOT NULL,
    "confidence" DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "knowledge_units_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "dkr_sync_status" (
    "id" TEXT NOT NULL,
    "snippetId" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'pending',
    "kuCount" INTEGER NOT NULL DEFAULT 0,
    "entityCount" INTEGER NOT NULL DEFAULT 0,
    "relationCount" INTEGER NOT NULL DEFAULT 0,
    "avgConfidence" DOUBLE PRECISION,
    "errorMessage" TEXT,
    "lastSyncedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "dkr_sync_status_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "knowledge_units_kuId_key" ON "knowledge_units"("kuId");

-- CreateIndex
CREATE INDEX "knowledge_units_snippetId_idx" ON "knowledge_units"("snippetId");

-- CreateIndex
CREATE INDEX "knowledge_units_category_idx" ON "knowledge_units"("category");

-- CreateIndex
CREATE INDEX "knowledge_units_confidence_idx" ON "knowledge_units"("confidence");

-- CreateIndex
CREATE UNIQUE INDEX "dkr_sync_status_snippetId_key" ON "dkr_sync_status"("snippetId");

-- AddForeignKey
ALTER TABLE "knowledge_units" ADD CONSTRAINT "knowledge_units_snippetId_fkey" FOREIGN KEY ("snippetId") REFERENCES "snippets"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "dkr_sync_status" ADD CONSTRAINT "dkr_sync_status_snippetId_fkey" FOREIGN KEY ("snippetId") REFERENCES "snippets"("id") ON DELETE CASCADE ON UPDATE CASCADE;
