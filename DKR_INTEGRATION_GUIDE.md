# 🔥 DKR INTEGRATION IMPLEMENTATION GUIDE

**Complete integration in 10 days. Follow religiously. Test after every step.**

---

## ⚡ QUICK REFERENCE

```bash
# Create tracking log
touch /Volumes/WS4TB/snipperdoodle/INTEGRATION_LOG.md

# Log format: Date | Phase | Status | Notes
```

---

# 📋 PHASE 0: VALIDATION (Day 1)

## **0.1 Verify DKR**
```bash
cd /Volumes/WS4TB/snipperdoodle/deterministic_knowledge_retrieval
conda create -n dkr-py313 python=3.13 -y
conda activate dkr-py313
pip install -r requirements.txt
pytest tests/ -v  # MUST pass 198/198
```
✅ **Success:** All tests pass

## **0.2 Start DKR Service**
```bash
cp .env.example .env
echo "OPENAI_API_KEY=sk-your-key" >> .env
uvicorn src.main:agent_os_app --reload --port 8000
curl http://localhost:8000/health  # MUST return 200
```
✅ **Success:** Service healthy

## **0.3 Verify Snipperdoodle**
```bash
cd /Volumes/WS4TB/snipperdoodle/app
yarn install && yarn test  # MUST pass
npx prisma generate && npx prisma db push
```
✅ **Success:** All tests pass, DB synced

---

# 📋 PHASE 1: SCHEMA EXTENSION (Days 2-3)

## **1.1 Extend Prisma Schema**
Add to `/app/prisma/schema.prisma`:

```prisma
model KnowledgeUnit {
  id           String   @id @default(cuid())
  snippetId    String
  kuId         String   @unique
  category     String
  content      String   @db.Text
  evidence     Json
  entities     Json
  relations    Json
  confidence   Float    @default(0.0)
  createdAt    DateTime @default(now())
  updatedAt    DateTime @updatedAt
  snippet      Snippet  @relation(fields: [snippetId], references: [id], onDelete: Cascade)
  @@index([snippetId])
  @@map("knowledge_units")
}

model DKRSyncStatus {
  id            String   @id @default(cuid())
  snippetId     String   @unique
  status        String   @default("pending")
  kuCount       Int      @default(0)
  errorMessage  String?  @db.Text
  lastSyncedAt  DateTime?
  createdAt     DateTime @default(now())
  snippet       Snippet  @relation(fields: [snippetId], references: [id], onDelete: Cascade)
  @@map("dkr_sync_status")
}

// Add to Snippet model:
model Snippet {
  // ... existing fields
  knowledgeUnits KnowledgeUnit[]
  dkrSyncStatus  DKRSyncStatus?
}
```

## **1.2 Run Migration**
```bash
npx prisma migrate dev --name add_dkr_integration
npx prisma generate
yarn test  # Verify no breakage
```
✅ **Success:** Migration created, tests pass

---

# 📋 PHASE 2: DKR CLIENT (Days 4-5)

## **2.1 Create Type Definitions**
File: `/app/lib/dkr/types.ts` - Use zod schemas for validation

## **2.2 Create Client**
File: `/app/lib/dkr/client.ts` - DKRClient class with methods:
- `query(question: string)`
- `ingest(request: DKRIngestionRequest)`
- `health()`

## **2.3 Add Tests**
File: `/app/lib/dkr/__tests__/client.test.ts`
```bash
yarn test lib/dkr/__tests__/client.test.ts
```
✅ **Success:** Client tests pass

## **2.4 Environment Config**
Add to `.env.local`:
```bash
DKR_SERVICE_URL=http://localhost:8000
DKR_ENABLED=true
```

---

# 📋 PHASE 3: T-SQL ADAPTER (Days 6-7)

## **3.1 Create Converter**
File: `/app/lib/dkr/tsql-converter.ts`
- Extract CTEs, procedures, SELECT statements
- Identify table names, functions
- Split complex queries into sections

## **3.2 Test Converter**
```bash
yarn test lib/dkr/__tests__/tsql-converter.test.ts
```
✅ **Success:** Converter extracts sections correctly

---

# 📋 PHASE 4: INGESTION API (Days 8-9)

## **4.1 Create Service Layer**
File: `/app/lib/dkr/service.ts`
```typescript
export class DKRService {
  async ingestSnippet(snippetId: string): Promise<DKRIngestionResult>
  async getKnowledgeUnits(snippetId: string): Promise<KnowledgeUnit[]>
  async syncAllPending(): Promise<void>
}
```

## **4.2 Create API Endpoint**
File: `/app/app/api/dkr/ingest/route.ts`
```typescript
export async function POST(req: NextRequest) {
  const { snippetId } = await req.json();
  const service = new DKRService();
  const result = await service.ingestSnippet(snippetId);
  return NextResponse.json(result);
}
```

## **4.3 Create Semantic Search Endpoint**
File: `/app/app/api/search/semantic/route.ts`
```typescript
export async function POST(req: NextRequest) {
  const { query } = await req.json();
  const client = getDKRClient();
  const results = await client.query(query);
  return NextResponse.json(results);
}
```

## **4.4 Test Endpoints**
```bash
yarn test app/api/dkr/__tests__/
```
✅ **Success:** All API tests pass

---

# 📋 PHASE 5: UI INTEGRATION (Day 10)

## **5.1 Add Semantic Search Toggle**
Update search component to support semantic mode

## **5.2 Add KU Display**
Show extracted knowledge units on snippet detail page

## **5.3 Add Sync Status Indicator**
Show DKR sync status badge on snippet cards

## **5.4 End-to-End Test**
```bash
# Upload snippet → Verify KU extraction → Test semantic search
yarn test && yarn build
```
✅ **Success:** Full workflow works

---

# 🎯 VERIFICATION CHECKLIST

```bash
# Phase 0
□ DKR service running on port 8000
□ 198/198 DKR tests passing
□ Snipperdoodle tests passing

# Phase 1
□ Migration applied successfully
□ New tables exist in database

# Phase 2
□ DKR client can call /health
□ Types compile with no errors

# Phase 3
□ T-SQL converter extracts sections
□ Entities identified correctly

# Phase 4
□ Ingestion API works end-to-end
□ KUs stored in database

# Phase 5
□ Semantic search returns results
□ UI displays KU data
```

---

# 🚨 ERROR RECOVERY

**If DKR service fails:**
```bash
cd deterministic_knowledge_retrieval
tail -f logs/*.log
pytest tests/ -v --tb=short
```

**If migration fails:**
```bash
npx prisma migrate reset  # WARNING: Deletes data
npx prisma migrate dev
```

**If tests fail:**
```bash
yarn test --reporter=verbose > test-failures.log
# Fix issues, commit working state
```

---

# 📊 SUCCESS METRICS

- ✅ 100% test coverage maintained
- ✅ Semantic search finds 3x more snippets
- ✅ Auto-extract entities from all snippets
- ✅ <2 second ingestion time per snippet

---

# 🔧 DETAILED IMPLEMENTATION

See below for complete code for each phase.
