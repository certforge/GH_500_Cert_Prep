# GH-500 Exam Objectives — Full Domain Breakdown

> Source: Official GitHub Advanced Security certification study guide.
> This file maps every sub-objective to study resources within this repo.

---

## Domain 1: Describe GHAS Security Features & Functionality (15%)

### 1.1 Describe the GitHub Advanced Security feature set
- Describe what GHAS is and what features it includes (secret scanning, code scanning, Dependabot)
- Identify which GHAS features are available on GitHub Free vs GHEC vs GHES
- Describe the difference between GHAS on GitHub Enterprise Cloud (GHEC) and GitHub Enterprise Server (GHES)
- Explain the GHAS licensing model (per-unique-committer on private repos; free on public)
- Describe the role of the Security Overview dashboard at the organization level
- Identify who can access Security Overview (organization owners, security managers)

### 1.2 Describe how GHAS integrates with GitHub
- Explain how GHAS integrates with pull requests (PR checks, blocking merge)
- Describe repository rulesets and how they can enforce GHAS requirements
- Describe the Security Manager role and its permissions
- Explain how GHAS features can be enabled at the organization level vs. repository level

### 1.3 Describe the GitHub Advisory Database
- Define the GitHub Advisory Database and its scope
- Distinguish between GitHub-reviewed advisories and unreviewed advisories
- Explain how the Advisory Database powers Dependabot alerts
- Identify CVE and GHSA identifier formats

**Study resources:** [docs/01-ghas-overview.md](../docs/01-ghas-overview.md) · [demos/01-enable-ghas/README.md](../demos/01-enable-ghas/README.md)

---

## Domain 2: Configure and Use Secret Scanning (15%)

### 2.1 Configure secret scanning
- Enable secret scanning at the repository level
- Enable secret scanning at the organization level
- Configure which users or teams receive secret scanning alerts
- Configure push protection for a repository or organization
- Describe the difference between enabling secret scanning and enabling push protection

### 2.2 Use secret scanning
- Identify and triage secret scanning alerts in the Security tab
- Understand the alert lifecycle: open → resolved (revoked/false positive/used in tests/won't fix)
- Explain what happens when a secret is detected during a push (push protection flow)
- Describe bypass scenarios: when users can bypass push protection and how bypasses are logged
- Understand validity checks: what they are, which providers support them, and that they are GHEC-only

### 2.3 Configure custom secret patterns
- Create a custom secret scanning pattern using Hyperscan-compatible regex
- Use the dry-run feature to test a pattern against repository history before enabling
- Understand the difference between repository-level and organization-level custom patterns
- Describe the limitations of custom patterns (no PCRE lookaheads, Hyperscan syntax)

**Study resources:** [docs/02-secret-scanning.md](../docs/02-secret-scanning.md) · [demos/02-secret-scanning/](../demos/02-secret-scanning/)

---

## Domain 3: Configure and Use Dependabot and Dependency Review (35%)

### 3.1 Configure Dependabot alerts
- Enable Dependabot alerts for a repository
- Enable Dependabot alerts at the organization level
- Understand the sources of vulnerability data (GitHub Advisory Database)
- Configure alert notifications (who gets notified and how)
- Understand the difference between Dependabot alerts and Dependabot security updates

### 3.2 Configure Dependabot security updates
- Enable Dependabot security updates
- Understand the conditions under which Dependabot opens a security update PR
- Configure the `dependabot.yml` file for security update behavior
- Understand how Dependabot handles version compatibility when opening PRs

### 3.3 Configure Dependabot version updates
- Author a complete `dependabot.yml` file
- Configure `package-ecosystem` for all supported ecosystems
- Configure `schedule.interval`, `schedule.day`, `schedule.time`, `schedule.timezone`
- Configure `open-pull-requests-limit`
- Configure `groups` to batch dependency updates into a single PR
- Configure `ignore` rules with `dependency-name` and `versions` (semver ranges)
- Configure `labels`, `reviewers`, `assignees`, `milestone`
- Configure `target-branch`
- Configure `auto-dismissed-stale-prs`

### 3.4 Manage Dependabot alerts and PRs
- Triage and dismiss Dependabot alerts with appropriate dismiss reasons
- Understand auto-dismiss rules and how to configure them
- Review and merge Dependabot security update PRs
- Understand the Dependabot alert lifecycle: open → fixed / dismissed / auto-dismissed

### 3.5 Configure dependency review
- Add the Dependency Review Action to a PR workflow
- Configure `fail-on-severity` threshold
- Configure `deny-licenses` and `allow-licenses` using SPDX license identifiers
- Configure `deny-packages` using package URL (purl) format
- Configure `fail-on-scopes` (runtime/development/unknown)
- Understand the difference between Dependency Review Action and Dependabot

### 3.6 Use dependency graph and SBOM
- Understand the dependency graph and how it is built
- Export an SBOM (Software Bill of Materials) using the GitHub API or UI
- Understand SPDX format (the default SBOM format on GitHub)
- Understand what information is included in an SBOM

**Study resources:** [docs/03-dependabot.md](../docs/03-dependabot.md) · [docs/03-dependency-review.md](../docs/03-dependency-review.md) · [demos/03-dependabot/](../demos/03-dependabot/) · [demos/04-dependency-review/](../demos/04-dependency-review/)

---

## Domain 4: Configure and Use Code Scanning with CodeQL (25%)

### 4.1 Configure code scanning
- Enable code scanning using the default CodeQL setup
- Enable code scanning using advanced setup (custom workflow)
- Understand the difference between default and advanced code scanning setup
- Configure code scanning triggers: push, PR, schedule
- Understand the recommended schedule (weekly) and why

### 4.2 Understand CodeQL
- Describe how CodeQL works (database extraction → query execution → results)
- Identify which languages CodeQL supports and which require a build step
- Distinguish between the three query suites: `code-scanning`, `security-extended`, `security-and-quality`
- Understand what "compiled language" means in the CodeQL context
- Describe how `autobuild` works and when to use a manual build command
- Understand CodeQL's data flow analysis and taint tracking

### 4.3 Configure CodeQL workflows
- Write a valid `codeql.yml` GitHub Actions workflow
- Configure the `language` matrix in `github/codeql-action/init`
- Configure `queries` to override the default query suite
- Configure `config-file` to use an external CodeQL configuration file
- Understand CodeQL configuration file options: `queries`, `paths`, `paths-ignore`

### 4.4 Interpret code scanning results
- Find and triage code scanning alerts in the Security tab
- Understand alert severity levels (critical, high, medium, low) and their mapping to SARIF levels
- Use "Show paths" to trace data flow for taint-tracking alerts
- Dismiss alerts with appropriate reasons (false positive, used in tests, tolerable risk)
- Filter alerts by severity, rule, branch, and state

### 4.5 Understand SARIF
- Describe what SARIF is (Static Analysis Results Interchange Format)
- Identify the SARIF version GitHub accepts (2.1.0)
- Understand key SARIF fields: `tool.driver.name`, `results[].ruleId`, `results[].level`, `results[].locations`
- Upload a 3rd-party SARIF file using `github/codeql-action/upload-sarif`
- Understand the `partialFingerprints` field and its role in deduplication

### 4.6 Use code scanning at scale
- Configure code scanning at the organization level using default setup
- Use Repository Rulesets to require code scanning results before merge
- Understand the interaction between code scanning and branch protection

**Study resources:** [docs/04-code-scanning.md](../docs/04-code-scanning.md) · [docs/04-codeql-deep-dive.md](../docs/04-codeql-deep-dive.md) · [demos/05-code-scanning/](../demos/05-code-scanning/)

---

## Domain 5: GHAS Best Practices, Results & Corrective Measures (10%)

### 5.1 Interpret GHAS results
- Distinguish between alert types (secret scanning vs. code scanning vs. Dependabot)
- Understand how alert severity is determined for each alert type
- Understand CVSS scoring and its relationship to Dependabot alert severity
- Map CWE identifiers to CodeQL rules
- Interpret the Security Overview dashboard at the organization level

### 5.2 Apply corrective measures
- Prioritize remediation based on severity and exploitability
- Understand when to dismiss vs. fix an alert
- Apply appropriate dismiss reasons for each alert type
- Understand the implications of dismissing a high/critical alert
- Configure auto-dismiss rules for Dependabot alerts

### 5.3 Implement GHAS at scale
- Enable GHAS across an organization using the Security Overview or API
- Configure organization-level policies for secret scanning and push protection
- Use Repository Rulesets to enforce code scanning requirements
- Understand the Security Manager role and when to assign it
- Describe strategies for rolling out GHAS in a large organization

### 5.4 Maintain and improve security posture
- Monitor alert trends over time using Security Overview
- Use SBOM exports for compliance and audit purposes
- Configure security policies (SECURITY.md)
- Understand responsible disclosure and coordinated vulnerability disclosure (CVD)

**Study resources:** [docs/05-best-practices.md](../docs/05-best-practices.md) · [demos/06-security-at-scale/](../demos/06-security-at-scale/)
