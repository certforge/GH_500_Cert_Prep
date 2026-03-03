# Demo 01: Enable GHAS on a Repository

> **Domain:** 1 — GHAS Features & Functionality
> **Goal:** Enable GitHub Advanced Security (GHAS) on a private repository using both the GitHub UI and the REST API.

---

## Prerequisites

- A GitHub Enterprise Cloud organization with GHAS license
- Owner or admin access to the target repository
- `gh` CLI installed and authenticated (`gh auth login`)
- `GH_TOKEN` environment variable set with `repo` and `security_events` scopes

---

## Method 1: GitHub UI

### Step 1: Navigate to Repository Settings

1. Open the target repository on GitHub
2. Click **Settings** (tab, not gear icon)
3. In the left sidebar, click **Code security and analysis**

### Step 2: Enable GHAS Features

Enable features in this order (some have dependencies):

| Feature | Enable Order | Dependency |
|---------|-------------|------------|
| GitHub Advanced Security | 1st | None |
| Dependency graph | 2nd | None (may already be enabled) |
| Dependabot alerts | 3rd | Dependency graph |
| Dependabot security updates | 4th | Dependabot alerts |
| Secret scanning | 5th | GitHub Advanced Security |
| Push protection | 6th | Secret scanning |
| Code scanning (default setup) | 7th | GitHub Advanced Security |

4. For each feature, click **Enable** next to the feature name
5. For **Code scanning**, click **Set up** → **Default** for the zero-config option

### Step 3: Verify Enablement

After enabling, the Security tab should appear in the repository navigation. Click **Security** to confirm:
- Secret scanning alerts list (may be empty initially)
- Code scanning alerts list (will populate after first workflow run)
- Dependabot alerts list (may take a few minutes to populate)

---

## Method 2: GitHub REST API

### Enable GHAS on a Single Repository

```bash
# Enable GitHub Advanced Security (required for secret scanning + code scanning)
gh api \
  --method PATCH \
  -H "Accept: application/vnd.github+json" \
  repos/{owner}/{repo} \
  --field security_and_analysis='{"advanced_security":{"status":"enabled"},"secret_scanning":{"status":"enabled"},"secret_scanning_push_protection":{"status":"enabled"}}'

# Check current GHAS status
gh api repos/{owner}/{repo} \
  --jq '.security_and_analysis'
```

### Expected Response

```json
{
  "advanced_security": { "status": "enabled" },
  "secret_scanning": { "status": "enabled" },
  "secret_scanning_push_protection": { "status": "enabled" },
  "dependabot_security_updates": { "status": "enabled" }
}
```

### Enable Dependabot Alerts and Security Updates

```bash
# Enable Dependabot alerts via vulnerability alerts API
gh api \
  --method PUT \
  repos/{owner}/{repo}/vulnerability-alerts

# Enable Dependabot security updates
gh api \
  --method PUT \
  repos/{owner}/{repo}/automated-security-fixes
```

---

## Method 3: Organization-Level Enablement

To enable GHAS across all repositories in an organization:

```bash
# Enable GHAS for all repositories in an org
# Note: This enables on all existing repos; use org settings for new repo defaults
gh api \
  --method PATCH \
  -H "Accept: application/vnd.github+json" \
  orgs/{org} \
  --field advanced_security_enabled_for_new_repositories=true \
  --field secret_scanning_enabled_for_new_repositories=true \
  --field secret_scanning_push_protection_enabled_for_new_repositories=true \
  --field dependabot_alerts_enabled_for_new_repositories=true \
  --field dependabot_security_updates_enabled_for_new_repositories=true \
  --field dependency_graph_enabled_for_new_repositories=true

# For existing repos — use the org-level batch endpoint or the script:
# See: scripts/enable-ghas-org.sh
```

---

## Method 4: Enable Code Scanning Default Setup via API

```bash
# Enable CodeQL default setup
gh api \
  --method PUT \
  repos/{owner}/{repo}/code-scanning/default-setup \
  --field state=configured \
  --field query_suite=default \
  --field languages='["javascript-typescript","python"]'

# Check default setup configuration
gh api repos/{owner}/{repo}/code-scanning/default-setup
```

---

## Verifying the Setup

After enabling, run these checks:

```bash
# Check what GHAS features are enabled
gh api repos/{owner}/{repo} --jq '.security_and_analysis'

# List any existing secret scanning alerts
gh api repos/{owner}/{repo}/secret-scanning/alerts \
  --jq '.[].secret_type'

# List any Dependabot alerts (populated after dependency graph builds)
gh api repos/{owner}/{repo}/dependabot/alerts \
  --jq '.[] | {package: .dependency.package.name, severity: .security_advisory.severity}'

# Check if code scanning has results yet
gh api repos/{owner}/{repo}/code-scanning/alerts \
  --jq 'length'
```

---

## What to Expect After Enabling

| Timeframe | What Happens |
|-----------|-------------|
| Immediately | Secret scanning begins scanning existing content |
| ~5 minutes | Dependency graph populates from manifest files |
| ~5–15 minutes | First Dependabot alerts appear (if vulnerable deps exist) |
| After first push or on schedule | Code scanning results appear (first CodeQL run required) |

---

## Exam Key Points

> [!IMPORTANT]
> - Push protection requires secret scanning to be enabled first
> - Code scanning (CodeQL default setup) requires GitHub Advanced Security to be enabled
> - Dependabot Alerts are free on all repos; they do NOT require GHAS license
> - Enabling GHAS does not automatically enable all features — each must be enabled individually
