# Integration Guide - Agent Service + Snipperdoodle

## 🔗 Overview

This guide explains how to integrate the Python Agent Service with Snipperdoodle to process and manage code snippets.

---

## 📊 Data Flow

```
SQL File
   ↓
Agent Service (Docker)
   ├─ Extract snippets
   ├─ Validate syntax
   ├─ Categorize
   ├─ Repair issues
   └─ Generate JSON
   ↓
processed_snippets.json
   ↓
Load Script
   ├─ Read JSON
   ├─ Validate data
   └─ POST to API
   ↓
Snipperdoodle API
   ├─ /api/snippets (POST)
   ├─ /api/snippets (GET)
   └─ /api/categories
   ↓
PostgreSQL Database
   ├─ snippets table
   ├─ categories table
   └─ tags table
   ↓
Next.js Frontend
   ├─ Display snippets
   ├─ Search/filter
   └─ Manage tags
```

---

## 🚀 Quick Integration (5 minutes)

### Step 1: Start Docker Services

```bash
cd /Volumes/WS4TB/snipperdoodle
docker-compose up -d
```

### Step 2: Process SQL File

```bash
docker-compose exec agent-service python3 process_samples.py
```

### Step 3: Load into Snipperdoodle

```bash
docker-compose exec agent-service python3 load_to_snipperdoodle.py
```

### Step 4: View Results

Open http://localhost:3000 and navigate to Snippets

---

## 📝 API Integration

### Snipperdoodle API Endpoints

#### Create Snippet

```bash
POST /api/snippets

{
  "code": "SELECT * FROM users;",
  "language": "sql",
  "category": "reporting",
  "tags": ["select", "users"],
  "explanation": "Data retrieval query",
  "source_file": "sqlSamples.sql",
  "hash": "abc123...",
  "is_valid": true,
  "status": "valid",
  "confidence": 1.0
}
```

#### Get Snippets

```bash
GET /api/snippets
GET /api/snippets?category=reporting
GET /api/snippets?tag=select
```

#### Get Categories

```bash
GET /api/categories
```

#### Get Tags

```bash
GET /api/tags
```

---

## 🔄 Processing Workflow

### Workflow 1: Single File Processing

```
1. User uploads SQL file
   ↓
2. Agent Service processes
   - Extracts snippets
   - Validates syntax
   - Repairs issues
   - Generates JSON
   ↓
3. Load script reads JSON
   ↓
4. POST each snippet to API
   ↓
5. Snipperdoodle stores in database
   ↓
6. Frontend displays results
```

### Workflow 2: Batch Processing

```
1. Multiple SQL files in uploads/
   ↓
2. Process all files
   - Each file → snippets
   - Combine results
   - Deduplicate
   ↓
3. Generate combined JSON
   ↓
4. Load all snippets
   ↓
5. Display in UI
```

### Workflow 3: Continuous Processing

```
1. Monitor uploads/ directory
   ↓
2. On new file:
   - Process immediately
   - Load results
   - Notify user
   ↓
3. Repeat for each file
```

---

## 🛠️ Implementation Examples

### Example 1: Process and Load in Python

```python
from snippet_agents import SnippetProcessingOrchestrator
import requests
import json

# Process
orchestrator = SnippetProcessingOrchestrator()
results = orchestrator.process_file("sqlSamples.sql")

# Load
api_url = "http://localhost:3000/api"
for snippet in results:
    payload = {
        'code': snippet.original_code,
        'language': snippet.language,
        'category': snippet.category,
        'tags': snippet.tags,
        'explanation': snippet.explanation,
        'source_file': snippet.source_file,
        'hash': snippet.hash,
        'is_valid': snippet.is_valid,
        'status': snippet.status,
        'confidence': snippet.confidence
    }
    
    response = requests.post(f"{api_url}/snippets", json=payload)
    if response.status_code == 201:
        print(f"✅ Loaded: {snippet.category}")
    else:
        print(f"❌ Error: {response.status_code}")
```

### Example 2: Batch Processing Script

```bash
#!/bin/bash

# Process all SQL files
for file in uploads/*.sql; do
    echo "Processing: $file"
    
    # Process
    docker-compose exec agent-service python3 -c "
from snippet_agents import SnippetProcessingOrchestrator
orchestrator = SnippetProcessingOrchestrator()
results = orchestrator.process_file('$file')
print(f'Processed {len(results)} snippets')
"
done

# Load all results
docker-compose exec agent-service python3 load_to_snipperdoodle.py
```

### Example 3: API Integration in Next.js

```typescript
// pages/api/process-document.ts
import { NextApiRequest, NextApiResponse } from 'next';

export default async function handler(
  req: NextApiRequest,
  res: NextApiResponse
) {
  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  const { filePath } = req.body;

  try {
    // Call agent service
    const agentResponse = await fetch('http://agent-service:8000/process-document', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ document_path: filePath })
    });

    const data = await agentResponse.json();

    // Store snippets in database
    for (const snippet of data.snippets) {
      await prisma.snippet.create({
        data: {
          code: snippet.original_code,
          language: snippet.language,
          category: snippet.category,
          tags: snippet.tags,
          explanation: snippet.explanation,
          sourceFile: snippet.source_file,
          hash: snippet.hash,
          isValid: snippet.is_valid,
          status: snippet.status,
          confidence: snippet.confidence
        }
      });
    }

    return res.status(200).json({ success: true, count: data.snippets.length });
  } catch (error) {
    return res.status(500).json({ error: error.message });
  }
}
```

---

## 🔌 Database Schema

### Snippets Table

```sql
CREATE TABLE snippets (
  id SERIAL PRIMARY KEY,
  code TEXT NOT NULL,
  language VARCHAR(50),
  category VARCHAR(50),
  explanation TEXT,
  source_file VARCHAR(255),
  hash VARCHAR(64) UNIQUE,
  is_valid BOOLEAN,
  status VARCHAR(20),
  confidence FLOAT,
  repairs_applied TEXT[],
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);
```

### Categories Table

```sql
CREATE TABLE categories (
  id SERIAL PRIMARY KEY,
  name VARCHAR(50) UNIQUE,
  description TEXT,
  count INT DEFAULT 0
);
```

### Tags Table

```sql
CREATE TABLE tags (
  id SERIAL PRIMARY KEY,
  name VARCHAR(50) UNIQUE,
  count INT DEFAULT 0
);
```

### Snippet Tags Junction

```sql
CREATE TABLE snippet_tags (
  snippet_id INT REFERENCES snippets(id),
  tag_id INT REFERENCES tags(id),
  PRIMARY KEY (snippet_id, tag_id)
);
```

---

## 📊 Monitoring Integration

### Health Checks

```bash
# Check all services
curl http://localhost:3000/api/health
curl http://localhost:8001/health

# Check database
docker-compose exec postgres pg_isready -U snipper
```

### Metrics

```python
# Get processing metrics
from snippet_agents import SnippetProcessingOrchestrator

orchestrator = SnippetProcessingOrchestrator()
results = orchestrator.process_file("file.sql")
summary = orchestrator.get_results_summary()

print(f"Total: {summary['total_snippets']}")
print(f"Valid: {summary['valid_snippets']}")
print(f"Invalid: {summary['invalid_snippets']}")
print(f"Categories: {summary['categories']}")
```

---

## 🔐 Security Considerations

### API Authentication

```python
# Add authentication to load script
headers = {
    'Authorization': f'Bearer {os.getenv("API_TOKEN")}',
    'Content-Type': 'application/json'
}

response = requests.post(
    f"{api_url}/snippets",
    json=payload,
    headers=headers
)
```

### File Validation

```python
# Validate file before processing
import os

def validate_file(filepath: str) -> bool:
    # Check exists
    if not os.path.exists(filepath):
        return False
    
    # Check size (max 100MB)
    if os.path.getsize(filepath) > 104857600:
        return False
    
    # Check extension
    if not filepath.endswith(('.sql', '.py', '.js')):
        return False
    
    return True
```

### Input Sanitization

```python
# Sanitize code before storing
import html

def sanitize_code(code: str) -> str:
    # Remove dangerous characters
    code = html.escape(code)
    # Limit size
    code = code[:10000]
    return code
```

---

## 🚀 Deployment Integration

### Docker Compose Integration

```yaml
services:
  agent-service:
    build:
      context: ./python-agent-service
      dockerfile: Dockerfile
    environment:
      ENABLE_REPAIRS: "True"
    ports:
      - "8001:8000"
    volumes:
      - ./uploads:/app/uploads
    depends_on:
      - app
```

### Environment Variables

```bash
# .env
AGENT_SERVICE_URL=http://agent-service:8000
SNIPPERDOODLE_API_URL=http://app:3000/api
ENABLE_REPAIRS=True
LOG_LEVEL=INFO
```

---

## 📈 Performance Optimization

### Caching

```python
from functools import lru_cache

@lru_cache(maxsize=1000)
def get_snippet_by_hash(hash: str):
    # Cached lookup
    return db.query(Snippet).filter(Snippet.hash == hash).first()
```

### Batch Loading

```python
# Load snippets in batches
BATCH_SIZE = 100

for i in range(0, len(snippets), BATCH_SIZE):
    batch = snippets[i:i+BATCH_SIZE]
    
    for snippet in batch:
        load_snippet(snippet)
    
    # Commit batch
    db.commit()
```

### Parallel Processing

```python
from concurrent.futures import ThreadPoolExecutor

def load_snippets_parallel(snippets, max_workers=4):
    with ThreadPoolExecutor(max_workers=max_workers) as executor:
        results = list(executor.map(load_snippet, snippets))
    return results
```

---

## 🐛 Troubleshooting Integration

### Issue: "Connection refused"

```bash
# Check services are running
docker-compose ps

# Check network
docker network ls
docker network inspect snipperdoodle_default
```

### Issue: "Snippets not appearing"

```bash
# Check API response
curl http://localhost:3000/api/snippets

# Check database
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT COUNT(*) FROM snippets;"

# Check logs
docker-compose logs app
docker-compose logs agent-service
```

### Issue: "Slow loading"

```bash
# Check database indexes
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT * FROM pg_indexes WHERE tablename = 'snippets';"

# Add index if missing
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "CREATE INDEX idx_snippets_hash ON snippets(hash);"
```

---

## 📚 Documentation

- [USER_GUIDE.md](python-agent-service/USER_GUIDE.md) - Agent service usage
- [DOCKER_SETUP.md](DOCKER_SETUP.md) - Docker configuration
- [PHASE1_COMPLETE.md](python-agent-service/PHASE1_COMPLETE.md) - Mitigation details

---

## ✅ Integration Checklist

- [ ] Docker services running
- [ ] Agent service health check passing
- [ ] Snipperdoodle API responding
- [ ] Database connected
- [ ] SQL file processed
- [ ] Snippets loaded
- [ ] Snippets visible in UI
- [ ] Categories populated
- [ ] Tags working
- [ ] Search functional

---

**Last Updated**: 2025-10-15  
**Status**: Production Ready  
**Version**: 1.0
