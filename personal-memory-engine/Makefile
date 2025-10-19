.PHONY: help build up down restart logs shell db-migrate db-studio db-backup db-restore test clean dev prod

# Colors for output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

help: ## Show this help message
	@echo "$(BLUE)Personal Memory Engine - Docker Commands$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "$(GREEN)%-20s$(NC) %s\n", $$1, $$2}'

# ============================================
# Production Commands
# ============================================

build: ## Build Docker images
	@echo "$(BLUE)Building Docker images...$(NC)"
	docker-compose build

up: ## Start all services
	@echo "$(GREEN)Starting services...$(NC)"
	docker-compose up -d
	@echo "$(GREEN)✓ Services started!$(NC)"
	@echo "UI: http://localhost:8080"
	@echo "API: http://localhost:3000"

down: ## Stop all services
	@echo "$(YELLOW)Stopping services...$(NC)"
	docker-compose down
	@echo "$(GREEN)✓ Services stopped$(NC)"

restart: ## Restart all services
	@echo "$(YELLOW)Restarting services...$(NC)"
	docker-compose restart
	@echo "$(GREEN)✓ Services restarted$(NC)"

logs: ## View logs (use 'make logs service=app' for specific service)
	@if [ -z "$(service)" ]; then \
		docker-compose logs -f; \
	else \
		docker-compose logs -f $(service); \
	fi

ps: ## Show running containers
	@docker-compose ps

# ============================================
# Development Commands
# ============================================

dev: ## Start development environment with hot reload
	@echo "$(BLUE)Starting development environment...$(NC)"
	docker-compose -f docker-compose.dev.yml up -d
	@echo "$(GREEN)✓ Development environment started!$(NC)"
	@echo "UI: http://localhost:8080"
	@echo "API: http://localhost:3000"
	@echo "pgAdmin: http://localhost:5050"

dev-down: ## Stop development environment
	@echo "$(YELLOW)Stopping development environment...$(NC)"
	docker-compose -f docker-compose.dev.yml down

dev-logs: ## View development logs
	docker-compose -f docker-compose.dev.yml logs -f

# ============================================
# Database Commands
# ============================================

db-migrate: ## Run database migrations
	@echo "$(BLUE)Running database migrations...$(NC)"
	docker-compose exec app npx prisma db push --schema=./schemas/prisma-schema.prisma
	@echo "$(GREEN)✓ Migrations complete$(NC)"

db-studio: ## Open Prisma Studio
	@echo "$(BLUE)Opening Prisma Studio...$(NC)"
	docker-compose exec app npx prisma studio --schema=./schemas/prisma-schema.prisma

db-shell: ## Access PostgreSQL shell
	docker-compose exec postgres psql -U memoryuser -d memory_engine

db-backup: ## Backup database to file
	@echo "$(BLUE)Backing up database...$(NC)"
	@mkdir -p backups
	docker-compose exec -T postgres pg_dump -U memoryuser memory_engine > backups/backup_$$(date +%Y%m%d_%H%M%S).sql
	@echo "$(GREEN)✓ Backup created in backups/$(NC)"

db-restore: ## Restore database from file (use 'make db-restore file=backup.sql')
	@if [ -z "$(file)" ]; then \
		echo "$(RED)Error: Please specify file, e.g., 'make db-restore file=backup.sql'$(NC)"; \
		exit 1; \
	fi
	@echo "$(YELLOW)Restoring database from $(file)...$(NC)"
	docker-compose exec -T postgres psql -U memoryuser memory_engine < $(file)
	@echo "$(GREEN)✓ Database restored$(NC)"

db-reset: ## Reset database (⚠️  deletes all data)
	@echo "$(RED)⚠️  WARNING: This will delete all data!$(NC)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		docker-compose exec app npx prisma db push --schema=./schemas/prisma-schema.prisma --force-reset; \
		echo "$(GREEN)✓ Database reset$(NC)"; \
	else \
		echo "$(YELLOW)Cancelled$(NC)"; \
	fi

# ============================================
# Application Commands
# ============================================

shell: ## Access application shell
	docker-compose exec app sh

test: ## Run tests
	@echo "$(BLUE)Running tests...$(NC)"
	docker-compose exec app npm test

test-coverage: ## Run tests with coverage
	@echo "$(BLUE)Running tests with coverage...$(NC)"
	docker-compose exec app npm run test:coverage

lint: ## Run linter
	docker-compose exec app npm run lint

# ============================================
# Utility Commands
# ============================================

clean: ## Remove all containers, volumes, and images
	@echo "$(RED)⚠️  WARNING: This will remove all containers, volumes, and images!$(NC)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		docker-compose down -v --rmi all; \
		echo "$(GREEN)✓ Cleaned up$(NC)"; \
	else \
		echo "$(YELLOW)Cancelled$(NC)"; \
	fi

prune: ## Prune unused Docker resources
	@echo "$(YELLOW)Pruning unused Docker resources...$(NC)"
	docker system prune -f
	@echo "$(GREEN)✓ Pruned$(NC)"

health: ## Check service health
	@echo "$(BLUE)Checking service health...$(NC)"
	@echo ""
	@echo "$(GREEN)App:$(NC)"
	@curl -s http://localhost:3000/api/health || echo "$(RED)✗ App not responding$(NC)"
	@echo ""
	@echo "$(GREEN)Database:$(NC)"
	@docker-compose exec postgres pg_isready -U memoryuser || echo "$(RED)✗ Database not ready$(NC)"
	@echo ""
	@echo "$(GREEN)UI:$(NC)"
	@curl -s -o /dev/null -w "%{http_code}" http://localhost:8080 | grep -q "200" && echo "$(GREEN)✓ UI responding$(NC)" || echo "$(RED)✗ UI not responding$(NC)"

stats: ## Show Docker stats
	docker stats --no-stream

update: ## Update and rebuild
	@echo "$(BLUE)Updating application...$(NC)"
	git pull
	docker-compose down
	docker-compose build --no-cache
	docker-compose up -d
	@$(MAKE) db-migrate
	@echo "$(GREEN)✓ Update complete$(NC)"

# ============================================
# Setup Commands
# ============================================

setup: ## Initial setup (copy env, build, start)
	@echo "$(BLUE)Setting up Personal Memory Engine...$(NC)"
	@if [ ! -f .env ]; then \
		cp .env.docker .env; \
		echo "$(YELLOW)⚠️  Please edit .env and add your OPENAI_API_KEY$(NC)"; \
		echo "$(YELLOW)Then run 'make up' to start the services$(NC)"; \
	else \
		echo "$(GREEN)✓ .env already exists$(NC)"; \
		$(MAKE) build; \
		$(MAKE) up; \
		sleep 5; \
		$(MAKE) db-migrate; \
		echo "$(GREEN)✓ Setup complete!$(NC)"; \
		echo "UI: http://localhost:8080"; \
		echo "API: http://localhost:3000"; \
	fi

prod: ## Deploy to production
	@echo "$(BLUE)Deploying to production...$(NC)"
	@if [ ! -f .env ]; then \
		echo "$(RED)Error: .env file not found$(NC)"; \
		exit 1; \
	fi
	docker-compose build --no-cache
	docker-compose up -d
	@$(MAKE) db-migrate
	@echo "$(GREEN)✓ Production deployment complete$(NC)"

# ============================================
# Monitoring Commands
# ============================================

logs-app: ## View app logs
	docker-compose logs -f app

logs-db: ## View database logs
	docker-compose logs -f postgres

logs-nginx: ## View nginx logs
	docker-compose logs -f nginx

monitor: ## Monitor all services (requires tmux)
	@command -v tmux >/dev/null 2>&1 || { echo "$(RED)tmux is required but not installed$(NC)"; exit 1; }
	tmux new-session -d -s memory-engine
	tmux split-window -h
	tmux split-window -v
	tmux select-pane -t 0
	tmux send-keys "docker-compose logs -f app" C-m
	tmux select-pane -t 1
	tmux send-keys "docker-compose logs -f postgres" C-m
	tmux select-pane -t 2
	tmux send-keys "docker stats" C-m
	tmux attach-session -t memory-engine
