-- Add fields to match agent service output
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "code" TEXT;
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "language" VARCHAR(50);
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "is_valid" BOOLEAN DEFAULT false;
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "explanation" TEXT;
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "category" VARCHAR(100);
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "tags" TEXT[];
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "hash" VARCHAR(64) UNIQUE;
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "source_file" VARCHAR(255);
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "status" VARCHAR(20);
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "repairs_applied" TEXT[];
ALTER TABLE "snippets" ADD COLUMN IF NOT EXISTS "confidence" FLOAT;

-- Create index on hash for fast lookups
CREATE INDEX IF NOT EXISTS "snippets_hash_idx" ON "snippets"("hash");

-- Create index on category for filtering
CREATE INDEX IF NOT EXISTS "snippets_category_idx" ON "snippets"("category");

-- Create index on status for filtering
CREATE INDEX IF NOT EXISTS "snippets_status_idx" ON "snippets"("status");

-- Create index on is_valid for filtering
CREATE INDEX IF NOT EXISTS "snippets_is_valid_idx" ON "snippets"("is_valid");
