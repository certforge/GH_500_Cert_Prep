# Demo 03: Dependabot — Alerts, Security Updates, and Version Updates

> **Domain:** 3 — Configure and Use Dependabot
> **Goal:** Enable Dependabot, understand the alert lifecycle, and work through a real `dependabot.yml` configuration.

---

## Prerequisites

- A repository with dependency manifests (`package.json`, `requirements.txt`, etc.)
- Repository admin access
- `gh` CLI installed and authenticated

---

## What's in This Demo Directory

| File | Purpose |
|------|---------|
| `dependabot.yml` | Fully annotated Dependabot configuration file |
| `package.json` | Node.js manifest with **intentionally vulnerable** dependencies |
| `requirements.txt` | Python manifest with **intentionally vulnerable** dependencies |

> [!WARNING]
> The `package.json` and `requirements.txt` in this directory contain **known vulnerable** dependency versions. They exist to demonstrate Dependabot alert generation. Do not deploy these to production environments.

---

## Part 1: Enable Dependabot Alerts

### Via UI

1. **Settings** → **Code security and analysis**
2. Next to **Dependency graph**, click **Enable** (if not already enabled)
3. Next to **Dependabot alerts**, click **Enable**
4. Next to **Dependabot security updates**, click **Enable**

### Via API

```bash
export REPO="owner/repo-name"

# Enable dependency graph (required first)
# The dependency graph is enabled by default on public repos

# Enable Dependabot alerts
gh api \
  --method PUT \
  repos/${REPO}/vulnerability-alerts

# Enable Dependabot security updates (automated PR creation)
gh api \
  --method PUT \
  repos/${REPO}/automated-security-fixes

# Verify status
gh api repos/${REPO} \
  --jq '{
    vulnerability_alerts: .has_vulnerability_alerts,
    automated_fixes: .automated_security_fixes_enabled
  }'
```

---

## Part 2: Observe Dependabot Alerts

After pushing `package.json` and `requirements.txt` to your repository, GitHub will:
1. Parse the manifest files into the dependency graph (~5 minutes)
2. Check each dependency against the GitHub Advisory Database
3. Create Dependabot alerts for vulnerable dependencies

### View Alerts via API

```bash
# List all Dependabot alerts
gh api repos/${REPO}/dependabot/alerts \
  --jq '.[] | {
    number: .number,
    package: .dependency.package.name,
    version: .dependency.manifest_path,
    severity: .security_advisory.severity,
    cvss: .security_advisory.cvss.score,
    fixed_in: .security_vulnerability.first_patched_version.identifier
  }'

# Filter by severity (only high and critical)
gh api repos/${REPO}/dependabot/alerts \
  --field severity=high \
  --jq '.[] | {package: .dependency.package.name, severity: .security_advisory.severity}'
```

---

## Part 3: Enable Version Updates via dependabot.yml

Copy the `dependabot.yml` from this demo directory to `.github/dependabot.yml` in your target repository:

```bash
# From your target repo root
mkdir -p .github
cp path/to/demos/03-dependabot/dependabot.yml .github/dependabot.yml
git add .github/dependabot.yml
git commit -m "chore: add Dependabot configuration"
git push
```

After pushing, Dependabot will:
1. Read the configuration on the next scheduled check
2. Open PRs for outdated dependencies based on the schedule
3. Group updates as configured in the `groups` section

---

## Part 4: Manage Alerts

### Dismiss a Dependabot Alert

```bash
# Dismiss a single alert as false positive
gh api \
  --method PATCH \
  repos/${REPO}/dependabot/alerts/1 \
  --field state=dismissed \
  --field dismissed_reason=tolerable_risk \
  --field dismissed_comment="This library is used in an internal tool with no external exposure."

# Dismiss options:
# - tolerable_risk
# - no_bandwidth
# - inaccurate
# - not_used
# - test_code
```

### Auto-Dismiss Rules (UI)

1. Go to **Security** → **Dependabot** → **Auto-dismiss rules**
2. Click **New rule**
3. Configure: name, applies-to (all repos or specific), severity threshold, dependency scope

---

## Part 5: Review a Dependabot Security Update PR

When Dependabot opens a security update PR:

1. Navigate to **Pull requests** → find PR from `dependabot[bot]`
2. Review the PR — it shows:
   - Package updated
   - Old version → new version
   - CVE/GHSA reference
   - Changelog (if available)
3. Check CI passes, then merge

> [!TIP]
> Enable auto-merge on Dependabot security update PRs for low-risk patch updates. Go to **Settings** → **General** → enable **Auto-merge**, then set `dependabot.yml` `auto-merged-updates` options.

---

## Alert Lifecycle Walkthrough

```
Step 1: CVE published in GitHub Advisory Database
Step 2: Dependabot alert created (State: Open)
Step 3a: Dependabot security update PR opened (if security updates enabled)
         PR merges → Alert state: Fixed
Step 3b: Engineer dismisses alert (State: Dismissed)
         Reason recorded in audit log
Step 4: New CVE found in same package → New alert created
```

---

## Key Exam Points for This Demo

> [!IMPORTANT]
> - Dependabot **Alerts** and **Security Updates** are both free — no GHAS license needed
> - Dependabot **Version Updates** require `.github/dependabot.yml` but no GHAS license
> - The dependency graph must be enabled **before** Dependabot alerts will work
> - `open-pull-requests-limit: 0` disables version updates but does **not** disable security updates
> - Security update PRs are opened by `dependabot[bot]` — a GitHub bot account, not a user
