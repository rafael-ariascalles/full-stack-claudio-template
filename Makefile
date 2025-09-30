.PHONY: help
help: ## Display this help message
	@echo "Full Stack FastAPI Template - Available Commands"
	@echo "================================================"
	@echo ""
	@awk 'BEGIN {FS = ":.*##"; printf "\033[36m%-30s\033[0m %s\n", "Command", "Description"} /^[a-zA-Z_-]+:.*?##/ { printf "\033[32m%-30s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

# ============================================================================
# BASIC COMMANDS
# ============================================================================

.PHONY: up
up: ## Start all services with docker compose
	docker compose up -d

.PHONY: down
down: ## Stop and remove all containers
	docker compose down

.PHONY: restart
restart: down up ## Restart all services

.PHONY: logs
logs: ## View logs for all services
	docker compose logs -f

.PHONY: ps
ps: ## Show running containers
	docker compose ps

.PHONY: build
build: ## Rebuild all Docker images
	docker compose build

.PHONY: clean
clean: ## Remove all containers, networks, volumes (WARNING: destroys data)
	docker compose down -v --remove-orphans

# ============================================================================
# BACKEND COMMANDS
# ============================================================================

.PHONY: backend-test
backend-test: ## Run backend tests
	docker compose exec backend bash scripts/tests-start.sh

.PHONY: backend-test-local
backend-test-local: ## Run backend tests locally (requires activated venv)
	cd backend && coverage run -m pytest tests/ && coverage report

.PHONY: backend-lint
backend-lint: ## Run ruff linting on backend code
	docker compose exec backend ruff check .

.PHONY: backend-lint-fix
backend-lint-fix: ## Run ruff linting with auto-fix
	docker compose exec backend ruff check --fix .

.PHONY: backend-format
backend-format: ## Format backend code with ruff
	docker compose exec backend ruff format .

.PHONY: backend-typecheck
backend-typecheck: ## Run mypy type checking
	docker compose exec backend mypy app

.PHONY: backend-shell
backend-shell: ## Enter backend container shell
	docker compose exec backend bash

.PHONY: backend-migrations
backend-migrations: ## Create a new migration (usage: make backend-migrations name="add user table")
	docker compose exec backend alembic revision --autogenerate -m "$(name)"

.PHONY: backend-migrate
backend-migrate: ## Apply database migrations
	docker compose exec backend alembic upgrade head

.PHONY: backend-downgrade
backend-downgrade: ## Downgrade database by one migration
	docker compose exec backend alembic downgrade -1

.PHONY: backend-dev
backend-dev: ## Run backend locally (requires uv and activated venv)
	cd backend && fastapi dev app/main.py

.PHONY: backend-install
backend-install: ## Install backend dependencies locally
	cd backend && uv sync

# ============================================================================
# FRONTEND COMMANDS
# ============================================================================

.PHONY: frontend-dev
frontend-dev: ## Run frontend development server locally
	cd frontend && npm run dev

.PHONY: frontend-build
frontend-build: ## Build frontend for production
	cd frontend && npm run build

.PHONY: frontend-lint
frontend-lint: ## Run biome linting and formatting
	cd frontend && npm run lint

.PHONY: frontend-preview
frontend-preview: ## Preview production build locally
	cd frontend && npm run preview

.PHONY: frontend-test
frontend-test: ## Run Playwright E2E tests
	docker compose up -d --wait backend
	cd frontend && npx playwright test

.PHONY: frontend-test-ui
frontend-test-ui: ## Run Playwright tests in UI mode
	docker compose up -d --wait backend
	cd frontend && npx playwright test --ui

.PHONY: frontend-generate-client
frontend-generate-client: ## Generate TypeScript client from OpenAPI schema
	./scripts/generate-client.sh

.PHONY: frontend-install
frontend-install: ## Install frontend dependencies
	cd frontend && npm install

# ============================================================================
# DATABASE COMMANDS
# ============================================================================

.PHONY: db-shell
db-shell: ## Enter PostgreSQL shell
	docker compose exec db psql -U postgres -d app

.PHONY: db-reset
db-reset: ## Reset database (WARNING: destroys all data)
	docker compose down -v
	docker compose up -d db
	@echo "Waiting for database to be ready..."
	@sleep 5
	docker compose up prestart

.PHONY: db-backup
db-backup: ## Create database backup (saves to ./backups/)
	@mkdir -p backups
	docker compose exec db pg_dump -U postgres app > backups/backup-$$(date +%Y%m%d-%H%M%S).sql
	@echo "Backup created in backups/ directory"

.PHONY: db-restore
db-restore: ## Restore database from backup (usage: make db-restore file=backup.sql)
	docker compose exec -T db psql -U postgres -d app < $(file)

# ============================================================================
# UTILITY COMMANDS
# ============================================================================

.PHONY: generate-secret
generate-secret: ## Generate a secure secret key
	@python -c "import secrets; print(secrets.token_urlsafe(32))"

.PHONY: check-env
check-env: ## Check if .env file exists and has required variables
	@if [ ! -f .env ]; then \
		echo "ERROR: .env file not found. Copy .env.example to .env and configure it."; \
		echo "Run: make create-env"; \
		exit 1; \
	fi
	@echo "Checking required environment variables..."
	@grep -q "SECRET_KEY=" .env || echo "WARNING: SECRET_KEY not set"
	@grep -q "FIRST_SUPERUSER_PASSWORD=" .env || echo "WARNING: FIRST_SUPERUSER_PASSWORD not set"
	@grep -q "POSTGRES_PASSWORD=" .env || echo "WARNING: POSTGRES_PASSWORD not set"
	@echo "Environment check complete"

.PHONY: create-env
create-env: ## Create .env files from .env.example templates
	@echo "Creating environment files..."
	@if [ -f .env ]; then \
		echo "WARNING: Root .env file already exists. Not overwriting."; \
	else \
		cp .env.example .env; \
		echo "✓ Root .env file created from .env.example"; \
	fi
	@if [ -f frontend/.env ]; then \
		echo "WARNING: frontend/.env file already exists. Not overwriting."; \
	else \
		cp frontend/.env.example frontend/.env; \
		echo "✓ frontend/.env file created from frontend/.env.example"; \
	fi
	@echo ""
	@echo "Environment files ready. Please update the values before running the application:"
	@echo "  - .env (backend/docker configuration)"
	@echo "  - frontend/.env (frontend configuration)"

.PHONY: pre-commit
pre-commit: ## Run pre-commit hooks on all files
	cd backend && uv run pre-commit run --all-files

.PHONY: pre-commit-install
pre-commit-install: ## Install pre-commit hooks
	cd backend && uv run pre-commit install

# ============================================================================
# DEVELOPMENT SHORTCUTS
# ============================================================================

.PHONY: dev
dev: up ## Alias for 'make up' - start development environment

.PHONY: stop
stop: down ## Alias for 'make down' - stop all services

.PHONY: test
test: backend-test frontend-test ## Run all tests (backend and frontend)

.PHONY: lint
lint: backend-lint frontend-lint ## Run all linters

.PHONY: format
format: backend-format frontend-lint ## Format all code

# ============================================================================
# DOCKER COMPOSE PROFILES
# ============================================================================

.PHONY: up-backend
up-backend: ## Start only backend services (db, backend, adminer)
	docker compose up -d db adminer backend

.PHONY: up-frontend
up-frontend: ## Start only frontend service
	docker compose up -d frontend

.PHONY: up-minimal
up-minimal: ## Start minimal services (db and backend only)
	docker compose up -d db backend

.PHONY: up-no-email
up-no-email: ## Start all services except mailcatcher
	docker compose up -d db adminer backend frontend

# ============================================================================
# SERVICE URLS
# ============================================================================

.PHONY: urls
urls: ## Display all service URLs
	@echo "Service URLs (when running):"
	@echo "============================"
	@echo "Frontend:        http://localhost:5173"
	@echo "Backend API:     http://localhost:8000"
	@echo "API Docs:        http://localhost:8000/docs"
	@echo "API ReDoc:       http://localhost:8000/redoc"
	@echo "Adminer (DB):    http://localhost:8080"
	@echo "Mailcatcher:     http://localhost:1080"
	@echo "PostgreSQL:      localhost:5432"

# ============================================================================
# INITIAL SETUP
# ============================================================================

.PHONY: init
init: create-env check-env build backend-install frontend-install pre-commit-install ## Initial project setup
	@echo "Initial setup complete! Run 'make up' to start the development environment."

.PHONY: setup
setup: init up backend-migrate ## Complete setup: init + start services + run migrations
	@echo "Setup complete! Your development environment is ready."
	@echo ""
	@make urls