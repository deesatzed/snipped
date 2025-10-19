#!/bin/bash

# Personal Memory Engine - Docker Quick Start Script
# This script helps you get started with Docker deployment

set -e

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}╔════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Personal Memory Engine - Docker Setup       ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════╝${NC}"
echo ""

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo -e "${RED}✗ Docker is not installed${NC}"
    echo "Please install Docker from https://www.docker.com/get-started"
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}✗ Docker Compose is not installed${NC}"
    echo "Please install Docker Compose from https://docs.docker.com/compose/install/"
    exit 1
fi

echo -e "${GREEN}✓ Docker is installed${NC}"
echo -e "${GREEN}✓ Docker Compose is installed${NC}"
echo ""

# Check if .env file exists
if [ ! -f .env ]; then
    echo -e "${YELLOW}⚠️  .env file not found. Creating from template...${NC}"
    cp .env.docker .env
    echo -e "${GREEN}✓ .env file created${NC}"
    echo ""
    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}⚠️  IMPORTANT: You need to add your OpenAI API key${NC}"
    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    echo "Please edit .env and set your OPENAI_API_KEY:"
    echo ""
    echo -e "${BLUE}  nano .env${NC}"
    echo ""
    echo "Or set it now:"
    read -p "Enter your OpenAI API key (or press Enter to edit manually): " api_key
    
    if [ ! -z "$api_key" ]; then
        # Update the .env file
        if [[ "$OSTYPE" == "darwin"* ]]; then
            sed -i '' "s/OPENAI_API_KEY=.*/OPENAI_API_KEY=$api_key/" .env
        else
            sed -i "s/OPENAI_API_KEY=.*/OPENAI_API_KEY=$api_key/" .env
        fi
        echo -e "${GREEN}✓ API key saved${NC}"
    else
        echo ""
        echo -e "${YELLOW}Please edit .env manually and run this script again${NC}"
        exit 0
    fi
fi

# Verify API key is set
source .env
if [ -z "$OPENAI_API_KEY" ] || [ "$OPENAI_API_KEY" == "your_openai_api_key_here" ]; then
    echo -e "${RED}✗ OPENAI_API_KEY is not set in .env${NC}"
    echo "Please edit .env and add your OpenAI API key"
    exit 1
fi

echo -e "${GREEN}✓ OpenAI API key is configured${NC}"
echo ""

# Ask user what they want to do
echo "What would you like to do?"
echo ""
echo "  1) Start production environment"
echo "  2) Start development environment (with hot reload)"
echo "  3) Stop all services"
echo "  4) View logs"
echo "  5) Run database migrations"
echo "  6) Exit"
echo ""
read -p "Enter your choice [1-6]: " choice

case $choice in
    1)
        echo ""
        echo -e "${BLUE}Starting production environment...${NC}"
        docker-compose build
        docker-compose up -d
        echo ""
        echo -e "${GREEN}✓ Services started!${NC}"
        echo ""
        echo "Waiting for services to be ready..."
        sleep 10
        
        echo ""
        echo -e "${BLUE}Running database migrations...${NC}"
        docker-compose exec app npx prisma db push --schema=./schemas/prisma-schema.prisma
        echo ""
        
        echo -e "${GREEN}╔════════════════════════════════════════════════╗${NC}"
        echo -e "${GREEN}║          🎉 Setup Complete!                    ║${NC}"
        echo -e "${GREEN}╚════════════════════════════════════════════════╝${NC}"
        echo ""
        echo "Access your application:"
        echo ""
        echo -e "  ${BLUE}UI:${NC}     http://localhost:8080"
        echo -e "  ${BLUE}API:${NC}    http://localhost:3000/api"
        echo -e "  ${BLUE}Health:${NC} http://localhost:3000/api/health"
        echo ""
        echo "View logs:"
        echo -e "  ${BLUE}docker-compose logs -f${NC}"
        echo ""
        echo "Or use the Makefile:"
        echo -e "  ${BLUE}make logs${NC}"
        ;;
        
    2)
        echo ""
        echo -e "${BLUE}Starting development environment...${NC}"
        docker-compose -f docker-compose.dev.yml build
        docker-compose -f docker-compose.dev.yml up -d
        echo ""
        echo -e "${GREEN}✓ Development environment started!${NC}"
        echo ""
        echo "Access your application:"
        echo ""
        echo -e "  ${BLUE}UI:${NC}      http://localhost:8080"
        echo -e "  ${BLUE}API:${NC}     http://localhost:3000"
        echo -e "  ${BLUE}pgAdmin:${NC} http://localhost:5050"
        echo ""
        echo "View logs:"
        echo -e "  ${BLUE}docker-compose -f docker-compose.dev.yml logs -f${NC}"
        ;;
        
    3)
        echo ""
        echo -e "${YELLOW}Stopping all services...${NC}"
        docker-compose down
        docker-compose -f docker-compose.dev.yml down
        echo -e "${GREEN}✓ Services stopped${NC}"
        ;;
        
    4)
        echo ""
        echo -e "${BLUE}Viewing logs (Ctrl+C to exit)...${NC}"
        docker-compose logs -f
        ;;
        
    5)
        echo ""
        echo -e "${BLUE}Running database migrations...${NC}"
        docker-compose exec app npx prisma db push --schema=./schemas/prisma-schema.prisma
        echo -e "${GREEN}✓ Migrations complete${NC}"
        ;;
        
    6)
        echo ""
        echo -e "${GREEN}Goodbye!${NC}"
        exit 0
        ;;
        
    *)
        echo ""
        echo -e "${RED}Invalid choice${NC}"
        exit 1
        ;;
esac

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}For more commands, see:${NC}"
echo -e "  ${GREEN}make help${NC}  - Show all available commands"
echo -e "  ${GREEN}cat DOCKER_SETUP.md${NC}  - Full documentation"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
