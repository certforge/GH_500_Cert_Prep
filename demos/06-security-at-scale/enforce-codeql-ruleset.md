# Enforcing CodeQL via Repository Rulesets

> **Goal:** Configure a Repository Ruleset that blocks PR merges when CodeQL finds high or critical security alerts.

---

## Overview

Repository Rulesets (introduced in 2023) are the modern way to enforce security requirements across repositories in an organization. The **code_scanning** rule type allows you to gate merges on CodeQL analysis results.

---

## Step 1: Ensure CodeQL Is Running

Before creating a gating ruleset, confirm CodeQL is enabled on target repositories:

```bash
# List repos in the org with code scanning enabled
gh api orgs/{org}/repos \
  --field type=private \
  --jq '.[] | select(.security_and_analysis.advanced_security.status == "enabled") | .name'

# Check if a specific repo has code scanning results
gh api repos/{owner}/{repo}/code-scanning/analyses \
  --jq '.[0] | {tool: .tool.name, created_at: .created_at}'
```

If CodeQL isn't running, enable it first (see Demo 01 and Demo 05).

---

## Step 2: Create the Ruleset (UI)

1. Navigate to your organization: **Settings** (org level) → **Rules** → **Rulesets**
2. Click **New ruleset** → **New branch ruleset**
3. Configure:

### Basic Settings

| Field | Value |
|-------|-------|
| Ruleset name | `Security: CodeQL Gate` |
| Enforcement status | `Evaluate` (start here; switch to Active after testing) |
| Bypass list | Add specific teams/roles that can bypass (e.g., security-team) |

### Target Branches

| Pattern | Matches |
|---------|---------|
| `refs/heads/main` | Main branch |
| `refs/heads/release/**` | All release branches |

### Target Repositories

- Select **All repositories** for org-wide enforcement
- Or target specific repos by name or topic

### Rules to Enable

| Rule | Configuration |
|------|---------------|
| **Require code scanning results** | ✅ Enable |
| └── Tool: CodeQL | Tool name: `CodeQL` |
| └── Security alerts: `High or higher` | Blocks if CodeQL finds high/critical security alerts |
| └── Non-security alerts: `Errors` | Blocks if CodeQL reports hard errors (not just warnings) |
| **Block force pushes** | ✅ Enable |
| **Restrict deletions** | ✅ Enable |

---

## Step 3: Create the Ruleset (API)

```bash
# Create a ruleset that enforces CodeQL at org level
gh api \
  --method POST \
  orgs/{org}/rulesets \
  --header "Accept: application/vnd.github+json" \
  --input - << 'EOF'
{
  "name": "Security: CodeQL Gate",
  "target": "branch",
  "enforcement": "evaluate",
  "bypass_actors": [
    {
      "actor_id": 1,
      "actor_type": "OrganizationAdmin",
      "bypass_mode": "always"
    }
  ],
  "conditions": {
    "ref_name": {
      "include": [
        "refs/heads/main",
        "refs/heads/release/**"
      ],
      "exclude": []
    },
    "repository_name": {
      "include": ["~ALL"],
      "exclude": ["~ARCHIVED"],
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
      "type": "non_fast_forward"
    },
    {
      "type": "deletion"
    }
  ]
}
EOF
```

---

## Step 4: Transition from Evaluate to Active

After running in `evaluate` mode for 1–2 weeks:

1. Check the ruleset's **Insights** tab in the UI to see which PRs would have been blocked
2. Investigate any false blocks (repos without CodeQL enabled, legitimate bypasses)
3. Ensure all target repos have CodeQL running successfully
4. Switch enforcement to `active`:

```bash
# Update ruleset enforcement mode
gh api \
  --method PUT \
  orgs/{org}/rulesets/{ruleset_id} \
  --field enforcement=active
```

---

## Step 5: Handle Exceptions

### Bypass List Configuration

The bypass list allows specific actors to merge despite failed rules:

| Actor Type | When to Use |
|-----------|------------|
| `OrganizationAdmin` | Emergency hotfixes to production |
| `RepositoryRole` (Admin) | Repo admins for expedited releases |
| `Team` | Security team for GHAS configuration changes |
| `Integration` | Automated release pipelines |

### Per-Repository Exceptions

To exclude specific repos from the org ruleset:

```bash
# In the ruleset conditions, add repository name exclusions
# "repository_name": {
#   "include": ["~ALL"],
#   "exclude": ["legacy-app", "third-party-*"]
# }
```

---

## Step 6: Alert Threshold Reference

| Threshold | Blocks When CodeQL Finds... |
|-----------|---------------------------|
| `none` | Never blocks based on alerts |
| `errors_only` | Only blocks on CodeQL tool errors (not vulnerability alerts) |
| `low_or_higher` | Any security alert |
| `medium_or_higher` | Medium, high, or critical security alerts |
| `high_or_higher` | High or critical security alerts |
| `critical_only` | Only critical security alerts |

### Recommended Starting Configuration

| Organization Maturity | `security_alerts_threshold` | `alerts_threshold` |
|----------------------|-----------------------------|--------------------|
| Just starting | `critical_only` | `errors_only` |
| Intermediate | `high_or_higher` | `errors_only` |
| Mature security program | `medium_or_higher` | `errors_only` |

> [!TIP]
> Start with `critical_only` and tighten the threshold over time as teams build familiarity with CodeQL. Jumping straight to `medium_or_higher` on an unprepared org generates friction and bypass behavior.

---

## Monitoring Ruleset Activity

```bash
# List all rulesets in the org
gh api orgs/{org}/rulesets \
  --jq '.[] | {id: .id, name: .name, enforcement: .enforcement}'

# Get ruleset details
gh api orgs/{org}/rulesets/{ruleset_id}

# Check ruleset bypass activity (via audit log)
gh api orgs/{org}/audit-log \
  --field phrase="action:protected_branch.policy_override" \
  --jq '.[] | {actor: .actor, repo: .repo, created_at: .created_at}'
```
