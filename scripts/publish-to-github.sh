#!/usr/bin/env bash
# scripts/publish-to-github.sh
# Publishes one or more plugins/themes from this monorepo to their individual
# GitHub repositories using git subtree split (preserves per-directory history).
#
# Each plugin/theme is versioned independently — the version is read from its
# own init.rb (or version.rb) unless overridden with --tag.
#
# Usage:
#   ./scripts/publish-to-github.sh --plugin kanban            # push + release kanban only
#   ./scripts/publish-to-github.sh --plugin git-mirror        # push + release git_mirror only
#   ./scripts/publish-to-github.sh --plugin prism             # push + release prism only
#   ./scripts/publish-to-github.sh --all                      # push + release all
#   ./scripts/publish-to-github.sh --plugin kanban --tag v1.2.0  # override version tag
#   ./scripts/publish-to-github.sh --plugin kanban --dry-run  # test without pushing
#
# Prerequisites:
#   - gh CLI installed and authenticated (gh auth login)
#   - Internet access to github.com
#   (Remotes are added automatically on first run)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

# ── Argument parsing ─────────────────────────────────────────────────────────

TAG=""
DRY_RUN=false
TARGETS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --tag=*)    TAG="${1#--tag=}"; shift ;;
    --tag)      TAG="${2:-}"; shift 2 ;;
    --dry-run)  DRY_RUN=true; shift ;;
    --all)      TARGETS=(kanban git-mirror prism); shift ;;
    --plugin=*) TARGETS+=("${1#--plugin=}"); shift ;;
    --plugin)   TARGETS+=("${2:-}"); shift 2 ;;
    *) echo "Unknown argument: $1"; exit 1 ;;
  esac
done

if [[ ${#TARGETS[@]} -eq 0 ]]; then
  echo "Error: specify a target with --plugin <name> or --all"
  echo ""
  echo "Available plugins: kanban, git-mirror, prism"
  echo "Examples:"
  echo "  $0 --plugin kanban"
  echo "  $0 --plugin kanban --tag v1.2.0"
  echo "  $0 --all"
  exit 1
fi

# ── Plugin registry ───────────────────────────────────────────────────────────
# Each entry: PREFIX  REMOTE_NAME  GH_REPO  VERSION_FILE
# VERSION_FILE is used to auto-detect the version when --tag is not provided.

declare -A PREFIX=(
  [kanban]="plugins/redmine_kanban"
  [git-mirror]="plugins/redmine_git_mirror"
  [prism]="COMBINED"   # prism spans two dirs; handled separately by publish-prism.sh
)

declare -A REMOTE_NAME=(
  [kanban]="github-kanban"
  [git-mirror]="github-git-mirror"
  [prism]="github-prism"
)

declare -A GH_REPO=(
  [kanban]="ibaou-dev/redmine_kanban"
  [git-mirror]="ibaou-dev/redmine_git_mirror"
  [prism]="ibaou-dev/redmine-theme-prism"
)

declare -A VERSION_FILE=(
  [kanban]="plugins/redmine_kanban/init.rb"
  [git-mirror]="plugins/redmine_git_mirror/init.rb"
  [prism]="plugins/redmine_prism/init.rb"
)

# ── Auth token ───────────────────────────────────────────────────────────────

GH_TOKEN="${GH_TOKEN:-$(gh auth token 2>/dev/null || true)}"
if [ -n "$GH_TOKEN" ]; then
  AUTH_PREFIX="https://x-access-token:${GH_TOKEN}@"
else
  AUTH_PREFIX="https://"
fi

declare -A REMOTE_URL=(
  [github-kanban]="${AUTH_PREFIX}github.com/ibaou-dev/redmine_kanban.git"
  [github-git-mirror]="${AUTH_PREFIX}github.com/ibaou-dev/redmine_git_mirror.git"
  [github-prism]="${AUTH_PREFIX}github.com/ibaou-dev/redmine-theme-prism.git"
)

ensure_remote() {
  local remote="$1"
  if ! git remote get-url "$remote" &>/dev/null; then
    echo "  Adding remote $remote"
    git remote add "$remote" "${REMOTE_URL[$remote]}"
  fi
}

# ── Version auto-detection ───────────────────────────────────────────────────

read_version() {
  local vfile="$1"
  grep -E "^\s+version\s+'[0-9]" "$vfile" 2>/dev/null \
    | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1
}

# ── Subtree push ─────────────────────────────────────────────────────────────

push_subtree() {
  local target="$1"
  local tag="$2"
  local prefix="${PREFIX[$target]}"
  local remote="${REMOTE_NAME[$target]}"
  local gh_repo="${GH_REPO[$target]}"
  local split_branch="split/${target}"

  echo ""
  echo "── $target (${prefix}) → ${gh_repo} ────────────────────────────────"
  [ -n "$tag" ] && echo "  Tag: $tag"

  ensure_remote "$remote"

  echo "  Splitting subtree..."
  git subtree split --prefix="$prefix" -b "$split_branch"

  if $DRY_RUN; then
    echo "  [dry-run] would push $split_branch → $remote:main"
    [ -n "$tag" ] && echo "  [dry-run] would create GitHub release $tag on $gh_repo"
  else
    echo "  Pushing to $gh_repo..."
    git push "$remote" "$split_branch:main" --force
    if [ -n "$tag" ]; then
      echo "  Creating GitHub release $tag on $gh_repo..."
      gh release create "$tag" \
        --repo "$gh_repo" \
        --title "$tag" \
        --notes "Release $tag" || echo "  (release may already exist — skipping)"
    fi
  fi

  git branch -D "$split_branch"
  echo "  Done."
}

# ── Main loop ────────────────────────────────────────────────────────────────

for target in "${TARGETS[@]}"; do
  if [[ -z "${PREFIX[$target]+x}" ]]; then
    echo "Unknown plugin: $target. Available: kanban, git-mirror, prism"
    exit 1
  fi

  # Resolve tag: CLI override → auto-detect from init.rb
  effective_tag="$TAG"
  if [ -z "$effective_tag" ]; then
    vfile="${VERSION_FILE[$target]}"
    effective_tag="v$(read_version "$vfile")"
    if [ "$effective_tag" = "v" ]; then
      echo "  Warning: could not read version from $vfile — skipping release tag"
      effective_tag=""
    else
      echo "  Auto-detected version from $vfile: $effective_tag"
    fi
  fi

  if [ "${PREFIX[$target]}" = "COMBINED" ]; then
    echo ""
    echo "── prism (combined theme + plugin) → ${GH_REPO[$target]} ──────────────────"
    [ -n "$effective_tag" ] && echo "  Tag: $effective_tag"
    ensure_remote "${REMOTE_NAME[$target]}"
    bash "$REPO_ROOT/scripts/publish-prism.sh" \
      ${effective_tag:+--tag "$effective_tag"} \
      $($DRY_RUN && echo --dry-run || true)
  else
    push_subtree "$target" "$effective_tag"
  fi
done

echo ""
echo "All done."
