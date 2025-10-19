#!/bin/bash

# ClipMind Startup Script
# Starts all services needed for ClipMind

set -e

echo "🧠 Starting ClipMind..."
echo ""

# Colors
GREEN='\033[0.32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if Ollama is installed
if command -v ollama &> /dev/null; then
    echo -e "${GREEN}✓${NC} Ollama is installed"
    
    # Check if Ollama is running
    if curl -s http://localhost:11434/api/tags &> /dev/null; then
        echo -e "${GREEN}✓${NC} Ollama is running"
        
        # Show available models
        MODEL_COUNT=$(ollama list | tail -n +2 | wc -l | xargs)
        if [ "$MODEL_COUNT" -gt 0 ]; then
            echo -e "${GREEN}✓${NC} Found $MODEL_COUNT Ollama model(s)"
            echo -e "${BLUE}  →${NC} ClipMind will use: $(ollama list | tail -n +2 | head -n 1 | awk '{print $1}')"
        else
            echo -e "${RED}⚠${NC}  No Ollama models installed"
            echo -e "${BLUE}→${NC} Pull a model: ollama pull llama3.2:3b"
        fi
    else
        echo -e "${BLUE}→${NC} Starting Ollama..."
        ollama serve &
        OLLAMA_PID=$!
        sleep 2
    fi
else
    echo -e "${RED}⚠${NC}  Ollama not installed (AI features disabled)"
    echo -e "${BLUE}→${NC} Install with: brew install ollama"
fi

# Check if database is setup
if [ ! -f ".env.local" ]; then
    echo -e "${BLUE}→${NC} Creating .env.local..."
    cat > .env.local << EOF
DATABASE_URL="postgresql://localhost:5432/clipmind?schema=public"
# Uncomment to use OpenAI as fallback
# OPENAI_API_KEY=sk-...
EOF
fi

# Check if node_modules exists
if [ ! -d "node_modules" ]; then
    echo -e "${BLUE}→${NC} Installing dependencies..."
    npm install
fi

# Check if Prisma is setup
if [ ! -d "node_modules/.prisma" ]; then
    echo -e "${BLUE}→${NC} Setting up database schema..."
    npm run clipboard:setup
fi

echo ""
echo -e "${GREEN}✓${NC} All prerequisites met!"
echo ""
echo "Starting services..."
echo ""

# Start API in background
echo -e "${BLUE}→${NC} Starting API server..."
npm run dev > /dev/null 2>&1 &
API_PID=$!

# Wait for API to start
sleep 3

# Start clipboard monitor
echo -e "${BLUE}→${NC} Starting clipboard monitor..."
npm run clipboard:monitor &
MONITOR_PID=$!

echo ""
echo -e "${GREEN}✓${NC} ClipMind is running!"
echo ""
echo "📋 Quick Access: Press Cmd+Shift+V"
echo "🌐 Dashboard: http://localhost:8080/clipboard.html"
echo "🤖 AI Status: http://localhost:3000/api/ai/status"
echo ""
echo "Press Ctrl+C to stop all services"
echo ""

# Handle cleanup on exit
cleanup() {
    echo ""
    echo "Stopping ClipMind..."
    kill $API_PID 2>/dev/null || true
    kill $MONITOR_PID 2>/dev/null || true
    [ ! -z "$OLLAMA_PID" ] && kill $OLLAMA_PID 2>/dev/null || true
    echo "✓ Stopped"
    exit 0
}

trap cleanup INT TERM

# Wait for processes
wait
