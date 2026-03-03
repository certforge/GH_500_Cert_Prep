# Demo 06: Security at Scale — Security Overview, Rulesets, and Org Policies

> **Domain:** 1 & 5 — GHAS Features and Best Practices
> **Goal:** Understand how to manage GHAS at the organization level using Security Overview, Repository Rulesets, and the Security Manager role.

---

## Prerequisites

- GitHub Enterprise Cloud organization
- Organization owner access (or Security Manager + admin for rulesets)
- `gh` CLI installed and authenticated

---

## Part 1: Security Overview Dashboard

Security Overview is the organization-level aggregated view of all GHAS alerts.

### Accessing Security Overview

1. Navigate to your organization: `github.com/{org}`
2. Click the **Security** tab (top nav of the org page)
3. Explore the sub-views:

| View | URL | What It Shows |
|------|-----|--------------|
| Overview | `/security` | Alert trends, coverage metrics |
| Risk | `/security/risk` | Repos ranked by alert count |
| Coverage | `/security/coverage` | Which repos have each GHAS feature enabled |
| Repositories | `/security/repositories` | Per-repo breakdown |

### Reading the Coverage View

The Coverage view is exam-relevant — it shows GHAS adoption:

| Column | Meaning |
|--------|---------|
| Secret scanning | Is secret scanning enabled? |
| Push protection | Is push protection enabled? |
| Code scanning | Is code scanning enabled (any tool)? |
| Dependabot | Are Dependabot alerts enabled? |
| Dependency review | Is dependency review action configured? |

---

## Part 2: Assign the Security Manager Role

The Security Manager role allows a team to manage security alerts without granting full org admin access.

```bash
# List current security manager teams
gh api orgs/{org}/security-managers

# Add a team as security manager
gh api \
  --method PUT \
  orgs/{org}/security-managers/teams/{team_slug}

# Remove a team from security manager
gh api \
  --method DELETE \
  orgs/{org}/security-managers/teams/{team_slug}
```

### Security Manager Permissions vs. Org Owner

| Permission | Security Manager | Org Owner |
|-----------|-----------------|-----------|
| View all GHAS alerts (all repos) | ✅ | ✅ |
| Configure GHAS settings (all repos) | ✅ | ✅ |
| Dismiss alerts (all repos) | ✅ | ✅ |
| Manage org members | ❌ | ✅ |
| Change billing/plan | ❌ | ✅ |
| Create/delete repos | ❌ | ✅ |
| Configure org settings | ❌ | ✅ |

> [!IMPORTANT]
> The Security Manager is a **team-based** organization role. You assign a GitHub team (not individual users) to the Security Manager role. All team members inherit the permissions.

---

## Part 3: Enable GHAS at the Organization Level

### Set Default Policies for New Repositories

```bash
# Enable GHAS features for all new repos created in the org
gh api \
  --method PATCH \
  orgs/{org} \
  --field advanced_security_enabled_for_new_repositories=true \
  --field secret_scanning_enabled_for_new_repositories=true \
  --field secret_scanning_push_protection_enabled_for_new_repositories=true \
  --field dependabot_alerts_enabled_for_new_repositories=true \
  --field dependabot_security_updates_enabled_for_new_repositories=true \
  --field dependency_graph_enabled_for_new_repositories=true

# Verify settings
gh api orgs/{org} \
  --jq '{
    ghas_new_repos: .advanced_security_enabled_for_new_repositories,
    secret_scanning_new_repos: .secret_scanning_enabled_for_new_repositories,
    push_protection_new_repos: .secret_scanning_push_protection_enabled_for_new_repositories
  }'
```

### Enable GHAS on All Existing Repositories

For existing repos, use the batch script (see `scripts/enable-ghas-org.sh`):

```bash
# Export variables
export GH_ORG="your-org-name"
export GH_TOKEN="ghp_your_token_here"

# Run the org-wide enablement script
./scripts/enable-ghas-org.sh
```

---

## Part 4: Repository Rulesets for GHAS Enforcement

Repository Rulesets enforce security gates across repositories at the org level.

### Create a Ruleset That Requires CodeQL to Pass

```bash
# Create a ruleset via API
gh api \
  --method POST \
  orgs/{org}/rulesets \
  --input - << 'EOF'
{
  "name": "Security Gates",
  "target": "branch",
  "enforcement": "active",
  "conditions": {
    "ref_name": {
      "include": ["refs/heads/main", "refs/heads/release/**"],
      "exclude": []
    },
    "repository_name": {
      "include": ["~ALL"],
      "exclude": [],
      "protected": false
    }
  },
  "rules": [
    {
      "type": "code_scanning",
      "parameters": {
        "code_scanning_tools": [
          {
            "tool": "CodeQL",
            "security_alerts_threshold": "high_or_higher",
            "alerts_threshold": "errors_only"
          }
        ]
      }
    },
    {
      "type": "required_status_checks",
      "parameters": {
        "strict_required_status_checks_policy": false,
        "required_status_checks": [
          {
            "context": "dependency-review"
          }
        ]
      }
    },
    {
      "type": "non_fast_forward"
    },
    {
      "type": "deletion"
    }
  ]
}
EOF
```

### Ruleset Enforcement Modes

| Mode | Behavior |
|------|---------|
| `active` | Ruleset is enforced; violations are blocked |
| `evaluate` | Violations are flagged but not blocked (reporting mode) |
| `disabled` | Ruleset is inactive |

> [!TIP]
> Use `evaluate` mode when first rolling out a ruleset to understand the impact before enforcing. Check the ruleset's "Insights" tab to see what would have been blocked.

---

## Part 5: Monitor Alert Trends

### Key Metrics to Track via API

```bash
# Count open Dependabot alerts by severity across an org
gh api \
  orgs/{org}/dependabot/alerts \
  --field state=open \
  --field severity=critical \
  --jq 'length'

# Count open code scanning alerts by severity
gh api \
  orgs/{org}/code-scanning/alerts \
  --field state=open \
  --field severity=critical \
  --jq 'length'

# Count open secret scanning alerts
gh api \
  orgs/{org}/secret-scanning/alerts \
  --field state=open \
  --jq 'length'
```

---

## Key Exam Points for This Demo

> [!IMPORTANT]
> - Security Manager is a **team-level org role**, not a repository role
> - Security Overview is only accessible to org owners and security managers
> - Repository Rulesets can be applied org-wide with branch pattern targeting
> - `evaluate` mode is the safe rollout path before switching to `active`
> - New repo defaults must be set separately from existing repo enablement
