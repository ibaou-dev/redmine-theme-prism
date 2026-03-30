#!/usr/bin/env bash
# scripts/devcontainer-init.sh
# Post-create initialization script for DevContainer (.devcontainer/devcontainer.json).
# Runs inside the container after the devcontainer is created.
set -euo pipefail

echo "=== DevContainer post-create init ==="

# Install Playwright browsers (e2e tests)
if [ -d /workspace/e2e ]; then
  echo "Installing Playwright browsers..."
  cd /workspace/e2e
  npm install
  npx playwright install --with-deps chromium
  cd /workspace
fi

# Wait for postgres to be healthy (sibling container)
echo "Waiting for PostgreSQL..."
until pg_isready -h postgres -U redmine -d redmine 2>/dev/null; do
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
