# 🚀 ClipMind - Getting Started

**Get up and running in 5 minutes**

---

## ⚡ Quick Start (Easiest)

```bash
cd personal-memory-engine

# One-command start (handles everything)
./start-clipmind.sh
```

That's it! The script will:
- ✅ Check if Ollama is installed
- ✅ Install dependencies if needed
- ✅ Setup database
- ✅ Start API server
- ✅ Start clipboard monitor

---

## 🛠️ Manual Setup (Step-by-Step)

### 1. Install Dependencies

```bash
npm install
```

### 2. Install Ollama (Optional - for AI features)

**macOS**:
```bash
brew install ollama
```

**Linux**:
```bash
curl https://ollama.ai/install.sh | sh
```

**Windows**:
Download from https://ollama.ai

### 3. Start Ollama & Pull a Model

```bash
# Start Ollama daemon
ollama serve

# Pull ANY Ollama model - ClipMind works with all models!
# Just use whatever you already have or prefer:
ollama pull llama3.2:3b    # Good all-rounder (2.0GB)
ollama pull qwen2.5:3b     # Great for code (2.0GB)
ollama pull phi3:mini      # Ultra-fast (2.3GB)
ollama pull deepseek-coder # Best for developers (6.7GB)

# Or use any model you already have:
ollama list  # See what's installed
```

### 4. Setup Database

```bash
# This merges clipboard schema and pushes to DB
npm run clipboard:setup
```

Or manually:
```bash
cat schemas/clipboard-schema.prisma >> schemas/prisma-schema.prisma
npm run prisma:push
```

### 5. Start Services

```bash
# Terminal 1: API Server
npm run dev

# Terminal 2: Clipboard Monitor
npm run clipboard:monitor
```

### 6. Access ClipMind

- **Quick Access**: Press `Cmd+Shift+V` anywhere
- **Dashboard**: http://localhost:8080/clipboard.html
- **API**: http://localhost:3000/api/clipboard
- **AI Status**: http://localhost:3000/api/ai/status

---

## ✅ Verify Installation

### Check API Status

```bash
curl http://localhost:3000/api/ai/status
```

Expected response:
```json
{
  "providers": {
    "ollama": {
      "available": true,
      "models": [
        {"name": "q34", "size": "2.5GB"},
        {"name": "llama3.2:3b", "size": "2.0GB"}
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

### Test Clipboard Capture

1. Copy some text (Cmd+C)
2. Check if captured:
```bash
curl http://localhost:3000/api/clipboard?limit=1
```

### Test Quick Access

1. Press `Cmd+Shift+V`
2. You should see the Quick Access modal
3. Type to search
4. Press Enter to paste

---

## 🎯 First Steps

### 1. Try Pattern Detection

Copy the same SQL query 3 times with different values:

```sql
SELECT * FROM users WHERE id = 123
SELECT * FROM users WHERE id = 456
SELECT * FROM users WHERE id = 789
```

ClipMind will detect the pattern and suggest creating a snippet!

### 2. Check Security Scanning

Try copying an API key (fake one):
```
sk-abc123def456...
```

You should see a security warning immediately.

### 3. Search Your History

Press `Cmd+Shift+V` and type:
- "SELECT" - Find SQL queries
- "function" - Find code
- "http" - Find links

### 4. View Dashboard

Open http://localhost:8080/clipboard.html to see:
- Clipboard statistics
- History with filters
- Pattern insights
- Security warnings

---

## 🎨 Usage Examples

### Example 1: Developer Workflow

```bash
# Morning: Copy database setup commands
psql -U postgres -c "CREATE DATABASE myapp"

# Afternoon: Copy SQL queries
SELECT * FROM users WHERE email = 'test@example.com'

# Evening: Search for that morning command
Press Cmd+Shift+V
Type: "CREATE DATABASE"
Press Enter → Pasted!
```

### Example 2: Pattern Detection

```bash
# Copy similar code 3 times
git commit -m "Fix bug in auth"
git commit -m "Fix bug in payment"
git commit -m "Fix bug in dashboard"

# ClipMind detects pattern:
Template: git commit -m "Fix bug in {{module}}"
Suggestion: Create snippet "gcfix"
```

### Example 3: Security

```bash
# Accidentally copy API key
export OPENAI_API_KEY=sk-real-key-here

# Immediate warning:
⚠️ SECURITY: OpenAI API key detected (CRITICAL)
Consider removing from clipboard
```

---

## 🔧 Configuration

### Environment Variables

Create `.env.local`:

```bash
# Database (required)
DATABASE_URL="postgresql://localhost:5432/clipmind"

# OpenAI (optional - fallback if Ollama unavailable)
OPENAI_API_KEY=sk-...

# LLM Settings (optional)
LLM_MODEL=llama3.2:3b
```

### Clipboard Monitor Settings

Edit `services/clipboard-monitor.ts`:

```typescript
const monitor = new ClipboardMonitor({
  pollInterval: 500,      // Check every 500ms
  apiUrl: 'http://localhost:3000',
  userId: 'your-user-id',
});
```

---

## 🐛 Troubleshooting

### Ollama Not Working

**Problem**: AI features not working

**Solution**:
```bash
# Check if Ollama is running
curl http://localhost:11434/api/tags

# If not running:
ollama serve

# Check if models are installed
ollama list

# Pull missing models
ollama pull llama3.2:3b
```

### Database Errors

**Problem**: Prisma errors

**Solution**:
```bash
# Reset database
npm run db:reset

# Regenerate Prisma client
npm run prisma:generate

# Push schema
npm run prisma:push
```

### Clipboard Not Capturing

**Problem**: Nothing being captured

**Solution**:
1. Check if monitor is running:
```bash
ps aux | grep clipboard-monitor
```

2. Check logs in Terminal 2
3. Try restarting: `npm run clipboard:monitor`

### Quick Access Not Working

**Problem**: Cmd+Shift+V doesn't work

**Solution**:
1. Check if UI is loaded: http://localhost:8080/clipboard.html
2. Browser console for errors (F12)
3. Try different keyboard: `Ctrl+Shift+V`

---

## 📊 Monitoring

### Check System Status

```bash
# API health
curl http://localhost:3000/api/health

# AI status
curl http://localhost:3000/api/ai/status

# Recent clipboard entries
curl http://localhost:3000/api/clipboard?limit=10

# Detected patterns
curl http://localhost:3000/api/ai/patterns
```

### View Logs

```bash
# API logs (Terminal 1)
# Shows all HTTP requests

# Clipboard monitor logs (Terminal 2)
# Shows captured entries and analysis

# Ollama logs
tail -f ~/.ollama/logs/server.log
```

---

## 🎯 Next Steps

### 1. Customize Settings
- Change keyboard shortcuts
- Adjust history retention
- Configure security scanning

### 2. Explore Features
- Try natural language search
- Create custom snippets
- Review pattern insights

### 3. Share with Team
- Export snippet libraries
- Share patterns
- Set up team sync

---

## 📚 Documentation

- **[Main README](./README_CLIPMIND.md)** - Overview
- **[Setup Guide](./CLIPMIND_SETUP.md)** - Detailed setup
- **[Ollama Integration](./OLLAMA_INTEGRATION.md)** - AI features
- **[Build Status](./CLIPMIND_BUILD_COMPLETE.md)** - What's implemented

---

## 💡 Tips

### Performance

1. **Use smaller models for speed**:
```bash
ollama pull phi3:mini  # Fastest
```

2. **Increase poll interval** if CPU usage high:
```typescript
pollInterval: 1000  // Check every 1 second
```

3. **Limit history retention**:
```bash
curl -X DELETE "http://localhost:3000/api/clipboard?olderThan=30"
```

### Privacy

1. **Use local AI only** (don't set OPENAI_API_KEY)
2. **Exclude sensitive apps** in monitor settings
3. **Auto-clear sensitive data** after X minutes
4. **Encrypt database** if needed

### Productivity

1. **Create snippets for common patterns**
2. **Use keyboard navigation** (faster than mouse)
3. **Tag important entries** for quick access
4. **Review pattern insights weekly**

---

## 🎉 You're Ready!

ClipMind is now running and capturing your clipboard.

Press **Cmd+Shift+V** to start using it!

---

**Questions? Check the docs or open an issue on GitHub.** 🚀
