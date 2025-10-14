# Database Migration Guide - DKR Integration

**Created:** 2025-10-14  
**Migration:** `add_dkr_integration`

---

## 🎯 WHAT THIS MIGRATION DOES

Adds two new tables to support DKR (Deterministic Knowledge Retrieval) integration:

1. **`knowledge_units`** - Stores extracted knowledge units from T-SQL snippets
2. **`dkr_sync_status`** - Tracks DKR ingestion status for each snippet

---

## 📋 MIGRATION OPTIONS

### **Option A: Automatic Migration (Recommended for Dev)**

If you have database access configured:

```bash
cd app

# Set environment variable
export DATABASE_URL="postgresql://snipper:snipperpass@localhost:5432/snipperdoodle?schema=public"

# Run migration
npx prisma migrate dev --name add_dkr_integration

# Verify
npx prisma studio
```

### **Option B: Manual SQL Execution**

If automatic migration fails, run the SQL manually:

```bash
# Connect to database
psql -h localhost -p 5432 -U snipper -d snipperdoodle

# Or if using different credentials
psql postgresql://your_user:your_pass@localhost:5432/snipperdoodle
```

Then execute the SQL from:
`/app/prisma/migrations/20251014_add_dkr_integration/migration.sql`

### **Option C: Prisma DB Push (Development Only)**

For quick development without migration history:

```bash
cd app
export DATABASE_URL="postgresql://snipper:snipperpass@localhost:5432/snipperdoodle?schema=public"
npx prisma db push
```

⚠️ **Warning:** This skips migration history. Use only in development.

---

## 🗄️ NEW TABLES SCHEMA

### **knowledge_units**
```sql
CREATE TABLE knowledge_units (
  id              TEXT PRIMARY KEY,
  snippetId       TEXT NOT NULL REFERENCES snippets(id) ON DELETE CASCADE,
  kuId            TEXT UNIQUE NOT NULL,
  category        TEXT NOT NULL,
  content         TEXT NOT NULL,
  evidence        JSONB NOT NULL,
  entities        JSONB NOT NULL,
  relations       JSONB NOT NULL,
  confidence      DOUBLE PRECISION DEFAULT 0.0,
  createdAt       TIMESTAMP(3) DEFAULT CURRENT_TIMESTAMP,
  updatedAt       TIMESTAMP(3) NOT NULL
);

-- Indexes
CREATE INDEX idx_ku_snippet ON knowledge_units(snippetId);
CREATE INDEX idx_ku_category ON knowledge_units(category);
CREATE INDEX idx_ku_confidence ON knowledge_units(confidence);
```

### **dkr_sync_status**
```sql
CREATE TABLE dkr_sync_status (
  id              TEXT PRIMARY KEY,
  snippetId       TEXT UNIQUE NOT NULL REFERENCES snippets(id) ON DELETE CASCADE,
  status          TEXT DEFAULT 'pending',
  kuCount         INTEGER DEFAULT 0,
  entityCount     INTEGER DEFAULT 0,
  relationCount   INTEGER DEFAULT 0,
  avgConfidence   DOUBLE PRECISION,
  errorMessage    TEXT,
  lastSyncedAt    TIMESTAMP(3),
  createdAt       TIMESTAMP(3) DEFAULT CURRENT_TIMESTAMP,
  updatedAt       TIMESTAMP(3) NOT NULL
);
```

---

## ✅ VERIFICATION STEPS

After running migration:

### **1. Check Tables Exist**
```sql
SELECT table_name 
FROM information_schema.tables 
WHERE table_schema = 'public' 
  AND table_name IN ('knowledge_units', 'dkr_sync_status');
```

Expected: 2 rows

### **2. Check Indexes**
```sql
SELECT indexname 
FROM pg_indexes 
WHERE tablename IN ('knowledge_units', 'dkr_sync_status');
```

Expected: 5+ indexes

### **3. Check Foreign Keys**
```sql
SELECT conname, conrelid::regclass, confrelid::regclass
FROM pg_constraint
WHERE contype = 'f' 
  AND conrelid::regclass::text IN ('knowledge_units', 'dkr_sync_status');
```

Expected: 2 foreign keys

### **4. Test Insert**
```sql
-- Should work (assuming snippet exists)
INSERT INTO dkr_sync_status (id, snippetId, status)
VALUES ('test-id', 'existing-snippet-id', 'pending');

-- Clean up
DELETE FROM dkr_sync_status WHERE id = 'test-id';
```

---

## 🔧 TROUBLESHOOTING

### **Error: "User was denied access"**

**Solution 1:** Check database credentials
```bash
psql postgresql://snipper:snipperpass@localhost:5432/snipperdoodle -c "SELECT 1"
```

**Solution 2:** Grant permissions
```sql
GRANT ALL PRIVILEGES ON DATABASE snipperdoodle TO snipper;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO snipper;
```

### **Error: "Database does not exist"**

**Solution:** Create database
```bash
createdb -h localhost -U snipper snipperdoodle
# Or
psql -h localhost -U postgres -c "CREATE DATABASE snipperdoodle OWNER snipper;"
```

### **Error: "Relation 'snippets' does not exist"**

**Solution:** Run existing migrations first
```bash
cd app
npx prisma migrate deploy
```

---

## 🚀 POST-MIGRATION STEPS

### **1. Regenerate Prisma Client**
```bash
cd app
npx prisma generate
```

### **2. Verify TypeScript Types**
```bash
yarn tsc --noEmit
```

### **3. Test API Endpoints**
```bash
# Start dev server
yarn dev

# In another terminal, test health
curl http://localhost:3000/api/dkr/stats
```

Expected: `{"success":true,"data":{...}}`

---

## 📊 ROLLBACK PROCEDURE

If you need to rollback this migration:

### **Option A: Prisma Migrate**
```bash
npx prisma migrate resolve --rolled-back 20251014_add_dkr_integration
```

### **Option B: Manual SQL**
```sql
-- Drop foreign keys first
ALTER TABLE knowledge_units DROP CONSTRAINT knowledge_units_snippetId_fkey;
ALTER TABLE dkr_sync_status DROP CONSTRAINT dkr_sync_status_snippetId_fkey;

-- Drop tables
DROP TABLE IF EXISTS knowledge_units CASCADE;
DROP TABLE IF EXISTS dkr_sync_status CASCADE;
```

---

## 📝 MIGRATION CHECKLIST

Before marking complete:

- [ ] Database connection verified
- [ ] Migration SQL executed successfully
- [ ] Tables created (knowledge_units, dkr_sync_status)
- [ ] Indexes created (5 total)
- [ ] Foreign keys created (2 total)
- [ ] Prisma client regenerated
- [ ] TypeScript compiles without errors
- [ ] Can insert test records
- [ ] API endpoints respond

---

## 🎯 NEXT STEPS AFTER MIGRATION

1. **Test Ingestion Workflow**
   - Upload a T-SQL snippet
   - Call `/api/dkr/ingest` with snippet ID
   - Verify KUs created in `knowledge_units` table

2. **Test Semantic Search**
   - Start DKR service on port 8000
   - Call `/api/search/semantic` with query
   - Verify results returned

3. **Monitor Sync Status**
   - Check `dkr_sync_status` table
   - Verify status updates (pending → processing → completed)

---

## 📞 SUPPORT

If migration fails:
1. Check PostgreSQL logs: `tail -f /usr/local/var/log/postgres.log`
2. Verify connection: `psql $DATABASE_URL -c "SELECT version()"`
3. Check Prisma logs: Set `DEBUG=prisma:*` environment variable
4. Review migration SQL for syntax errors

---

**Migration prepared and ready to execute!**
