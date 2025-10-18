# Docker Setup Guide - Snipperdoodle + Agent Service

## 📋 Overview

This guide covers setting up and running Snipperdoodle with the Python Agent Service using Docker and Docker Compose.

### Architecture

```
┌─────────────────────────────────────────────────────────┐
│  Docker Compose                                         │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │
│  │  PostgreSQL  │  │  Next.js App │  │ Agent Service│ │
│  │   (Port 5432)│  │  (Port 3000) │  │  (Port 8001) │ │
│  └──────────────┘  └──────────────┘  └──────────────┘ │
│                                                         │
│  Shared Volumes:                                        │
│  - uploads/ (shared between app and agent)             │
│  - postgres_data/ (database persistence)               │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## 🚀 Quick Start

### Prerequisites

- Docker Desktop installed and running
- Docker Compose v1.29+
- 4GB+ RAM available
- 10GB+ disk space

### Step 1: Clone/Navigate to Project

```bash
cd /Volumes/WS4TB/snipperdoodle
```

### Step 2: Create Environment File

```bash
cp .env.example .env
```

Edit `.env` with your settings:

```bash
# Database
DATABASE_URL=postgresql://snipper:snipperpass@postgres:5432/snipperdoodle?schema=public

# OpenAI (optional)
OPENAI_API_KEY=sk-...

# NextAuth
NEXTAUTH_SECRET=your-secret-here
NEXTAUTH_URL=http://localhost:3000

# Agent Service
ENABLE_REPAIRS=True
LOG_LEVEL=INFO
```

### Step 3: Start Services

```bash
# Start all services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

### Step 4: Verify Services

```bash
# Check Snipperdoodle
curl http://localhost:3000

# Check Agent Service
curl http://localhost:8001/health
# Response: {"status": "healthy"}

# Check Database
docker-compose exec postgres psql -U snipper -d snipperdoodle -c "SELECT 1"
```

---

## 📦 Services

### PostgreSQL (Port 5432)

Database for Snipperdoodle.

```bash
# Connect to database
docker-compose exec postgres psql -U snipper -d snipperdoodle

# View tables
\dt

# Exit
\q
```

### Next.js App (Port 3000)

Main Snipperdoodle application.

```bash
# View logs
docker-compose logs -f app

# Rebuild
docker-compose build app

# Restart
docker-compose restart app
```

### Agent Service (Port 8001)

Python microservice for snippet processing.

```bash
# View logs
docker-compose logs -f agent-service

# Rebuild
docker-compose build agent-service

# Restart
docker-compose restart agent-service
```

---

## 🔄 Workflow: Process & Load Snippets

### Step 1: Process SQL File

```bash
# Inside agent service container
docker-compose exec agent-service python3 process_samples.py

# Or from host (if venv is set up)
cd python-agent-service
source .venv/bin/activate
python3 process_samples.py
```

This generates `processed_snippets.json`

### Step 2: Load into Snipperdoodle

```bash
# Load via Python script
docker-compose exec agent-service python3 load_to_snipperdoodle.py \
  --file processed_snippets.json \
  --api-url http://app:3000/api

# Or with custom API URL
python3 python-agent-service/load_to_snipperdoodle.py \
  --file python-agent-service/processed_snippets.json \
  --api-url http://localhost:3000/api
```

### Step 3: View in Snipperdoodle

1. Open http://localhost:3000
2. Navigate to Snippets
3. View loaded snippets with categories, tags, and metadata

---

## 📁 File Structure

```
snipperdoodle/
├── docker-compose.yml              ← Main orchestration
├── Dockerfile                       ← Next.js app
├── Dockerfile.prod                  ← Production build
├── .env                             ← Environment variables
├── .env.example                     ← Template
│
├── app/                             ← Next.js application
│   ├── package.json
│   ├── tsconfig.json
│   ├── prisma/
│   │   ├── schema.prisma
│   │   └── migrations/
│   └── ...
│
├── python-agent-service/            ← Python microservice
│   ├── Dockerfile                   ← Agent service image
│   ├── requirements.txt
│   ├── main.py                      ← FastAPI app
│   ├── snippet_tools.py
│   ├── snippet_agents.py
│   ├── snippet_repair.py
│   ├── process_samples.py           ← Processing script
│   ├── load_to_snipperdoodle.py     ← Loading script
│   ├── processed_snippets.json      ← Output
│   └── __tests__/
│
├── uploads/                         ← Shared volume
│   └── (runtime files)
│
└── postgres_data/                   ← Database volume
    └── (database files)
```

---

## 🔧 Configuration

### Environment Variables

#### Database

```bash
DATABASE_URL=postgresql://snipper:snipperpass@postgres:5432/snipperdoodle?schema=public
```

#### OpenAI (Optional)

```bash
OPENAI_API_KEY=sk-your-key-here
LLM_MODEL=gpt-4
```

#### NextAuth

```bash
NEXTAUTH_SECRET=generate-with: openssl rand -base64 32
NEXTAUTH_URL=http://localhost:3000
```

#### Agent Service

```bash
ENABLE_REPAIRS=True                 # Enable snippet repairs
LOG_LEVEL=INFO                      # DEBUG, INFO, WARNING, ERROR
MAX_FILE_SIZE=104857600             # 100MB in bytes
```

### Docker Compose Overrides

Create `docker-compose.override.yml` for local development:

```yaml
version: '3.8'

services:
  agent-service:
    environment:
      LOG_LEVEL: DEBUG
    ports:
      - "8001:8000"
    volumes:
      - ./python-agent-service:/app
```

---

## 📊 Processing Large Documents

### Scenario 1: Single Large File (100MB+)

```bash
# Process in container
docker-compose exec agent-service python3 -c "
from snippet_agents import SnippetProcessingOrchestrator
orchestrator = SnippetProcessingOrchestrator()
results = orchestrator.process_file('/path/to/large/file.sql')
print(f'Processed {len(results)} snippets')
"
```

### Scenario 2: Multiple Files

```bash
# Create script
cat > process_all.py << 'EOF'
import os
from snippet_agents import SnippetProcessingOrchestrator

orchestrator = SnippetProcessingOrchestrator()
directory = "/app/uploads"

for filename in os.listdir(directory):
    if filename.endswith(".sql"):
        filepath = os.path.join(directory, filename)
        print(f"Processing: {filename}")
        results = orchestrator.process_file(filepath)
        print(f"  Snippets: {len(results)}")
EOF

# Run in container
docker-compose exec agent-service python3 process_all.py
```

### Scenario 3: Batch Processing with Loading

```bash
# Create combined script
cat > process_and_load.sh << 'EOF'
#!/bin/bash

# Process
echo "Processing snippets..."
docker-compose exec agent-service python3 process_samples.py

# Wait for processing
sleep 2

# Load
echo "Loading into Snipperdoodle..."
docker-compose exec agent-service python3 load_to_snipperdoodle.py \
  --file processed_snippets.json \
  --api-url http://app:3000/api

echo "Done!"
EOF

chmod +x process_and_load.sh
./process_and_load.sh
```

---

## 🐛 Troubleshooting

### Issue: "Cannot connect to Docker daemon"

**Solution:**
```bash
# Start Docker Desktop or daemon
# On Mac: open -a Docker

# Verify Docker is running
docker ps
```

### Issue: "Port already in use"

**Solution:**
```bash
# Find process using port
lsof -i :3000
lsof -i :8001
lsof -i :5432

# Kill process
kill -9 <PID>

# Or change port in docker-compose.yml
```

### Issue: "Database connection refused"

**Solution:**
```bash
# Check if postgres is running
docker-compose ps

# Check logs
docker-compose logs postgres

# Restart postgres
docker-compose restart postgres

# Wait for health check
docker-compose exec postgres pg_isready -U snipper
```

### Issue: "Agent service not responding"

**Solution:**
```bash
# Check if service is running
docker-compose ps agent-service

# View logs
docker-compose logs agent-service

# Rebuild
docker-compose build agent-service

# Restart
docker-compose restart agent-service

# Test health
curl http://localhost:8001/health
```

### Issue: "Out of memory"

**Solution:**
```bash
# Increase Docker memory limit
# Docker Desktop → Preferences → Resources → Memory

# Or process smaller files
# Split large files before processing
```

### Issue: "Permission denied" on volumes

**Solution:**
```bash
# Fix permissions
chmod 755 uploads/
chmod 755 python-agent-service/

# Or use Docker to fix
docker-compose exec agent-service chmod 755 /app/uploads
```

---

## 📈 Monitoring

### View Logs

```bash
# All services
docker-compose logs

# Specific service
docker-compose logs agent-service

# Follow logs
docker-compose logs -f

# Last 100 lines
docker-compose logs --tail=100
```

### Check Health

```bash
# All services
docker-compose ps

# Database
docker-compose exec postgres pg_isready -U snipper

# App
curl http://localhost:3000/api/health

# Agent
curl http://localhost:8001/health
```

### Performance Metrics

```bash
# CPU and memory usage
docker stats

# Disk usage
docker system df

# Network usage
docker stats --no-stream
```

---

## 🔐 Security

### Production Checklist

- [ ] Change default passwords in `.env`
- [ ] Generate strong `NEXTAUTH_SECRET`
- [ ] Set `NEXTAUTH_URL` to production domain
- [ ] Use `docker-compose.prod.yml` for production
- [ ] Enable HTTPS/SSL
- [ ] Set up firewall rules
- [ ] Regular backups of `postgres_data/`
- [ ] Monitor logs for errors

### Backup Database

```bash
# Backup
docker-compose exec postgres pg_dump -U snipper snipperdoodle > backup.sql

# Restore
docker-compose exec -T postgres psql -U snipper snipperdoodle < backup.sql
```

---

## 🚀 Deployment

### Local Development

```bash
docker-compose up -d
```

### Staging

```bash
docker-compose -f docker-compose.yml -f docker-compose.staging.yml up -d
```

### Production

```bash
docker-compose -f docker-compose.prod.yml up -d
```

---

## 📚 Common Commands

```bash
# Start services
docker-compose up -d

# Stop services
docker-compose down

# Rebuild images
docker-compose build

# View logs
docker-compose logs -f

# Execute command in container
docker-compose exec agent-service python3 script.py

# Run one-off command
docker-compose run --rm agent-service python3 script.py

# Remove volumes (WARNING: deletes data)
docker-compose down -v

# Clean up unused resources
docker system prune -a
```

---

## 📞 Support

### Logs Location

- **App logs**: `docker-compose logs app`
- **Agent logs**: `docker-compose logs agent-service`
- **Database logs**: `docker-compose logs postgres`

### Debug Mode

```bash
# Enable debug logging
export LOG_LEVEL=DEBUG
docker-compose up -d

# View debug logs
docker-compose logs -f agent-service
```

### Documentation

- [USER_GUIDE.md](python-agent-service/USER_GUIDE.md) - Agent service usage
- [PHASE1_COMPLETE.md](python-agent-service/PHASE1_COMPLETE.md) - Mitigation details
- [REPAIR_RESULTS.md](python-agent-service/REPAIR_RESULTS.md) - Test results

---

## 🎯 Next Steps

1. ✅ Start services: `docker-compose up -d`
2. ✅ Verify health: `curl http://localhost:8001/health`
3. ✅ Process file: `docker-compose exec agent-service python3 process_samples.py`
4. ✅ Load snippets: `docker-compose exec agent-service python3 load_to_snipperdoodle.py`
5. ✅ View in UI: http://localhost:3000

---

**Last Updated**: 2025-10-15  
**Status**: Production Ready  
**Version**: 1.0
