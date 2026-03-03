#!/usr/bin/env bash
# enable-ghas-org.sh
# ===================
# Enable GitHub Advanced Security (GHAS) features across all repositories
# in a GitHub organization using the REST API.
#
# Usage:
#   export GH_TOKEN="ghp_your_token_here"
#   export GH_ORG="your-org-name"
#   ./scripts/enable-ghas-org.sh
#
# Requirements:
#   - gh CLI (https://cli.github.com)
#   - jq (https://stedolan.github.io/jq/)
#   - GH_TOKEN with: admin:org, repo, security_events scopes
#
# What this script does:
#   1. Fetches all non-archived private repositories in the org
#   2. Enables GitHub Advanced Security on each repo
#   3. Enables Secret Scanning on each repo
#   4. Enables Push Protection on each repo
#   5. Enables Dependabot Alerts on each repo
#   6. Enables Dependabot Security Updates on each repo
#   7. Reports success/failure per repository

set -euo pipefail

# ── Configuration ─────────────────────────────────────────────────────────────

GH_ORG="${GH_ORG:?Error: GH_ORG environment variable is required}"
GH_TOKEN="${GH_TOKEN:?Error: GH_TOKEN environment variable is required}"

# Features to enable (set to "true" or "false")
ENABLE_ADVANCED_SECURITY="${ENABLE_ADVANCED_SECURITY:-true}"
ENABLE_SECRET_SCANNING="${ENABLE_SECRET_SCANNING:-true}"
ENABLE_PUSH_PROTECTION="${ENABLE_PUSH_PROTECTION:-true}"
ENABLE_DEPENDABOT_ALERTS="${ENABLE_DEPENDABOT_ALERTS:-true}"
ENABLE_DEPENDABOT_SECURITY_UPDATES="${ENABLE_DEPENDABOT_SECURITY_UPDATES:-true}"

# Dry run mode: set to "true" to print what would be done without making changes
DRY_RUN="${DRY_RUN:-false}"

# ── Logging ───────────────────────────────────────────────────────────────────

log_info()    { echo "[INFO]    $*"; }
log_success() { echo "[SUCCESS] $*"; }
log_warning() { echo "[WARNING] $*"; }
log_error()   { echo "[ERROR]   $*" >&2; }
log_dry_run() { echo "[DRY_RUN] $*"; }

# ── Prerequisites Check ───────────────────────────────────────────────────────

check_prerequisites() {
  local missing=0

  if ! command -v gh &>/dev/null; then
    log_error "gh CLI is not installed. Install from: https://cli.github.com"
    missing=1
  fi

  if ! command -v jq &>/dev/null; then
    log_error "jq is not installed. Install from: https://stedolan.github.io/jq/"
    missing=1
  fi

  if [ "${missing}" -eq 1 ]; then
    exit 1
  fi

  log_info "Prerequisites check passed."
}

# ── Fetch Repositories ────────────────────────────────────────────────────────

get_repos() {
  local page=1
  local repos=()

  log_info "Fetching repositories for org: ${GH_ORG}"

  while true; do
    local batch
    batch=$(gh api \
      "orgs/${GH_ORG}/repos" \
      --field type=private \
      --field per_page=100 \
      --field page="${page}" \
      --jq '[.[] | select(.archived == false) | .name]' \
      2>/dev/null)

    local count
    count=$(echo "${batch}" | jq 'length')

    if [ "${count}" -eq 0 ]; then
      break
    fi

    # Append to repos array
    while IFS= read -r repo; do
      repos+=("${repo}")
    done < <(echo "${batch}" | jq -r '.[]')

    log_info "Fetched page ${page} (${count} repos)"

    if [ "${count}" -lt 100 ]; then
      break
    fi

    ((page++))
  done

  echo "${repos[@]}"
}

# ── Enable GHAS on a Single Repository ───────────────────────────────────────

enable_ghas_on_repo() {
  local repo_name="$1"
  local full_repo="${GH_ORG}/${repo_name}"

  log_info "Processing: ${full_repo}"

  if [ "${DRY_RUN}" == "true" ]; then
    log_dry_run "Would enable GHAS features on: ${full_repo}"
    return 0
  fi

  # Build the security_and_analysis payload based on enabled features
  local payload="{}"

  if [ "${ENABLE_ADVANCED_SECURITY}" == "true" ]; then
    payload=$(echo "${payload}" | jq '.advanced_security = {"status": "enabled"}')
  fi

  if [ "${ENABLE_SECRET_SCANNING}" == "true" ]; then
    payload=$(echo "${payload}" | jq '.secret_scanning = {"status": "enabled"}')
  fi

  if [ "${ENABLE_PUSH_PROTECTION}" == "true" ]; then
    payload=$(echo "${payload}" | jq '.secret_scanning_push_protection = {"status": "enabled"}')
  fi

  # Enable GHAS + secret scanning + push protection
  if ! gh api \
    --method PATCH \
    -H "Accept: application/vnd.github+json" \
    "repos/${full_repo}" \
    --field "security_and_analysis=${payload}" \
    --silent 2>/dev/null; then
    log_error "Failed to enable GHAS on ${full_repo}"
    return 1
  fi

  # Enable Dependabot alerts
  if [ "${ENABLE_DEPENDABOT_ALERTS}" == "true" ]; then
    gh api \
      --method PUT \
      "repos/${full_repo}/vulnerability-alerts" \
      --silent 2>/dev/null || log_warning "Failed to enable Dependabot alerts on ${full_repo}"
  fi

  # Enable Dependabot security updates
  if [ "${ENABLE_DEPENDABOT_SECURITY_UPDATES}" == "true" ]; then
    gh api \
      --method PUT \
      "repos/${full_repo}/automated-security-fixes" \
      --silent 2>/dev/null || log_warning "Failed to enable security updates on ${full_repo}"
  fi

  log_success "Enabled GHAS on: ${full_repo}"
  return 0
}

# ── Main ──────────────────────────────────────────────────────────────────────

main() {
  echo "============================================"
  echo " GHAS Org-Wide Enablement Script"
  echo " Organization: ${GH_ORG}"
  echo " Dry Run: ${DRY_RUN}"
  echo "============================================"
  echo ""

  check_prerequisites

  # Read repos into array
  IFS=' ' read -ra REPOS <<< "$(get_repos)"

  local total=${#REPOS[@]}
  local success=0
  local failed=0

  log_info "Found ${total} non-archived private repositories to process."
  echo ""

  for repo in "${REPOS[@]}"; do
    if enable_ghas_on_repo "${repo}"; then
      ((success++))
    else
      ((failed++))
    fi
    # Rate limiting: pause between requests to avoid hitting API limits
    sleep 0.5
  done

  echo ""
  echo "============================================"
  echo " Results"
  echo "============================================"
  echo " Total repositories: ${total}"
  echo " Successfully enabled: ${success}"
  echo " Failed: ${failed}"
  echo "============================================"

  if [ "${failed}" -gt 0 ]; then
    exit 1
  fi
}

main "$@"
