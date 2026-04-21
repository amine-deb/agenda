.PHONY: help up down logs ps build push-images test lint format clean

DOCKER_COMPOSE := docker-compose
GO := go
DOCKER_REPO := https://github.com/amine-deb/agenda.git
VERSION := latest

help:
	@echo "Agenda - Smart Calendar"
	@echo "======================="
	@echo ""
	@echo "Available commands:"
	@echo "  make up              - Start all containers"
	@echo "  make down            - Stop all containers"
	@echo "  make build           - Build images without starting"
	@echo "  make logs            - View logs from all containers"
	@echo "  make ps              - Show running containers status"
	@echo "  make clean           - Remove all containers, volumes, cache"
	@echo "  make test            - Run backend tests"
	@echo "  make lint            - Run linters"
	@echo "  make format          - Format code"
	@echo "  make migrate         - Run database migrations"
	@echo "  make seed            - Seed database with sample data"
	@echo "  make backend-shell   - Open backend container shell"
	@echo "  make db-shell        - Open PostgreSQL shell"
	@echo "  make push-images     - Push images to Docker registry"
	@echo "  make prod-up         - Deploy to production"
	@echo "  make prod-down       - Stop production containers"

# ──────────────────────────────────────────────────────────────────────
# Docker Compose Commands
# ──────────────────────────────────────────────────────────────────────

up:
	$(DOCKER_COMPOSE) up -d
	@echo "✅ Services started. Access at:"
	@echo "   Frontend: http://localhost"
	@echo "   API: http://localhost/api/v1"
	@echo "   Docs: $(PWD)/README.md"

down:
	$(DOCKER_COMPOSE) down
	@echo "✅ Services stopped"

build:
	$(DOCKER_COMPOSE) build
	@echo "✅ Images built"

ps:
	$(DOCKER_COMPOSE) ps

logs:
	$(DOCKER_COMPOSE) logs -f

logs-backend:
	$(DOCKER_COMPOSE) logs -f backend

logs-frontend:
	$(DOCKER_COMPOSE) logs -f frontend

logs-postgres:
	$(DOCKER_COMPOSE) logs -f postgres

logs-memcached:
	$(DOCKER_COMPOSE) logs -f memcached

# ──────────────────────────────────────────────────────────────────────
# Database Operations
# ──────────────────────────────────────────────────────────────────────

migrate:
	$(DOCKER_COMPOSE) up postgres -d
	@sleep 5
	$(DOCKER_COMPOSE) exec postgres psql -U agenda_user -d agenda -f /docker-entrypoint-initdb.d/001_init.sql
	@echo "✅ Migrations completed"

seed:
	@echo "📝 Seeding database with sample data..."
	@# Add your seed script here

db-shell:
	$(DOCKER_COMPOSE) exec postgres psql -U agenda_user -d agenda

db-backup:
	@mkdir -p ./backups
	$(DOCKER_COMPOSE) exec -T postgres pg_dump -U agenda_user agenda > ./backups/backup-$$(date +%Y%m%d-%H%M%S).sql
	@echo "✅ Database backed up to ./backups/"

db-restore:
	@read -p "Enter backup file path: " file; \
	$(DOCKER_COMPOSE) exec -T postgres psql -U agenda_user agenda < $$file
	@echo "✅ Database restored"

# ──────────────────────────────────────────────────────────────────────
# Backend Operations
# ──────────────────────────────────────────────────────────────────────

backend-shell:
	$(DOCKER_COMPOSE) exec backend /bin/sh

backend-test:
	cd backend && $(GO) test -v -race -coverprofile=coverage.out ./...

backend-lint:
	cd backend && golangci-lint run ./...

backend-fmt:
	cd backend && $(GO) fmt ./...
	cd backend && goimports -w .

# ──────────────────────────────────────────────────────────────────────
# Frontend Operations
# ──────────────────────────────────────────────────────────────────────

frontend-shell:
	$(DOCKER_COMPOSE) exec frontend /bin/sh

frontend-logs:
	$(DOCKER_COMPOSE) logs -f frontend

# ──────────────────────────────────────────────────────────────────────
# Testing & Linting
# ──────────────────────────────────────────────────────────────────────

test: backend-test
	@echo "✅ Tests passed"

lint: backend-lint
	@echo "✅ Linting complete"

format: backend-fmt
	@echo "✅ Code formatted"

# ──────────────────────────────────────────────────────────────────────
# Docker Registry Operations
# ──────────────────────────────────────────────────────────────────────

push-images:
	docker tag agenda:backend $(DOCKER_REPO)/agenda-backend:$(VERSION)
	docker tag agenda:frontend $(DOCKER_REPO)/agenda-frontend:$(VERSION)
	docker push $(DOCKER_REPO)/agenda-backend:$(VERSION)
	docker push $(DOCKER_REPO)/agenda-frontend:$(VERSION)
	@echo "✅ Images pushed to registry"

# ──────────────────────────────────────────────────────────────────────
# Production Deployment
# ──────────────────────────────────────────────────────────────────────

prod-up:
	$(DOCKER_COMPOSE) -f docker-compose.yml up -d
	@echo "✅ Production environment started"

prod-down:
	$(DOCKER_COMPOSE) -f docker-compose.yml down
	@echo "✅ Production environment stopped"

prod-logs:
	$(DOCKER_COMPOSE) -f docker-compose.yml logs -f

# ──────────────────────────────────────────────────────────────────────
# Cleanup
# ──────────────────────────────────────────────────────────────────────

clean:
	$(DOCKER_COMPOSE) down -v
	rm -rf ./backups/*.sql
	rm -f backend/coverage.out
	@echo "✅ Cleaned up all containers, volumes, and temporary files"

clean-images:
	docker rmi agenda:backend agenda:frontend
	docker image prune -f
	@echo "✅ Docker images removed"

# ──────────────────────────────────────────────────────────────────────
# Health Checks
# ──────────────────────────────────────────────────────────────────────

health:
	@echo "Checking service health..."
	@curl -s http://localhost:8080/health | jq . || echo "❌ Backend not responding"
	@curl -s http://localhost/ | head -n 5 || echo "❌ Frontend not responding"
	@echo "✅ Health check complete"

# ──────────────────────────────────────────────────────────────────────
# Development Setup
# ──────────────────────────────────────────────────────────────────────

setup: build up migrate seed
	@echo "✅ Development environment ready!"
	@echo "   Visit http://localhost to get started"

install-hooks:
	@echo "Installing git hooks..."
	@mkdir -p .git/hooks
	@echo '#!/bin/sh' > .git/hooks/pre-commit
	@echo 'make format lint' >> .git/hooks/pre-commit
	@chmod +x .git/hooks/pre-commit
	@echo "✅ Git hooks installed"
