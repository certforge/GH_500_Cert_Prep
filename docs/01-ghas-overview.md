# Domain 1: GHAS Features & Functionality (15%)

> **Exam weight:** 15% — Foundational. Expect conceptual questions about what GHAS is, which features exist where, and how licensing works.

---

> [!NOTE]
> **Key Exam Points:**
> - GHAS includes three primary features: secret scanning, code scanning (CodeQL), and Dependabot (+ dependency review)
> - GHAS is free on public repos; licensed per-unique-committer on private repos
> - Security Overview is org-level only — not available per-repo
> - GHES requires specific version minimums for each GHAS feature
> - The Security Manager is an org role, not an admin role

---

## What is GitHub Advanced Security (GHAS)?

GitHub Advanced Security is a set of security features built into GitHub Enterprise Cloud (GHEC) and GitHub Enterprise Server (GHES) that helps developers find and fix vulnerabilities earlier in the development lifecycle. GHAS is available free of charge on all public repositories.

### GHAS Core Features

| Feature | What it Does | Where It Runs |
|---------|-------------|---------------|
| **Secret Scanning** | Detects exposed credentials and tokens | On push, in PRs, historically across all content |
| **Push Protection** | Blocks commits containing secrets before they reach GitHub | At push time (pre-receive) |
| **Code Scanning (CodeQL)** | Finds security vulnerabilities in code using static analysis | Via GitHub Actions workflow |
| **Dependabot Alerts** | Notifies of known vulnerable dependencies | On dependency graph update |
| **Dependabot Security Updates** | Opens PRs to fix vulnerable dependencies | Automatically, triggered by alert |
| **Dependabot Version Updates** | Opens PRs to keep dependencies current | On configurable schedule |
| **Dependency Review** | Checks PRs for newly introduced vulnerable dependencies | In PR workflow |
| **Security Overview** | Aggregates all GHAS alerts across org repos | Org-level dashboard |

---

## GHAS Licensing

| Scenario | License Required? |
|----------|------------------|
| Public repository | No — GHAS is free |
| Private repo on GHEC | Yes — per-unique-committer |
| Private repo on GHES | Yes — per-unique-committer |
| Dependabot Alerts (any repo) | No — always free |
| Dependabot Security Updates | No — always free |
| Dependency Review Action | Yes (GHAS) for private repos |

> [!IMPORTANT]
> **What "per-unique-committer" means:** GitHub counts the number of unique authors who committed to GHAS-enabled private repositories in the past 90 days. This is the billable unit.

---

## GHEC vs GHES Feature Availability

| Feature | GHEC | GHES Minimum Version |
|---------|------|---------------------|
| Secret scanning alerts | ✅ | 3.1 |
| Push protection | ✅ | 3.4 |
| Custom secret patterns | ✅ | 3.2 |
| Secret validity checks | ✅ | ❌ Not available |
| Dependabot alerts | ✅ | 3.0 |
| Dependabot security updates | ✅ | 3.3 |
| Dependabot version updates | ✅ | 3.3 |
| Dependency review | ✅ | 3.6 |
| Code scanning (CodeQL default) | ✅ | 3.0 |
| Code scanning (advanced setup) | ✅ | 3.0 |
| Security overview (org) | ✅ | 3.5 |
| Auto-triage rules | ✅ | 3.9 |

> [!WARNING]
> Secret validity checks — which verify whether a detected token is still active — are a **GHEC-only** feature. They are not available on any version of GHES. This is commonly tested.

---

## GitHub Advisory Database

The GitHub Advisory Database is GitHub's canonical source of vulnerability information. It powers Dependabot alerts.

| Concept | Detail |
|---------|--------|
| Identifier formats | CVE (e.g., CVE-2021-44228) and GHSA (e.g., GHSA-jfh8-c2jp-hdph) |
| GitHub-reviewed advisories | Vetted by GitHub Security Lab; curated, high confidence |
| Unreviewed advisories | Community-submitted; sourced from NVD; not yet GitHub-reviewed |
| What it covers | Open source packages across npm, pip, maven, nuget, rubygems, go, rust, php, and more |
| Access | https://github.com/advisories — public, searchable |

---

## Security Overview

Security Overview is an organization-level dashboard that aggregates GHAS alerts across all repositories.

### What Security Overview Shows

- Secret scanning alerts (by type, by repository)
- Code scanning alerts (by severity, by rule)
- Dependabot alerts (by severity, by repository)
- Alert trends over time
- Repository enablement status for each GHAS feature

### Access Requirements

| Role | Can Access Security Overview? |
|------|------------------------------|
| Organization owner | ✅ |
| Security Manager | ✅ |
| Repository admin (individual repo) | Partial — repo level only |
| Regular member | ❌ |

> [!NOTE]
> The **Security Manager** is an organization-level role (not a repository role). A security manager can view all alerts and configure GHAS settings but cannot administer the organization (cannot add/remove members, change billing, etc.).

---

## Repository Rulesets

Repository Rulesets allow organization owners and admins to enforce security requirements across repositories.

### Relevant Ruleset Types for GHAS

| Rule | Effect |
|------|--------|
| Require code scanning results | Blocks merge if CodeQL alerts exceed a configured threshold |
| Require status checks | Enforces Dependency Review workflow passes |
| Restrict pushes | Prevents direct push to protected branch (also prevents secret introduction) |

### Rulesets vs. Branch Protection Rules

| Capability | Branch Protection Rules | Repository Rulesets |
|-----------|------------------------|-------------------|
| Org-wide enforcement | ❌ | ✅ |
| Target multiple branches | ❌ | ✅ (via fnmatch patterns) |
| Bypass lists | ❌ | ✅ |
| Versioning / audit history | ❌ | ✅ |
| Code scanning gate | Limited | ✅ |

---

## Common Gotchas

| Gotcha | Correct Understanding |
|--------|-----------------------|
| "GHAS is the same as GitHub Enterprise" | GHAS is a feature set *within* GitHub Enterprise (GHEC/GHES). It requires separate enablement and licensing |
| "Dependabot is part of GHAS licensing" | Dependabot Alerts and Security Updates are **free on all repos**. Dependency Review requires GHAS on private repos |
| "Security Overview is per-repository" | Security Overview is **organization-level only**. Individual repos show the Security tab but not the org-wide overview |
| "Push protection is the same as secret scanning" | They are separate features. Secret scanning scans after push (alerting). Push protection blocks the push **before** it reaches GitHub |
| "GHES supports all GHAS features" | GHES has version-gated feature support. Validity checks are GHEC-only |

---

## Summary

| Concept | Key Fact |
|---------|----------|
| GHAS features | Secret scanning, push protection, code scanning, Dependabot (alerts/security/version updates), dependency review |
| Licensing | Free on public; per-committer on private (90-day rolling window) |
| GHEC vs GHES | GHEC has all features; GHES is version-gated; validity checks = GHEC only |
| Advisory Database | Powers Dependabot; contains CVE + GHSA; GitHub-reviewed vs unreviewed |
| Security Overview | Org-level; requires org owner or security manager role |
| Security Manager | Org role; views alerts, configures GHAS; not an org admin |
| Repository Rulesets | Org-wide enforcement of GHAS requirements; more powerful than branch protection |
