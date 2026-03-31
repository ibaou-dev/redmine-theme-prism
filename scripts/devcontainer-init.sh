#!/usr/bin/env bash
# scripts/devcontainer-init.sh
# Post-create initialization script for DevContainer (.devcontainer/devcontainer.json).
# Runs inside the container after the devcontainer is created.
set -euo pipefail

echo "=== DevContainer post-create init ==="

# Install Playwright browsers (only if npm is available — not in the base Redmine image)
if [ -d /workspace/e2e ] && command -v npm &>/dev/null; then
  echo "Installing Playwright browsers..."
  cd /workspace/e2e
  npm install
  npx playwright install --with-deps chromium
  cd /workspace
else
  echo "Skipping Playwright install (npm not available in this image — run e2e tests from the host)."
fi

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
