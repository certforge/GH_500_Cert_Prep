# Domain 5: GHAS Best Practices, Results & Corrective Measures (10%)

> **Exam weight:** 10% — The lightest domain. Expect questions on CVE/CWE distinctions, CVSS scoring, alert dismissal strategy, Security Overview, and org-wide GHAS rollout.

---

> [!NOTE]
> **Key Exam Points:**
> - CVE = specific vulnerability in specific software; CWE = class of weakness (broader category)
> - CVSS scores map to: Low (0.1–3.9), Medium (4.0–6.9), High (7.0–8.9), Critical (9.0–10.0)
> - Security Manager is an org role — not the same as repo admin
> - Security Overview is org-level only; individual repos show the Security tab but not the org view
> - Dismissal is auditable — always use the most accurate dismiss reason

---

## CVE vs. CWE

Understanding the difference between CVE and CWE is fundamental to interpreting GHAS alerts.

| Attribute | CVE | CWE |
|-----------|-----|-----|
| **Full name** | Common Vulnerabilities and Exposures | Common Weakness Enumeration |
| **What it identifies** | A specific vulnerability in a specific software component | A category/class of software weaknesses |
| **Granularity** | Specific (one CVE per disclosed vulnerability) | General (a class that many CVEs may fall into) |
| **Format** | `CVE-YYYY-NNNNN` (e.g., CVE-2021-44228) | `CWE-NNN` (e.g., CWE-89) |
| **Maintained by** | MITRE / NVD (National Vulnerability Database) | MITRE |
| **CVSS Score** | Yes — each CVE has a CVSS score | No scores |
| **Where used in GHAS** | Dependabot alerts, GitHub Advisory DB | CodeQL rule IDs, SARIF `@tags` |

### Common CWE Examples for the Exam

| CWE | Name | Related CodeQL Queries |
|-----|------|----------------------|
| CWE-89 | SQL Injection | `js/sql-injection`, `py/sql-injection` |
| CWE-79 | Cross-Site Scripting (XSS) | `js/reflected-xss`, `py/reflected-xss` |
| CWE-22 | Path Traversal | `js/path-injection`, `py/path-injection` |
| CWE-78 | OS Command Injection | `js/shell-command-injection` |
| CWE-502 | Deserialization of Untrusted Data | `java/unsafe-deserialization` |
| CWE-400 | Uncontrolled Resource Consumption | `js/prototype-pollution` |

---

## CVSS Scoring

Every Dependabot alert is associated with a CVSS score from the GitHub Advisory Database.

| Score Range | Severity | Action Guidance |
|-------------|---------|----------------|
| 0.0 | None | Informational |
| 0.1 – 3.9 | **Low** | Address in next scheduled sprint |
| 4.0 – 6.9 | **Medium** | Address within 30 days |
| 7.0 – 8.9 | **High** | Address within 7–14 days |
| 9.0 – 10.0 | **Critical** | Immediate remediation |

> [!IMPORTANT]
> CVSS scores in GitHub use **CVSS v3.1** by default. Some older advisories may show CVSS v2 scores. When both are present, the v3.1 score takes precedence.

### CVSS Vector Components (Know These Conceptually)

| Metric | Description | Values |
|--------|-------------|--------|
| Attack Vector (AV) | How the vulnerability is exploited | Network (N), Adjacent (A), Local (L), Physical (P) |
| Attack Complexity (AC) | Difficulty of exploitation | Low (L), High (H) |
| Privileges Required (PR) | Auth needed to exploit | None (N), Low (L), High (H) |
| User Interaction (UI) | Victim interaction needed | None (N), Required (R) |
| Scope (S) | Impact beyond vulnerable component | Unchanged (U), Changed (C) |
| Confidentiality (C) | Data exposure impact | None (N), Low (L), High (H) |
| Integrity (I) | Data modification impact | None (N), Low (L), High (H) |
| Availability (A) | Service disruption impact | None (N), Low (L), High (H) |

---

## Alert Dismissal Strategy

### When to Dismiss vs. When to Fix

| Situation | Recommended Action |
|-----------|-------------------|
| Vulnerable library but code path is not reachable | Dismiss as `not_used` (code scanning) or `tolerable_risk` (Dependabot) |
| False positive match (wrong detection) | Dismiss as `false positive` / `inaccurate` |
| Vulnerability only affects test code | Dismiss as `used in tests` / `test_code` |
| Real vulnerability, no bandwidth right now | Dismiss as `won't fix` / `no_bandwidth` — but document in PR/issue |
| Critical or high severity | Fix it — do not dismiss high/critical alerts without documented justification |

### Dismissal Is Auditable

All alert dismissals are logged in the GitHub audit log with:
- Who dismissed the alert
- When it was dismissed
- The dismiss reason
- Which alert was dismissed

> [!WARNING]
> Dismissing a high or critical alert without a documented justification creates audit and compliance risk. Always use the most accurate dismiss reason and link to a tracking issue if dismissing without fixing.

### Auto-Dismiss Rules (Dependabot)

For teams managing large repositories, auto-dismiss rules reduce noise:

```
Rule: Auto-dismiss if...
  ├── Severity is Low or Medium
  ├── AND scope is Development (not runtime)
  └── AND package matches "test-*" or "@types/*"
```

---

## Security Overview: Reading the Dashboard

The Security Overview dashboard provides organization-level visibility into GHAS alerts.

### Key Views

| View | What It Shows |
|------|--------------|
| **Overview** | Alert counts by type across all repos; trend graphs |
| **Risk** | Repos ranked by number of open alerts (highest risk first) |
| **Coverage** | Which repos have GHAS features enabled |
| **Repositories** | Per-repo alert breakdown |

### Metrics to Monitor

| Metric | Healthy Sign |
|--------|-------------|
| Mean time to fix | Decreasing over time |
| Open critical/high alerts | Zero (or near-zero) |
| % repos with code scanning enabled | > 90% |
| Secret scanning alerts opened/closed ratio | Closed ≥ Opened (keeping up) |
| Push protection bypass rate | Low and decreasing |

---

## Implementing GHAS at Scale

### Rollout Strategy

1. **Enable GHAS on high-risk repos first** — repos with external APIs, authentication code, payment processing
2. **Use default code scanning setup** — zero friction, quick wins
3. **Enable secret scanning org-wide first** — low noise, high value
4. **Add push protection gradually** — test with a team, then expand
5. **Configure auto-dismiss rules** — reduce noise before requiring developer attention
6. **Enforce via Repository Rulesets** — gate merges on GHAS results once teams are familiar

### Enabling GHAS Org-Wide via API

```bash
# Enable GHAS for all repos in an org (see scripts/enable-ghas-org.sh for full script)
gh api --method PATCH orgs/{org}/repos \
  --field security_and_analysis='{"advanced_security":{"status":"enabled"}}'

# Enable at org policy level (forces enablement on all new repos)
gh api --method PATCH orgs/{org} \
  --field advanced_security_enabled_for_new_repositories=true \
  --field secret_scanning_enabled_for_new_repositories=true \
  --field secret_scanning_push_protection_enabled_for_new_repositories=true
```

### Security Manager Role Assignment

```bash
# Add a team as Security Manager for the org
gh api --method PUT orgs/{org}/security-managers/teams/{team_slug}

# List security manager teams
gh api orgs/{org}/security-managers
```

---

## Security Policies (SECURITY.md)

A SECURITY.md file defines how to report security vulnerabilities. GitHub surfaces it prominently in the Security tab.

### Required Contents

```markdown
# Security Policy

## Supported Versions

| Version | Supported |
|---------|-----------|
| 2.x     | ✅        |
| 1.x     | ❌        |

## Reporting a Vulnerability

Please DO NOT file a public GitHub issue for security vulnerabilities.

**Email:** security@example.com
**Response SLA:** We will acknowledge within 48 hours and provide a fix timeline within 7 days.

We follow responsible disclosure principles. Please give us 90 days to address the issue
before public disclosure.
```

### SECURITY.md Location

GitHub recognizes SECURITY.md in:
1. `.github/SECURITY.md` (recommended)
2. `SECURITY.md` (repo root)
3. `docs/SECURITY.md`

---

## Repository Rulesets for GHAS Enforcement

### Common GHAS-Related Ruleset Rules

| Rule | Configuration | Effect |
|------|---------------|--------|
| Require code scanning results | Tool: CodeQL; Severity: High+ | Blocks PRs with high/critical CodeQL alerts |
| Require status checks | Status: `dependency-review` | Blocks PRs that fail Dependency Review |
| Block force push | N/A | Prevents overwriting history containing secrets |
| Require signed commits | N/A | Ensures code origin is verifiable |

### Applying Rulesets Org-Wide

```yaml
# Conceptual ruleset definition (via API or UI)
name: "Security Gates"
enforcement: "active"           # active | evaluate | disabled
target: "branch"
conditions:
  ref_name:
    include: ["refs/heads/main", "refs/heads/release/*"]
rules:
  - type: code_scanning
    parameters:
      code_scanning_tools:
        - tool: CodeQL
          security_alerts_threshold: high_or_higher
          alerts_threshold: errors_only
  - type: required_status_checks
    parameters:
      required_status_checks:
        - context: "dependency-review"
```

---

## Common Gotchas

| Gotcha | Correct Understanding |
|--------|-----------------------|
| "CVE severity = CVSS score" | CVE severity is expressed **as a CVSS score**. The same vulnerability can have different CVSS scores from different databases (NVD vs. GitHub Advisory) |
| "CWE-89 is a specific vulnerability" | CWE-89 is a **category** (SQL Injection). CVEs are specific instances |
| "Security Manager can administer the org" | Security Manager can view alerts and configure GHAS but **cannot** manage org members, billing, or repos |
| "Security Overview works per-repo" | Security Overview is **org-level only**. Individual repos have the Security tab, but the aggregated overview requires org access |
| "Dismissing with 'won't fix' marks it as resolved" | Dismissed alerts have state `dismissed`, not `fixed`. They remain in the dismissed list and can be reopened |
| "Rulesets only apply to branches" | Rulesets can target branches, tags, and push rules — they are more flexible than branch protection |

---

## Summary

| Concept | Key Fact |
|---------|----------|
| CVE | Specific vulnerability; has CVSS score; format: CVE-YYYY-NNNNN |
| CWE | Weakness category; no score; format: CWE-NNN; used in CodeQL tags |
| CVSS ranges | Low: 0.1–3.9; Medium: 4.0–6.9; High: 7.0–8.9; Critical: 9.0–10.0 |
| Dismissal | Auditable; use accurate reason; never dismiss critical without documentation |
| Security Overview | Org-level; requires org owner or security manager |
| Security Manager | Org role; GHAS configuration access; not an org admin |
| Rollout strategy | Start with secret scanning → code scanning default → push protection → rulesets |
| SECURITY.md | Place in `.github/SECURITY.md`; defines vulnerability reporting process |
| Repository Rulesets | Org-wide enforcement of code scanning gates and status checks |
