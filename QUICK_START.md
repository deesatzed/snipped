# 🚀 DKR Integration - Quick Start Guide

**5-Minute Setup** | **3 Commands to Deploy**

---

## ⚡ FASTEST PATH TO DEPLOYMENT

### **Step 1: Apply Database Migration (2 min)**

```bash
cd /Volumes/WS4TB/snipperdoodle/app

# Option A: If database credentials work
export DATABASE_URL="postgresql://snipper:snipperpass@localhost:5432/snipperdoodle"
npx prisma db push

# Option B: Manual SQL (if Option A fails)
psql postgresql://snipper:snipperpass@localhost:5432/snipperdoodle \
  -f prisma/migrations/20251014_add_dkr_integration/migration.sql
```

**Verify:**
```bash
psql $DATABASE_URL -c "\dt knowledge_units"
# Should show table exists
```

---

### **Step 2: Start DKR Service (2 min)**

```bash
cd /Volumes/WS4TB/snipperdoodle/deterministic_knowledge_retrieval

# Quick setup
conda activate dkr-py313 || conda create -n dkr-py313 python=3.13 -y
conda activate dkr-py313
pip install -r requirements.txt

# Configure (add your OpenAI key)
echo "OPENAI_API_KEY=sk-your-key-here" > .env

# Start
uvicorn src.main:agent_os_app --reload --port 8000 &
```

**Verify:**
```bash
curl http://localhost:8000/health
# Expected: {"status":"healthy"}
```

---

### **Step 3: Start Snipperdoodle (1 min)**

```bash
cd /Volumes/WS4TB/snipperdoodle/app

# Start dev server
yarn dev
```

**Verify:**
```bash
curl http://localhost:3000/api/dkr/stats
# Expected: {"success":true,"data":{...}}
```

---

## ✅ VERIFICATION CHECKLIST

Run these commands to verify everything works:

```bash
# 1. Database tables exist
psql $DATABASE_URL -c "SELECT COUNT(*) FROM knowledge_units"

# 2. DKR service healthy
curl http://localhost:8000/health

# 3. Snipperdoodle API responding
curl http://localhost:3000/api/dkr/stats

# 4. TypeScript compiles
cd app && yarn tsc --noEmit
```

All should return success ✅

---

## 🧪 TEST THE INTEGRATION

### **Test 1: Upload & Ingest Snippet**

```bash
# 1. Create a test snippet (via UI or API)
curl -X POST http://localhost:3000/api/snippets \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Active Patients Query",
    "content": "SELECT PatientID, Name, DOB FROM Patients WHERE Active = 1",
    "sqlDialect": "SQL Server 2014"
  }'

# Save the returned snippet ID

# 2. Ingest into DKR
curl -X POST http://localhost:3000/api/dkr/ingest \
  -H "Content-Type: application/json" \
  -d '{"snippetId": "YOUR_SNIPPET_ID_HERE"}'

# Expected: {"success":true,"data":{kuCount:X,...}}
```

### **Test 2: View Extracted Knowledge Units**

```bash
curl http://localhost:3000/api/dkr/knowledge-units/YOUR_SNIPPET_ID_HERE
```

Expected: Array of knowledge units with entities, relations, confidence scores

### **Test 3: Semantic Search**

```bash
curl -X POST http://localhost:3000/api/search/semantic \
  -H "Content-Type: application/json" \
  -d '{"query": "Find queries about active patients"}'
```

Expected: Answer with citations and confidence score

---

## 🎯 API ENDPOINTS REFERENCE

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/dkr/ingest` | POST | Ingest snippet into DKR |
| `/api/dkr/sync` | POST | Sync all pending snippets |
| `/api/dkr/status/:id` | GET | Get sync status |
| `/api/dkr/knowledge-units/:id` | GET | Get extracted KUs |
| `/api/dkr/stats` | GET | Get statistics |
| `/api/search/semantic` | POST | Semantic search |

---

## 🐛 TROUBLESHOOTING

### **Database Connection Failed**
```bash
# Check PostgreSQL running
pg_isready -h localhost -p 5432

# Test connection
psql postgresql://snipper:snipperpass@localhost:5432/snipperdoodle -c "SELECT 1"

# If fails, check credentials in .env.local
```

### **DKR Service Not Starting**
```bash
# Check port not in use
lsof -i :8000

# Check Python environment
conda activate dkr-py313
python --version  # Should be 3.13.x

# Check dependencies
pip list | grep -E "(openai|lancedb|fastapi)"
```

### **API Returns 503 (Service Unavailable)**
```bash
# DKR service is down, restart it
cd deterministic_knowledge_retrieval
uvicorn src.main:agent_os_app --reload --port 8000
```

---

## 📚 FULL DOCUMENTATION

- **Complete Guide:** `/DKR_INTEGRATION_COMPLETE.md`
- **Migration Guide:** `/DATABASE_MIGRATION_GUIDE.md`
- **Implementation Details:** `/DKR_PHASE_2_3_COMPLETE.md`
- **Step-by-Step:** `/DKR_INTEGRATION_GUIDE.md`

---

## 🎉 SUCCESS!

If all verification steps pass, you have successfully deployed the DKR integration!

**What you can now do:**
- ✅ Upload T-SQL snippets
- ✅ Auto-extract knowledge units
- ✅ Search semantically
- ✅ View entity relationships
- ✅ Track sync status

**Next steps:**
- Add UI components for KU display
- Set up background sync jobs
- Configure compliance rules
- Build analytics dashboard

---

**Total Setup Time:** ~5 minutes  
**Commands to Run:** 3  
**Services Running:** 3 (PostgreSQL, DKR, Snipperdoodle)
