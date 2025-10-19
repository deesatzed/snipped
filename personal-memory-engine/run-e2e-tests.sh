#!/bin/bash

# ClipMind E2E Test Runner
# Runs comprehensive end-to-end tests

set -e

echo "🧪 ClipMind E2E Test Suite"
echo "=========================="
echo ""

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# Check if API is running
echo -e "${BLUE}→${NC} Checking if API is running..."
if curl -s http://localhost:3000/api/health &> /dev/null; then
    echo -e "${GREEN}✓${NC} API is running"
else
    echo -e "${RED}✗${NC} API is not running"
    echo -e "${YELLOW}  Start API with: npm run dev${NC}"
    exit 1
fi

# Check if Ollama is running
echo -e "${BLUE}→${NC} Checking if Ollama is running..."
if curl -s http://localhost:11434/api/tags &> /dev/null; then
    echo -e "${GREEN}✓${NC} Ollama is running"
    
    # Check if q34 model is available
    if ollama list | grep -q "q34"; then
        echo -e "${GREEN}✓${NC} q34 model is available"
    else
        echo -e "${RED}✗${NC} q34 model not found"
        echo -e "${YELLOW}  Available models:${NC}"
        ollama list
        exit 1
    fi
else
    echo -e "${RED}✗${NC} Ollama is not running"
    echo -e "${YELLOW}  Start Ollama with: ollama serve${NC}"
    exit 1
fi

# Check if dependencies are installed
if [ ! -d "node_modules" ]; then
    echo -e "${BLUE}→${NC} Installing dependencies..."
    npm install
fi

echo ""
echo -e "${GREEN}✓${NC} All prerequisites met!"
echo ""
echo "Running E2E tests..."
echo ""

# Run tests with Vitest
npm test -- tests/e2e/clipboard.test.ts --run

echo ""
echo -e "${GREEN}✓${NC} E2E tests complete!"
