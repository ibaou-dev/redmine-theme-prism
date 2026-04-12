#!/usr/bin/env bash
# scripts/publish-prism.sh
# Publishes the combined Prism theme + plugin to ibaou-dev/redmine-theme-prism.
#
# The published repo has this structure:
#   plugin/   ← contents of plugins/redmine_prism/
#   theme/    ← contents of themes/prism/
#   README.md ← from plugins/redmine_prism/README.md
#   LICENSE   ← from plugins/redmine_prism/LICENSE
#   CHANGELOG.md (if present)
#
# Because the source spans two monorepo subdirectories, we cannot use a simple
# git subtree split. Instead we build a clean export in a temp worktree and
# push it to the GitHub remote (history is not preserved for the combined repo).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

TAG=""
DRY_RUN=false

for arg in "$@"; do
  case "$arg" in
    --tag=*) TAG="${arg#--tag=}" ;;
    --tag)   shift; TAG="${1:-}" ;;
    --dry-run) DRY_RUN=true ;;
  esac
done

REMOTE="github-prism"
GH_TOKEN="${GH_TOKEN:-$(gh auth token 2>/dev/null || true)}"
if [ -n "$GH_TOKEN" ]; then
  REMOTE_URL="https://x-access-token:${GH_TOKEN}@github.com/ibaou-dev/redmine-theme-prism.git"
else
  REMOTE_URL="https://github.com/ibaou-dev/redmine-theme-prism.git"
fi
TMPDIR_EXPORT="$(mktemp -d)"

cleanup() { rm -rf "$TMPDIR_EXPORT"; }
trap cleanup EXIT

echo "  Building combined export in $TMPDIR_EXPORT ..."

# Copy plugin and theme into the combined layout
cp -r "$REPO_ROOT/plugins/redmine_prism/"   "$TMPDIR_EXPORT/plugin"
cp -r "$REPO_ROOT/themes/prism/"            "$TMPDIR_EXPORT/theme"

# Top-level docs from the plugin directory (they describe the combined package)
cp "$REPO_ROOT/plugins/redmine_prism/README.md"  "$TMPDIR_EXPORT/README.md"
cp "$REPO_ROOT/plugins/redmine_prism/LICENSE"    "$TMPDIR_EXPORT/LICENSE"
[ -f "$REPO_ROOT/plugins/redmine_prism/CHANGELOG.md" ] && \
  cp "$REPO_ROOT/plugins/redmine_prism/CHANGELOG.md" "$TMPDIR_EXPORT/CHANGELOG.md" || true

# ── Init a git repo in the temp dir ──────────────────────────────────────────
cd "$TMPDIR_EXPORT"
git init -q
git config user.name  "$(git -C "$REPO_ROOT" config user.name)"
git config user.email "$(git -C "$REPO_ROOT" config user.email)"

git add -A
MONOREPO_SHA="$(git -C "$REPO_ROOT" rev-parse --short HEAD)"
git commit -q -m "release: publish combined prism theme+plugin (monorepo $MONOREPO_SHA)"

if $DRY_RUN; then
  echo "  [dry-run] would force-push to $REMOTE_URL"
  git log --oneline
  echo "  Files:"
  git ls-files | head -30
else
  echo "  Pushing to github.com/ibaou-dev/redmine-theme-prism ..."
  git push "$REMOTE_URL" HEAD:main --force

  if [ -n "$TAG" ]; then
    echo "  Creating GitHub release $TAG ..."
    gh release create "$TAG" --repo "ibaou-dev/redmine-theme-prism" \
      --title "$TAG" --notes "Release $TAG" || echo "  (release may already exist)"
  fi
fi

echo "  Prism publish done."
