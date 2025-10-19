# 🚀 ClipMind Startup Guide

**Complete guide to starting and using ClipMind**

---

## 🎯 Prerequisites Check

Before starting ClipMind, verify you have:

### Required
- ✅ **Node.js** (v18 or higher)
- ✅ **npm** or **yarn**
- ✅ **Database** (PostgreSQL or SQLite)

### Optional (for AI features)
- ⭐ **Ollama** (for local AI)
- ⭐ Any Ollama model installed

---

## ⚡ Option 1: One-Command Start (Recommended)

The fastest way to start ClipMind:

```bash
cd personal-memory-engine
./start-clipmind.sh
```

This script will:
1. ✅ Check if Ollama is running
2. ✅ Install npm dependencies
3. ✅ Setup database schema
4. ✅ Start API server (port 3000)
5. ✅ Start clipboard monitor

**That's it!** ClipMind is now running.

---

## 🔧 Option 2: Manual Start

For more control, start services manually:

### Step 1: Start Database

**PostgreSQL**:
```bash
# macOS
brew services start postgresql

# Linux
sudo systemctl start postgresql

# Or using Docker
docker run -d \
  --name clipmind-db \
  -e POSTGRES_DB=clipmind \
  -e POSTGRES_PASSWORD=clipmind \
  -p 5432:5432 \
  postgres:15
```

**SQLite** (easier for testing):
```bash
# Just update .env.local
echo 'DATABASE_URL="file:./dev.db"' > .env.local
```

### Step 2: Start Ollama (Optional)

```bash
# Terminal 1: Start Ollama server
ollama serve
```

Verify Ollama is running:
```bash
curl http://localhost:11434/api/tags
```

Check your models:
```bash
ollama list
```

ClipMind will automatically detect and use whatever model you have!

### Step 3: Setup Database Schema

```bash
# One command to merge and push schema
npm run clipboard:setup

# Or manually:
cat schemas/clipboard-schema.prisma >> schemas/prisma-schema.prisma
npx prisma db push --schema=./schemas/prisma-schema.prisma
npx prisma generate --schema=./schemas/prisma-schema.prisma
```

### Step 4: Start API Server

```bash
# Terminal 2: API server
npm run dev
```

You should see:
```
▲ Next.js 15.0.0
- Local:        http://localhost:3000
- Ready in 1.2s
```

### Step 5: Start Clipboard Monitor

```bash
# Terminal 3: Clipboard monitor
npm run clipboard:monitor
```

You should see:
```
🎯 ClipMind Clipboard Monitor
✓ Ollama available (using model: q34)
✓ Monitoring clipboard every 500ms
```

---

## ✅ Verify Everything is Running

### 1. Check API Health

```bash
curl http://localhost:3000/api/health
```

Expected:
```json
{
  "status": "ok",
  "timestamp": "2025-10-19T14:54:15.580Z",
  "service": "ClipMind API",
  "version": "1.0.0-beta"
}
```

### 2. Check AI Status

```bash
curl http://localhost:3000/api/ai/status
```

Expected:
```json
{
  "providers": {
    "ollama": {
      "available": true,
      "models": [
        {"name": "q34", "size": "2.5GB"}
      ]
    }
  },
  "current": {
    "provider": "ollama",
    "model": "q34",
    "available": true
  }
}
```

### 3. Test Clipboard Capture

```bash
# Copy something
echo "Test" | pbcopy  # macOS
echo "Test" | xclip   # Linux

# Check if captured (wait 1 second)
sleep 1
curl "http://localhost:3000/api/clipboard?limit=1"
```

### 4. Access Dashboard

Open in browser:
```
http://localhost:8080/clipboard.html
```

You should see:
- ✅ Clipboard history
- ✅ Statistics
- ✅ Search bar
- ✅ Filters

### 5. Test Quick Access

1. Press `Cmd+Shift+V` (or `Ctrl+Shift+V` on Windows/Linux)
2. You should see the Quick Access modal
3. Type to search
4. Press Enter to paste

---

## 🎯 What Should Be Running

### Process Overview

| Terminal | Process | Port | Status Check |
|----------|---------|------|--------------|
| 1 | Ollama Server | 11434 | `curl http://localhost:11434/api/tags` |
| 2 | Next.js API | 3000 | `curl http://localhost:3000/api/health` |
| 3 | Clipboard Monitor | - | Check console output |
| Background | Database | 5432 | `psql -l` or check docker |

### Ports in Use

- **3000** - Next.js API server
- **8080** - Static file server (dashboard)
- **11434** - Ollama API
- **5432** - PostgreSQL (if using)

---

## 🔄 Restart Services

### Restart Everything

```bash
# Kill all processes
pkill -f "next dev"
pkill -f "clipboard-monitor"
pkill -f ollama

# Restart
./start-clipmind.sh
```

### Restart Just API

```bash
# Terminal 2
npm run dev
```

### Restart Just Clipboard Monitor

```bash
# Terminal 3
npm run clipboard:monitor
```

### Restart Ollama

```bash
pkill -f ollama
ollama serve
```

---

## 🛠️ Troubleshooting

### Problem: Port 3000 Already in Use

```bash
# Find and kill the process
lsof -ti:3000 | xargs kill -9

# Or use a different port
PORT=3001 npm run dev
```

### Problem: Ollama Not Running

```bash
# Check if running
curl http://localhost:11434/api/tags

# If not, start it
ollama serve

# Check again
ollama list
```

### Problem: No Models Available

```bash
# Pull any model
ollama pull llama3.2:3b

# Or use whatever you have
ollama list
```

### Problem: Database Connection Failed

**PostgreSQL**:
```bash
# Check if running
pg_isready

# Start if not running
brew services start postgresql

# Verify database exists
psql -l | grep clipmind

# Create if missing
createdb clipmind
```

**SQLite**:
```bash
# Just ensure .env.local has correct path
echo 'DATABASE_URL="file:./dev.db"' > .env.local

# Push schema again
npm run prisma:push
```

### Problem: Clipboard Not Capturing

```bash
# Check if monitor is running
ps aux | grep clipboard-monitor

# Check logs in Terminal 3
# Look for errors

# Restart monitor
npm run clipboard:monitor
```

### Problem: Quick Access (Cmd+Shift+V) Not Working

1. Make sure dashboard is loaded at least once
2. Check browser console for errors (F12)
3. Try refreshing: http://localhost:8080/clipboard.html
4. Check if keyboard shortcut conflicts with other apps

---

## 📊 Monitoring

### View Logs

**API Server** (Terminal 2):
- HTTP requests
- API errors
- Database queries

**Clipboard Monitor** (Terminal 3):
- Captured entries
- AI analysis
- Security warnings

**Ollama** (Terminal 1):
- Model loading
- Inference timing
- Memory usage

### Check Resource Usage

```bash
# CPU and Memory
top -pid $(pgrep -f "next dev")
top -pid $(pgrep -f "ollama")

# Disk space
du -sh ./uploads
du -sh ~/.ollama/models
```

### Database Size

**PostgreSQL**:
```bash
psql clipmind -c "SELECT pg_size_pretty(pg_database_size('clipmind'))"
```

**SQLite**:
```bash
ls -lh dev.db
```

---

## 🎯 Daily Usage

### Morning Routine

```bash
cd personal-memory-engine
./start-clipmind.sh
```

Wait for all services to start (~10 seconds), then:
- ✅ Press Cmd+Shift+V to verify Quick Access works
- ✅ Copy something to test capture
- ✅ Check dashboard for AI suggestions

### During the Day

- **Copy normally** - Everything is captured automatically
- **Press Cmd+Shift+V** - Search and paste from history
- **Check security alerts** - If you see warnings in Terminal 3
- **Create snippets** - When AI suggests patterns

### End of Day

```bash
# Optional: Stop services to save battery/resources
pkill -f "next dev"
pkill -f "clipboard-monitor"
pkill -f ollama
```

Or just leave it running - it uses minimal resources when idle.

---

## 🔐 Environment Variables

### Required

```bash
# .env.local
DATABASE_URL="postgresql://localhost:5432/clipmind"
# or
DATABASE_URL="file:./dev.db"
```

### Optional

```bash
# OpenAI fallback (if Ollama unavailable)
OPENAI_API_KEY="sk-..."

# LLM preferences
LLM_MODEL="q34"  # Default model to use
LLM_PROVIDER="ollama"  # or "openai"

# Clipboard monitor
CLIPBOARD_POLL_INTERVAL="500"  # ms
CLIPBOARD_HISTORY_DAYS="90"  # Keep 90 days
```

---

## 📈 Performance Tips

### 1. Use Smaller Models

Faster response times:
```bash
ollama pull phi3:mini      # 2.3GB, ~200ms
ollama pull llama3.2:1b    # 1.3GB, ~100ms
```

### 2. Increase Poll Interval

Less CPU usage:
```javascript
// services/clipboard-monitor.ts
pollInterval: 1000  // Check every 1 second instead of 500ms
```

### 3. Limit History

Less database size:
```bash
# Delete entries older than 30 days
curl -X DELETE "http://localhost:3000/api/clipboard?olderThan=30"
```

### 4. Use SQLite for Testing

Faster setup, no separate database process:
```bash
echo 'DATABASE_URL="file:./dev.db"' > .env.local
```

---

## 🚀 Ready to Use!

ClipMind is now running. Try:

1. **Copy some text** → Should appear in dashboard
2. **Press Cmd+Shift+V** → Search and paste
3. **Copy similar things 3x** → Get pattern suggestion
4. **Copy an API key** → See security warning

---

## 📚 Next Steps

- **[README](./README_CLIPMIND.md)** - Feature overview
- **[Getting Started](./GETTING_STARTED.md)** - Quick start guide
- **[E2E Tests](./E2E_TEST_RESULTS.md)** - Test the system
- **[Launch Plan](./LAUNCH_READY.md)** - Production deployment

---

**Enjoy ClipMind!** 🎉

Press **Cmd+Shift+V** and experience intelligent clipboard management.
