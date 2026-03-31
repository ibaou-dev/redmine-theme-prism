#!/usr/bin/env bash
# scripts/devcontainer-init.sh
# Post-create initialization script for DevContainer (.devcontainer/devcontainer.json).
# Runs inside the container after the devcontainer is created.
set -euo pipefail

echo "=== DevContainer post-create init ==="

# Note: solargraph and rubocop are pre-installed as system gems in the devcontainer image.
# Note: Playwright e2e tests run from the HOST via `make test` — not inside the container.

# Wait for postgres to be healthy (sibling container).
# pg_isready is not in the redmine image; use a TCP check via bash instead.
echo "Waiting for PostgreSQL..."
until bash -c 'echo > /dev/tcp/postgres/5432' 2>/dev/null; do
  sleep 2
done
echo "  PostgreSQL is ready."

# Run migrations
echo "Running migrations..."
bundle exec rake db:migrate RAILS_ENV=development
bundle exec rake redmine:plugins:migrate RAILS_ENV=development

# Seed default data
echo "Seeding default data..."
bundle exec rake db:seed RAILS_ENV=development 2>&1 || echo "  Seed already applied."

echo ""
echo "=== DevContainer ready ==="
echo "  Redmine: http://localhost:4001"
echo "  Credentials: see .agents/notes/login_credentials.md"
