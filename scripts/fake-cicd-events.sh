#!/usr/bin/env bash
# scripts/fake-cicd-events.sh
#
# Fires a realistic sequence of fake CI/CD webhook events against the local
# Redmine dev instance to exercise the soft-link topology resolution end-to-end.
#
# Prerequisites:
#   1. A project must be linked to a topology in Admin > Pipeline Registry.
#   2. The project must have at least one component registered.
#   3. API key must be set (via env var or the default below).
#   4. Redmine must be running at REDMINE_URL.
#
# Usage:
#   ./scripts/fake-cicd-events.sh
#   REDMINE_URL=http://localhost:4010 PROJECT_ID=ecookbook ./scripts/fake-cicd-events.sh
#
# Environment variables:
#   REDMINE_URL      default: http://localhost:4010
#   PROJECT_ID       default: ecookbook  (can be numeric ID or identifier)
#   API_KEY          default: (auto-fetched from admin user via rails runner)
#   ISSUE_ID         default: 1          (issue to link build to)
#   COMPONENT_NAME   default: api        (must match a registered component name)
#   BUILD_NUMBER     default: fake-<timestamp>

set -euo pipefail

REDMINE_URL="${REDMINE_URL:-http://localhost:4010}"
PROJECT_ID="${PROJECT_ID:-ecookbook}"
COMPONENT_NAME="${COMPONENT_NAME:-api}"
ISSUE_ID="${ISSUE_ID:-1}"
BUILD_NUMBER="${BUILD_NUMBER:-fake-$(date +%s)}"
GIT_HASH="$(printf '%040x' $RANDOM$RANDOM$RANDOM$RANDOM$RANDOM)"

# ---------- Fetch API key if not provided ------------------------------------
if [[ -z "${API_KEY:-}" ]]; then
  echo "No API_KEY set — trying to fetch from Redmine admin user..."
  # Try fetching the admin API key via rails runner inside the running container
  CONTAINER=$(docker ps --format '{{.Names}}' | grep -E 'pipeline.tracker.*redmine-1' | head -1 || true)
  if [[ -n "$CONTAINER" ]]; then
    API_KEY=$(docker exec -e RAILS_ENV=development "$CONTAINER" \
      sh -c "cd /usr/src/redmine && bundle exec rails runner 'u = User.find_by(login: \"admin\"); print u.api_key' 2>/dev/null" || true)
  fi
  if [[ -z "${API_KEY:-}" ]]; then
    echo "ERROR: Could not auto-fetch API key. Set API_KEY env var or enable API access for admin."
    exit 1
  fi
  echo "  Found API key: ${API_KEY:0:8}..."
fi

HEADERS=(
  -H "X-Redmine-API-Key: $API_KEY"
  -H "Content-Type: application/json"
)

hr() { echo "──────────────────────────────────────────────────────────"; }

post_json() {
  local path="$1"; shift
  local body="$1"; shift
  echo "POST ${REDMINE_URL}${path}"
  echo "  Body: $body"
  local resp
  resp=$(curl -s -w "\nHTTP_STATUS:%{http_code}" \
    -X POST "${HEADERS[@]}" \
    -d "$body" \
    "${REDMINE_URL}${path}")
  local status
  status=$(echo "$resp" | grep 'HTTP_STATUS:' | cut -d: -f2)
  local body_resp
  body_resp=$(echo "$resp" | grep -v 'HTTP_STATUS:')
  echo "  Response [$status]: $body_resp"
  echo ""
  [[ "$status" =~ ^2 ]] || { echo "ERROR: unexpected HTTP $status"; exit 1; }
  echo "$body_resp"
}

# ── Step 1: Build started ────────────────────────────────────────────────────
hr
echo "Step 1: Create build (running) — build #$BUILD_NUMBER"
hr
BUILD_RESP=$(post_json "/cicd/builds" "{
  \"project_id\":     \"$PROJECT_ID\",
  \"build_number\":   \"$BUILD_NUMBER\",
  \"status\":         \"running\",
  \"git_hash\":       \"$GIT_HASH\",
  \"branch\":         \"main\",
  \"component_name\": \"$COMPONENT_NAME\",
  \"issue_ids\":      [$ISSUE_ID]
}")
BUILD_ID=$(echo "$BUILD_RESP" | python3 -c "import sys, json; print(json.load(sys.stdin)['id'])" 2>/dev/null || echo "")
echo "  Build ID: $BUILD_ID"

# ── Step 2: Build succeeded ──────────────────────────────────────────────────
hr
echo "Step 2: Update build → success"
hr
post_json "/cicd/builds" "{
  \"project_id\":     \"$PROJECT_ID\",
  \"build_number\":   \"$BUILD_NUMBER\",
  \"status\":         \"success\",
  \"git_hash\":       \"$GIT_HASH\",
  \"component_name\": \"$COMPONENT_NAME\"
}" > /dev/null

# ── Step 3: Deploy to UAT ────────────────────────────────────────────────────
hr
echo "Step 3: Deploy to UAT (running)"
hr
post_json "/cicd/deployments" "{
  \"build_id\":          $BUILD_ID,
  \"environment_name\":  \"UAT\",
  \"status\":            \"running\",
  \"deployment_issue_id\": $ISSUE_ID
}" > /dev/null

# ── Step 4: UAT deployment succeeds ──────────────────────────────────────────
hr
echo "Step 4: UAT deployment → success"
hr
post_json "/cicd/deployments" "{
  \"build_id\":         $BUILD_ID,
  \"environment_name\": \"UAT\",
  \"status\":           \"success\"
}" > /dev/null

# ── Step 5: Deploy to PROD ───────────────────────────────────────────────────
hr
echo "Step 5: Deploy to PROD (running)"
hr
post_json "/cicd/deployments" "{
  \"build_id\":          $BUILD_ID,
  \"environment_name\":  \"PROD\",
  \"status\":            \"running\"
}" > /dev/null

# ── Step 6: PROD deployment succeeds ─────────────────────────────────────────
hr
echo "Step 6: PROD deployment → success"
hr
post_json "/cicd/deployments" "{
  \"build_id\":         $BUILD_ID,
  \"environment_name\": \"PROD\",
  \"status\":           \"success\"
}" > /dev/null

# ── Summary ──────────────────────────────────────────────────────────────────
hr
echo "Done! Fake events fired for build #$BUILD_NUMBER"
echo ""
echo "Verify at:"
echo "  Issue tab:    ${REDMINE_URL}/issues/${ISSUE_ID}  (click CI/CD Builds / CI/CD Deployments)"
echo "  Admin:        ${REDMINE_URL}/cicd_admin/topology_builder"
echo ""
