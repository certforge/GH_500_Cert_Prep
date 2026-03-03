#!/usr/bin/env bash
# generate-sbom.sh
# =================
# Export a Software Bill of Materials (SBOM) for a GitHub repository
# using the GitHub Dependency Graph API.
#
# GitHub exports SBOMs in SPDX 2.3 format by default.
#
# Usage:
#   export GH_TOKEN="ghp_your_token_here"
#   GH_REPO="owner/repo-name" ./scripts/generate-sbom.sh
#
# Options:
#   OUTPUT_FILE    Output file path (default: sbom-{repo}-{date}.spdx.json)
#   PRINT_SUMMARY  Print a human-readable summary to stdout (default: true)
#
# Requirements:
#   - gh CLI
#   - jq
#
# Reference:
#   https://docs.github.com/en/rest/dependency-graph/sboms

set -euo pipefail

# ── Configuration ─────────────────────────────────────────────────────────────

GH_TOKEN="${GH_TOKEN:?Error: GH_TOKEN environment variable is required}"
GH_REPO="${GH_REPO:?Error: GH_REPO (owner/repo) environment variable is required}"
OUTPUT_FILE="${OUTPUT_FILE:-}"
PRINT_SUMMARY="${PRINT_SUMMARY:-true}"

# ── Derive output filename if not set ─────────────────────────────────────────

if [ -z "${OUTPUT_FILE}" ]; then
  REPO_SAFE="${GH_REPO//\//-}"
  DATE=$(date -u '+%Y%m%d')
  OUTPUT_FILE="sbom-${REPO_SAFE}-${DATE}.spdx.json"
fi

# ── Fetch SBOM ────────────────────────────────────────────────────────────────

echo "Fetching SBOM for repository: ${GH_REPO}"
echo "Output file: ${OUTPUT_FILE}"
echo ""

# The API returns: { "sbom": { <SPDX 2.3 document> } }
# We extract the inner "sbom" object for a clean SPDX file
gh api \
  -H "Accept: application/vnd.github+json" \
  "repos/${GH_REPO}/dependency-graph/sbom" \
  --jq '.sbom' \
  > "${OUTPUT_FILE}"

if [ ! -s "${OUTPUT_FILE}" ]; then
  echo "Error: SBOM export produced an empty file." >&2
  echo "Make sure the dependency graph is enabled for ${GH_REPO}." >&2
  exit 1
fi

echo "SBOM exported successfully to: ${OUTPUT_FILE}"
echo ""

# ── Print Summary ─────────────────────────────────────────────────────────────

if [ "${PRINT_SUMMARY}" == "true" ]; then
  echo "═══════════════════════════════════════════════════"
  echo " SBOM Summary"
  echo "═══════════════════════════════════════════════════"

  # Extract key metadata
  SPDX_VERSION=$(jq -r '.spdxVersion // "unknown"' "${OUTPUT_FILE}")
  NAME=$(jq -r '.name // "unknown"' "${OUTPUT_FILE}")
  CREATED=$(jq -r '.creationInfo.created // "unknown"' "${OUTPUT_FILE}")
  TOOL=$(jq -r '.creationInfo.creators[] | select(startswith("Tool:"))' "${OUTPUT_FILE}" 2>/dev/null | head -1 | sed 's/Tool: //')
  PACKAGE_COUNT=$(jq '.packages | length' "${OUTPUT_FILE}" 2>/dev/null || echo "0")

  printf "  %-20s %s\n" "SPDX Version:" "${SPDX_VERSION}"
  printf "  %-20s %s\n" "Document Name:" "${NAME}"
  printf "  %-20s %s\n" "Created:" "${CREATED}"
  printf "  %-20s %s\n" "Tool:" "${TOOL}"
  printf "  %-20s %s\n" "Total Packages:" "${PACKAGE_COUNT}"

  echo ""
  echo "─── License Distribution ────────────────────────"
  jq -r '.packages[].licenseConcluded // "NOASSERTION"' "${OUTPUT_FILE}" | \
    sort | uniq -c | sort -rn | head -20 | \
    while read -r count license; do
      printf "  %-5s %s\n" "${count}" "${license}"
    done

  echo ""
  echo "─── Top 20 Packages ─────────────────────────────"
  jq -r '.packages[] | "\(.name) \(.versionInfo // "unknown")"' "${OUTPUT_FILE}" | \
    sort | head -20 | \
    while read -r package version; do
      printf "  %-40s %s\n" "${package}" "${version}"
    done

  if [ "${PACKAGE_COUNT}" -gt 20 ]; then
    echo "  ... and $((PACKAGE_COUNT - 20)) more"
  fi

  echo ""
  echo "═══════════════════════════════════════════════════"
  echo " SBOM Format: SPDX 2.3"
  echo " Use cases:"
  echo "   - Software supply chain compliance"
  echo "   - License audit"
  echo "   - Vulnerability correlation"
  echo "   - Export to procurement / legal teams"
  echo "═══════════════════════════════════════════════════"
fi

echo ""
echo "Done. SBOM file: ${OUTPUT_FILE}"

# ── Validate SBOM ─────────────────────────────────────────────────────────────
# Optional: validate the SBOM with the official SPDX tools
# pip install spdx-tools
# pyspdxtools -i "${OUTPUT_FILE}"
