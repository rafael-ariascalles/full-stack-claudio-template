# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Full Stack FastAPI template with React frontend, PostgreSQL database, and Docker Compose orchestration. The stack uses modern Python and TypeScript tooling for a production-ready web application.

## Tech Stack

### Backend
- **FastAPI** with SQLModel ORM and Pydantic validation
- **PostgreSQL** database with Alembic migrations
- **JWT authentication** with secure password hashing
- **UV** for fast Python package management
- Testing with **Pytest** and coverage reporting
- Linting with **Ruff** and type checking with **MyPy**

### Frontend
- **React** with **TypeScript** and **Vite**
- **Chakra UI** component library with dark mode support
- **TanStack Query** for data fetching and **TanStack Router** for routing
- **OpenAPI client generation** from backend schema
- Testing with **Playwright** for E2E tests
- Linting with **Biome**

## Development Commands

### Quick Start
```bash
# Using Makefile (recommended)
make up          # Start all services
make urls        # Display all service URLs
make help        # See all available commands

# Or using Docker Compose directly
docker compose watch

# Access the services:
# - Frontend: http://localhost:5173
# - Backend API: http://localhost:8000
# - API Docs: http://localhost:8000/docs
# - Adminer (DB): http://localhost:8080
# - Mailcatcher: http://localhost:1080
```

### Backend Development

```bash
# Using Makefile
make backend-test        # Run tests
make backend-lint        # Run linting
make backend-typecheck   # Run type checking
make backend-shell       # Enter container shell
make backend-migrate     # Apply migrations
make backend-migrations name="Description"  # Create new migration

# Or manually
cd backend
uv sync
source .venv/bin/activate
fastapi dev app/main.py
```

### Frontend Development

```bash
# Using Makefile
make frontend-dev            # Run dev server
make frontend-build          # Build for production
make frontend-lint           # Run linting
make frontend-test           # Run E2E tests
make frontend-generate-client  # Generate API client

# Or manually
cd frontend
npm run dev
```

### Testing

```bash
# Using Makefile
make test           # Run all tests
make backend-test   # Backend tests only
make frontend-test  # Frontend E2E tests

# Generate test coverage
make backend-test-local  # Requires activated venv
```

## Architecture

### Backend Structure
- `/backend/app/api/` - API route handlers organized by version
- `/backend/app/core/` - Core utilities (auth, config, database, security)
- `/backend/app/models.py` - SQLModel database models
- `/backend/app/crud.py` - Database CRUD operations
- `/backend/app/alembic/` - Database migrations
- `/backend/app/email-templates/` - MJML email templates

### Frontend Structure
- `/frontend/src/routes/` - Page components and routing
- `/frontend/src/components/` - Reusable UI components
- `/frontend/src/client/` - Generated OpenAPI client
- `/frontend/src/hooks/` - Custom React hooks

### Key Patterns
- **Authentication**: JWT tokens stored in localStorage, handled via React context
- **API Client**: Auto-generated TypeScript client from OpenAPI schema
- **Database**: Alembic migrations for schema changes, SQLModel for ORM
- **Testing**: Isolated test database, fixtures for common test data
- **Docker**: Multi-stage builds, development overrides, health checks

## Important Configuration

### Environment Variables
Key variables that must be set (found in `.env`):
- `SECRET_KEY` - JWT signing key (generate with `python -c "import secrets; print(secrets.token_urlsafe(32))"`)
- `FIRST_SUPERUSER_PASSWORD` - Initial admin password
- `POSTGRES_PASSWORD` - Database password
- `DOMAIN` - Base domain for services (use `localhost.tiangolo.com` for local subdomain testing)

### Docker Compose Services
- `db` - PostgreSQL database
- `backend` - FastAPI application
- `frontend` - React application
- `adminer` - Database web UI
- `prestart` - Database initialization and migrations

## Deployment Notes

### Local Development
Services are accessed directly via localhost ports without any reverse proxy:
- Backend: http://localhost:8000
- Frontend: http://localhost:5173
- Database Admin: http://localhost:8080

### Production Kubernetes
Services can be exposed through various gateway solutions:
- **Istio**: Service mesh with VirtualService and Gateway resources
- **Kgateway**: Kubernetes Gateway API with HTTPRoute resources
- **Kong**: API Gateway with Ingress or Gateway API resources

Database migrations run automatically via the prestart service.
See `deployment.md` for detailed production setup.

## Common Tasks

### Add a new API endpoint
1. Add route handler in `/backend/app/api/`
2. Add models/schemas if needed in `/backend/app/models.py`
3. Add CRUD operations in `/backend/app/crud.py`
4. Run `./scripts/generate-client.sh` to update frontend client
5. Write tests in `/backend/tests/`

### Modify database schema
1. Update models in `/backend/app/models.py`
2. Generate migration: `docker compose exec backend alembic revision --autogenerate -m "Description"`
3. Apply migration: `docker compose exec backend alembic upgrade head`
4. Commit migration files in `/backend/app/alembic/versions/`

### Update frontend API integration
1. Ensure backend changes are complete
2. Run `./scripts/generate-client.sh`
3. Update React components to use new client methods
4. Test with `npm run dev`