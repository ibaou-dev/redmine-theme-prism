#!/usr/bin/env bash
# install.sh — installs the Prism theme + companion plugin into a Redmine instance
# Usage: bash install.sh [redmine_root]
#   redmine_root defaults to the current directory
set -euo pipefail

REDMINE_ROOT="${1:-$(pwd)}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if [ ! -f "$REDMINE_ROOT/config/environment.rb" ]; then
  echo "ERROR: '$REDMINE_ROOT' does not look like a Redmine root (no config/environment.rb)."
  echo "Usage: bash install.sh /path/to/redmine"
  exit 1
fi

echo "Installing Prism theme to $REDMINE_ROOT/public/themes/prism ..."
mkdir -p "$REDMINE_ROOT/public/themes"
cp -r "$REPO_ROOT/theme/" "$REDMINE_ROOT/public/themes/prism"

echo "Installing redmine_prism plugin to $REDMINE_ROOT/plugins/redmine_prism ..."
mkdir -p "$REDMINE_ROOT/plugins"
cp -r "$REPO_ROOT/plugin/" "$REDMINE_ROOT/plugins/redmine_prism"

echo ""
echo "Done. Next steps:"
echo "  cd $REDMINE_ROOT"
echo "  bundle exec rake redmine:plugins:migrate NAME=redmine_prism RAILS_ENV=production"
echo "  touch tmp/restart.txt"
echo ""
echo "Then select 'Prism' under Administration > Settings > Display."
