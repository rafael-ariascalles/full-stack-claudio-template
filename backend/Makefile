.PHONY: help
help: ## Display this help message
	@echo "Backend Makefile - Available Commands"
	@echo "====================================="
	@echo ""
	@awk 'BEGIN {FS = ":.*##"; printf "\033[36m%-30s\033[0m %s\n", "Command", "Description"} /^[a-zA-Z_-]+:.*?##/ { printf "\033[32m%-30s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

# ============================================================================
# DEVELOPMENT
# ============================================================================

.PHONY: install
install: ## Install dependencies with uv
	uv sync

.PHONY: dev
dev: ## Run development server with hot reload
	uv run fastapi dev app/main.py

.PHONY: run
run: ## Run production server
	uv run fastapi run app/main.py

.PHONY: shell
shell: ## Start Python shell with app context
	uv run python

# ============================================================================
# DATABASE MIGRATIONS (Alembic)
# ============================================================================

.PHONY: migrate
migrate: ## Apply all pending migrations
	uv run alembic upgrade head

.PHONY: migration
migration: ## Create a new migration (usage: make migration name="add user table")
	@if [ -z "$(name)" ]; then \
		echo "Error: Please provide a migration name. Usage: make migration name=\"your migration name\""; \
		exit 1; \
	fi
	uv run alembic revision --autogenerate -m "$(name)"

.PHONY: migration-manual
migration-manual: ## Create empty migration for manual editing (usage: make migration-manual name="custom change")
	@if [ -z "$(name)" ]; then \
		echo "Error: Please provide a migration name. Usage: make migration-manual name=\"your migration name\""; \
		exit 1; \
	fi
	uv run alembic revision -m "$(name)"

.PHONY: migrate-down
migrate-down: ## Rollback one migration
	uv run alembic downgrade -1

.PHONY: migrate-history
migrate-history: ## Show migration history
	uv run alembic history

.PHONY: migrate-current
migrate-current: ## Show current migration revision
	uv run alembic current

.PHONY: migrate-check
migrate-check: ## Check if migrations are up to date
	uv run alembic check

.PHONY: migrate-heads
migrate-heads: ## Show all head revisions
	uv run alembic heads

.PHONY: migrate-reset
migrate-reset: ## Reset database (DANGER: drops all data)
	@echo "WARNING: This will drop all tables and data!"
	@echo "Press Ctrl+C to cancel, or Enter to continue..."
	@read confirm
	uv run alembic downgrade base
	uv run alembic upgrade head

# ============================================================================
# TESTING
# ============================================================================

.PHONY: test
test: ## Run all tests with coverage
	uv run bash scripts/test.sh

.PHONY: test-fast
test-fast: ## Run tests without coverage
	uv run pytest tests/

.PHONY: test-unit
test-unit: ## Run only unit tests
	uv run pytest tests/unit/

.PHONY: test-integration
test-integration: ## Run only integration tests
	uv run pytest tests/integration/

.PHONY: test-single
test-single: ## Run a single test (usage: make test-single test=test_users)
	uv run pytest tests/ -k $(test) -vv

.PHONY: coverage
coverage: ## Generate coverage report
	uv run coverage run -m pytest tests/
	uv run coverage report
	uv run coverage html

.PHONY: coverage-open
coverage-open: coverage ## Generate and open coverage report
	open htmlcov/index.html 2>/dev/null || xdg-open htmlcov/index.html 2>/dev/null || echo "Please open htmlcov/index.html manually"

# ============================================================================
# CODE QUALITY
# ============================================================================

.PHONY: lint
lint: ## Run ruff linter
	uv run ruff check .

.PHONY: lint-fix
lint-fix: ## Run ruff linter with auto-fix
	uv run ruff check --fix .

.PHONY: format
format: ## Format code with ruff
	uv run ruff format .

.PHONY: type
type: ## Run mypy type checking
	uv run mypy app

.PHONY: type-strict
type-strict: ## Run strict mypy type checking
	uv run mypy app --strict

.PHONY: quality
quality: lint type test ## Run all quality checks (lint, type, test)

.PHONY: pre-commit
pre-commit: ## Run pre-commit hooks
	uv run pre-commit run --all-files

.PHONY: pre-commit-install
pre-commit-install: ## Install pre-commit hooks
	uv run pre-commit install

# ============================================================================
# DATABASE UTILITIES
# ============================================================================

.PHONY: db-shell
db-shell: ## Open PostgreSQL shell (requires running database)
	docker compose exec db psql -U postgres -d app

.PHONY: db-backup
db-backup: ## Create database backup
	@mkdir -p backups
	docker compose exec db pg_dump -U postgres app > backups/backup-$$(date +%Y%m%d-%H%M%S).sql
	@echo "Backup created in backups/"

.PHONY: db-restore
db-restore: ## Restore database from backup (usage: make db-restore file=backup.sql)
	@if [ -z "$(file)" ]; then \
		echo "Error: Please provide a backup file. Usage: make db-restore file=backup.sql"; \
		exit 1; \
	fi
	docker compose exec -T db psql -U postgres -d app < $(file)

.PHONY: db-seed
db-seed: ## Seed database with initial data
	uv run python app/initial_data.py

.PHONY: db-reset-seed
db-reset-seed: migrate-reset db-seed ## Reset database and seed with initial data

# ============================================================================
# DOCKER COMMANDS (when running in Docker)
# ============================================================================

.PHONY: docker-test
docker-test: ## Run tests inside Docker container
	docker compose exec backend bash scripts/tests-start.sh

.PHONY: docker-migrate
docker-migrate: ## Run migrations inside Docker container
	docker compose exec backend alembic upgrade head

.PHONY: docker-migration
docker-migration: ## Create migration inside Docker container (usage: make docker-migration name="add table")
	@if [ -z "$(name)" ]; then \
		echo "Error: Please provide a migration name. Usage: make docker-migration name=\"your migration name\""; \
		exit 1; \
	fi
	docker compose exec backend alembic revision --autogenerate -m "$(name)"

.PHONY: docker-shell
docker-shell: ## Enter backend container shell
	docker compose exec backend bash

.PHONY: docker-logs
docker-logs: ## Show backend container logs
	docker compose logs -f backend

# ============================================================================
# UTILITIES
# ============================================================================

.PHONY: clean
clean: ## Clean up cache files
	find . -type d -name "__pycache__" -exec rm -r {} + 2>/dev/null || true
	find . -type f -name "*.pyc" -delete
	rm -rf .pytest_cache
	rm -rf .mypy_cache
	rm -rf htmlcov
	rm -rf .coverage
	rm -rf .ruff_cache

.PHONY: requirements
requirements: ## Export requirements (for compatibility)
	uv pip compile pyproject.toml -o requirements.txt

.PHONY: update
update: ## Update dependencies
	uv sync --upgrade

.PHONY: show-config
show-config: ## Show current configuration
	uv run python -c "from app.core.config import settings; import json; print(json.dumps({k: str(v) for k, v in settings.model_dump().items() if 'password' not in k.lower() and 'secret' not in k.lower()}, indent=2))"

# ============================================================================
# PROJECT INITIALIZATION
# ============================================================================

.PHONY: init
init: install pre-commit-install ## Initialize project for development
	@echo "Backend initialized! Run 'make dev' to start the development server."

.PHONY: init-db
init-db: migrate db-seed ## Initialize database with migrations and seed data
	@echo "Database initialized with migrations and seed data!"

.PHONY: status
status: ## Check project status
	@echo "=== Python Environment ==="
	@uv run python --version
	@echo ""
	@echo "=== Dependencies ==="
	@uv pip list | head -10
	@echo ""
	@echo "=== Database ==="
	@uv run alembic current 2>/dev/null || echo "Database not connected"
	@echo ""
	@echo "=== Code Quality ==="
	@uv run ruff check . --exit-zero --statistics