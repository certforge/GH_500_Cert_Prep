#!/usr/bin/env bash
# list-secret-alerts.sh
# ======================
# List open secret scanning alerts for a repository or organization
# via the GitHub REST API.
#
# Usage (single repo):
#   export GH_TOKEN="ghp_your_token_here"
#   GH_REPO="owner/repo-name" ./scripts/list-secret-alerts.sh
#
# Usage (org-wide):
#   export GH_TOKEN="ghp_your_token_here"
#   GH_ORG="your-org-name" ./scripts/list-secret-alerts.sh
#
# Options:
#   STATE        Alert state: open | resolved | all (default: open)
#   FORMAT       Output format: table | json | csv (default: table)
#   SECRET_TYPE  Filter by secret type (e.g., github_personal_access_token)
#
# Requirements:
#   - gh CLI
#   - jq

set -euo pipefail

# ── Configuration ─────────────────────────────────────────────────────────────

GH_TOKEN="${GH_TOKEN:?Error: GH_TOKEN environment variable is required}"
GH_REPO="${GH_REPO:-}"
GH_ORG="${GH_ORG:-}"
STATE="${STATE:-open}"
FORMAT="${FORMAT:-table}"
SECRET_TYPE="${SECRET_TYPE:-}"

# ── Validate Inputs ───────────────────────────────────────────────────────────

if [ -z "${GH_REPO}" ] && [ -z "${GH_ORG}" ]; then
  echo "Error: Either GH_REPO (owner/repo) or GH_ORG must be set." >&2
  exit 1
fi

# ── Fetch Alerts ──────────────────────────────────────────────────────────────

fetch_repo_alerts() {
  local repo="$1"
  local args=()

  args+=(--field "state=${STATE}")
  args+=(--field "per_page=100")

  if [ -n "${SECRET_TYPE}" ]; then
    args+=( --field "secret_type=${SECRET_TYPE}" )
  fi

  gh api \
    --paginate \
    "repos/${repo}/secret-scanning/alerts" \
    "${args[@]}" \
    --jq ".[].{
      number: .number,
      secret_type: .secret_type,
      state: .state,
      resolution: (.resolution // \"N/A\"),
      created_at: .created_at,
      repository: \"${repo}\"
    }" 2>/dev/null
}

fetch_org_alerts() {
  local org="$1"
  local args=()

  args+=(--field "state=${STATE}")
  args+=(--field "per_page=100")

  if [ -n "${SECRET_TYPE}" ]; then
    args+=( --field "secret_type=${SECRET_TYPE}" )
  fi

  gh api \
    --paginate \
    "orgs/${org}/secret-scanning/alerts" \
    "${args[@]}" \
    --jq ".[].{
      number: .number,
      secret_type: .secret_type,
      state: .state,
      resolution: (.resolution // \"N/A\"),
      created_at: .created_at,
      repository: .repository.full_name
    }" 2>/dev/null
}

# ── Format Output ─────────────────────────────────────────────────────────────

format_table() {
  local data="$1"
  printf "\n%-10s %-45s %-12s %-15s %-35s\n" \
    "NUMBER" "SECRET TYPE" "STATE" "RESOLUTION" "REPOSITORY"
  printf "%s\n" "$(printf '─%.0s' {1..120})"

  echo "${data}" | jq -r \
    '"\(.number)\t\(.secret_type)\t\(.state)\t\(.resolution)\t\(.repository)"' | \
    while IFS=$'\t' read -r number secret_type state resolution repository; do
      printf "%-10s %-45s %-12s %-15s %-35s\n" \
        "${number}" "${secret_type}" "${state}" "${resolution}" "${repository}"
    done
}

format_csv() {
  local data="$1"
  echo "number,secret_type,state,resolution,created_at,repository"
  echo "${data}" | jq -r \
    '"\(.number),\(.secret_type),\(.state),\(.resolution),\(.created_at),\(.repository)"'
}

format_json() {
  local data="$1"
  echo "[${data}]" | jq '.'
}

# ── Main ──────────────────────────────────────────────────────────────────────

main() {
  local raw_data=""
  local count=0

  echo "Fetching secret scanning alerts (state: ${STATE})..."

  if [ -n "${GH_REPO}" ]; then
    raw_data=$(fetch_repo_alerts "${GH_REPO}")
  else
    raw_data=$(fetch_org_alerts "${GH_ORG}")
  fi

  if [ -z "${raw_data}" ]; then
    echo "No alerts found matching criteria."
    exit 0
  fi

  count=$(echo "${raw_data}" | jq -s 'length')
  echo "Found ${count} alert(s)."

  case "${FORMAT}" in
    table)
      format_table "$(echo "${raw_data}" | jq -s '.')"
      ;;
    csv)
      format_csv "$(echo "${raw_data}" | jq -s '.')"
      ;;
    json)
      format_json "$(echo "${raw_data}" | jq -s '.')"
      ;;
    *)
      echo "Unknown format: ${FORMAT}. Use: table | csv | json" >&2
      exit 1
      ;;
  esac

  echo ""
  echo "Summary: ${count} alert(s) with state=${STATE}"
}

main "$@"
