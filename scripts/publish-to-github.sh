#!/usr/bin/env bash
# scripts/publish-to-github.sh
# Publishes each plugin and the prism theme to their individual GitHub repos
# using git subtree split (preserves commit history per subdirectory).
#
# Usage:
#   ./scripts/publish-to-github.sh              # push latest main to all repos
#   ./scripts/publish-to-github.sh --tag v1.0.0 # push + create GitHub releases
#   ./scripts/publish-to-github.sh --dry-run    # test the splits without pushing
#
# Prerequisites:
#   - git remote add github-git-mirror  git@github.com:ibaou-dev/redmine_git_mirror.git
#   - git remote add github-kanban      git@github.com:ibaou-dev/redmine_kanban.git
#   - git remote add github-prism       git@github.com:ibaou-dev/redmine-theme-prism.git
#     (the script will add these remotes automatically on first run)
#   - For --tag: gh CLI must be installed and authenticated (gh auth login)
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

# ── Auth token ───────────────────────────────────────────────────────────────
# Use GH_TOKEN if set (gh CLI), otherwise fall back to git credential helper
GH_TOKEN="${GH_TOKEN:-$(gh auth token 2>/dev/null || true)}"
if [ -n "$GH_TOKEN" ]; then
  AUTH_PREFIX="https://x-access-token:${GH_TOKEN}@"
else
  AUTH_PREFIX="https://"
fi

# ── Remotes ──────────────────────────────────────────────────────────────────

declare -A REMOTES=(
  [github-git-mirror]="${AUTH_PREFIX}github.com/ibaou-dev/redmine_git_mirror.git"
  [github-kanban]="${AUTH_PREFIX}github.com/ibaou-dev/redmine_kanban.git"
  [github-prism]="${AUTH_PREFIX}github.com/ibaou-dev/redmine-theme-prism.git"
)

for remote in "${!REMOTES[@]}"; do
  if ! git remote get-url "$remote" &>/dev/null; then
    echo "Adding remote $remote -> ${REMOTES[$remote]}"
    git remote add "$remote" "${REMOTES[$remote]}"
  fi
done

# ── Helper ────────────────────────────────────────────────────────────────────

push_subtree() {
  local prefix="$1"
  local remote="$2"
  local split_branch="split/$(basename "$prefix")"

  echo ""
  echo "── $prefix → $remote ────────────────────────────────"
  echo "  Splitting subtree..."
  git subtree split --prefix="$prefix" -b "$split_branch"

  if $DRY_RUN; then
    echo "  [dry-run] would push $split_branch to $remote:main"
  else
    echo "  Pushing to $remote..."
    git push "$remote" "$split_branch:main" --force
    if [ -n "$TAG" ]; then
      echo "  Creating GitHub release $TAG on $remote..."
      gh release create "$TAG" --repo "ibaou-dev/$(git remote get-url "$remote" | sed 's/.*ibaou-dev\///' | sed 's/\.git//')" \
        --title "$TAG" --notes "Release $TAG" || echo "  (release may already exist)"
    fi
  fi

  git branch -D "$split_branch"
  echo "  Done."
}

# ── git_mirror ────────────────────────────────────────────────────────────────
push_subtree "plugins/redmine_git_mirror" "github-git-mirror"

# ── kanban ────────────────────────────────────────────────────────────────────
push_subtree "plugins/redmine_kanban" "github-kanban"

# ── prism (combined theme + plugin) ──────────────────────────────────────────
echo ""
echo "── prism (combined) → github-prism ──────────────────"
bash "$REPO_ROOT/scripts/publish-prism.sh" ${TAG:+--tag "$TAG"} $($DRY_RUN && echo --dry-run || true)

echo ""
echo "All done."
if [ -n "$TAG" ]; then
  echo "  Tagged: $TAG"
fi
