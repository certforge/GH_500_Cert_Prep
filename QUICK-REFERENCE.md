# GH-500 Quick Reference Cheat Sheet

> Printable single-page reference for the GH-500: GitHub Advanced Security exam.

---

## Domain 1: GHAS Features & Functionality (15%)

| Concept | Key Facts |
|---------|-----------|
| GHAS License | Per-unique-committer on private repos; free on public repos |
| GHAS Features | Secret scanning, Code scanning (CodeQL), Dependabot, Security overview |
| GHEC | Cloud-hosted; all GHAS features available |
| GHES | Self-hosted; feature availability depends on version (3.0+) |
| Security Overview | Org-level dashboard; requires org owner or security manager role |
| Security Manager Role | Org role; can view all alerts, configure GHAS, but not administer org |
| Repository Rulesets | Enforce branch protection + code scanning requirements org-wide |
| GitHub Advisory Database | Powers Dependabot alerts; contains CVE + GitHub-reviewed advisories |

---

## Domain 2: Secret Scanning (15%)

### Key Settings

| Setting | Location | Notes |
|---------|----------|-------|
| Enable secret scanning | Repo Settings > Security > Code security and analysis | Per-repo or org-wide |
| Enable push protection | Repo Settings > Security > Push protection | Requires secret scanning enabled first |
| Custom patterns | Repo Settings > Security > Custom patterns | Hyperscan-compatible regex |
| Validity checks | Automatically run for supported partner patterns | Not available on GHES |
| Alert notification | Secret scanning alert in Security tab | Email + GitHub notification |

### Push Protection Behavior

| Scenario | Behavior |
|----------|----------|
| Secret detected on push | Push is **blocked** with explanation |
| User bypasses (allowed if org permits) | Alert created; bypass reason logged |
| Push protection on PRs | Checks diff, blocks merge if secret detected |
| Dry run for custom patterns | Test pattern against repo history before enabling |

### Supported Pattern Types

| Type | Example |
|------|---------|
| GitHub tokens | `ghp_`, `ghs_`, `github_pat_` |
| Cloud provider keys | AWS, GCP, Azure, Slack, Stripe |
| Custom patterns | User-defined Hyperscan regex |

---

## Domain 3: Dependabot & Dependency Review (35%) ← HEAVIEST

### dependabot.yml Core Options

```yaml
version: 2
updates:
  - package-ecosystem: "npm"        # npm | pip | maven | gradle | nuget | docker
                                    # gomod | cargo | composer | bundler | hex | pub
    directory: "/"                  # Path to manifest file
    schedule:
      interval: "weekly"            # daily | weekly | monthly
      day: "monday"                 # For weekly; day of week
      time: "04:00"                 # UTC time
      timezone: "America/New_York"
    open-pull-requests-limit: 10    # Default: 5; 0 = disable version updates
    target-branch: "main"           # Branch to open PRs against
    groups:                         # Group multiple deps into one PR
      dev-dependencies:
        dependency-type: "development"
    ignore:
      - dependency-name: "lodash"
        versions: ["4.x"]           # Semver range
    labels:
      - "dependencies"
    reviewers:
      - "octocat"
    auto-dismissed-stale-prs: true  # Dismiss stale PRs if update exists
```

### Dependabot Alert Lifecycle

| State | Meaning |
|-------|---------|
| Open | Active vulnerability, no fix applied |
| Fixed | Fix merged (Dependabot PR or manual) |
| Dismissed | Manually dismissed with reason |
| Auto-dismissed | Matches an auto-dismiss rule |

### Dismiss Reasons (Dependabot & Code Scanning)

- `tolerable_risk` — risk accepted
- `no_bandwidth` — not fixing now
- `inaccurate` — false positive
- `not_used` — vulnerable code path not used
- `test_code` — only affects tests

### Dependency Review Action

```yaml
- name: Dependency Review
  uses: actions/dependency-review-action@v4
  with:
    fail-on-severity: moderate       # low | moderate | high | critical
    deny-licenses: GPL-2.0, AGPL-3.0 # Block specific SPDX licenses
    allow-licenses: MIT, Apache-2.0
    deny-packages: pkg:npm/lodash    # Block specific packages (purl format)
    fail-on-scopes: runtime          # runtime | development | unknown
```

### SBOM Export

```bash
# Via API
GET /repos/{owner}/{repo}/dependency-graph/sbom
# Returns CycloneDX or SPDX format (SPDX 2.3 default)
```

---

## Domain 4: Code Scanning & CodeQL (25%)

### CodeQL Workflow Triggers

```yaml
on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main]
  schedule:
    - cron: '0 2 * * 1'   # Weekly Monday 2am UTC — recommended
```

### CodeQL Language Support

| Language | Build Required? | Ecosystem |
|---------|----------------|-----------|
| C / C++ | Yes (autobuild or manual) | Compiled |
| C# | Yes (autobuild or manual) | Compiled |
| Java / Kotlin | Yes (autobuild or manual) | Compiled |
| Swift | Yes (autobuild or manual) | Compiled |
| Go | No | Interpreted |
| JavaScript / TypeScript | No | Interpreted |
| Python | No | Interpreted |
| Ruby | No | Interpreted |

### CodeQL Query Suites

| Suite | Queries | Use Case |
|-------|---------|----------|
| `code-scanning` (default) | ~300 | High precision, low noise |
| `security-extended` | ~400 | More coverage, some lower confidence |
| `security-and-quality` | ~500 | Maintainability + security |

### Key CodeQL Actions

| Action | Purpose |
|--------|---------|
| `github/codeql-action/init@v3` | Initialize CodeQL for language |
| `github/codeql-action/autobuild@v3` | Auto-build compiled languages |
| `github/codeql-action/analyze@v3` | Run queries, upload results |
| `github/codeql-action/upload-sarif@v3` | Upload 3rd-party SARIF results |

### SARIF Key Fields

| Field | Description |
|-------|-------------|
| `runs[].tool.driver.name` | Tool name |
| `runs[].results[].ruleId` | Rule/query identifier |
| `runs[].results[].level` | `error`, `warning`, `note` |
| `runs[].results[].locations` | File + line number |
| `runs[].results[].message.text` | Alert message |
| `runs[].results[].partialFingerprints` | Deduplication key |

### Alert Severity Levels

| SARIF Level | GitHub Severity | Default PR Gate |
|-------------|----------------|----------------|
| `error` | Critical / High | Blocks PR merge (if required) |
| `warning` | Medium | Does not block by default |
| `note` | Low | Does not block |

---

## Domain 5: Best Practices, Results & Corrective Measures (10%)

### CVE vs CWE

| | CVE | CWE |
|--|-----|-----|
| **Stands for** | Common Vulnerabilities & Exposures | Common Weakness Enumeration |
| **Identifies** | Specific vulnerability in specific software version | Class of weakness in code/design |
| **Format** | CVE-2024-12345 | CWE-89 (SQL Injection) |
| **Maintained by** | MITRE / NVD | MITRE |
| **Used in** | Dependabot alerts, advisories | CodeQL rules, SARIF ruleId |
| **CVSS Score** | Attached to CVE (0–10 scale) | Not scored |

### CVSS Severity Thresholds

| Score | Severity |
|-------|---------|
| 0.0 | None |
| 0.1–3.9 | Low |
| 4.0–6.9 | Medium |
| 7.0–8.9 | High |
| 9.0–10.0 | Critical |

### Repository Rulesets for GHAS

| Rule Type | Effect |
|-----------|--------|
| Require code scanning results | Block merge if CodeQL alerts above threshold |
| Require status checks | Enforce Dependency Review workflow passes |
| Restrict pushes | Prevent direct push to protected branch |
| Require signed commits | Enforce commit signing |

### Security Policy Best Practices

- Define contact method (security@company.com or SECURITY.md)
- Set supported version matrix
- Define disclosure timeline (typically 90 days)
- Link from repo root as `.github/SECURITY.md`

---

## Key Commands & API Endpoints

### GitHub CLI

```bash
# List secret scanning alerts
gh secret-scanning list --repo owner/repo

# List code scanning alerts
gh api repos/owner/repo/code-scanning/alerts --paginate

# List Dependabot alerts
gh api repos/owner/repo/dependabot/alerts --paginate

# Enable GHAS features via API
gh api --method PATCH repos/owner/repo \
  --field security_and_analysis='{"advanced_security":{"status":"enabled"}}'

# Generate SBOM
gh api repos/owner/repo/dependency-graph/sbom > sbom.json

# Upload SARIF
gh api --method POST repos/owner/repo/code-scanning/sarifs \
  --field sarif="$(gzip -c results.sarif | base64)" \
  --field ref="refs/heads/main" \
  --field commit_sha="$(git rev-parse HEAD)"
```

### CodeQL CLI

```bash
# Create database
codeql database create mydb --language=javascript

# Analyze database
codeql database analyze mydb \
  javascript-code-scanning.qls \
  --format=sarif-latest \
  --output=results.sarif

# Run a single query
codeql query run /path/to/query.ql --database=mydb
```

---

## Ecosystem Names for dependabot.yml

| Ecosystem | `package-ecosystem` Value | Manifest File |
|-----------|--------------------------|--------------|
| npm / yarn / pnpm | `npm` | `package.json` |
| pip / pipenv / poetry | `pip` | `requirements.txt`, `Pipfile`, `pyproject.toml` |
| Maven | `maven` | `pom.xml` |
| Gradle | `gradle` | `build.gradle` |
| NuGet | `nuget` | `*.csproj`, `packages.config` |
| Docker | `docker` | `Dockerfile` |
| GitHub Actions | `github-actions` | `.github/workflows/*.yml` |
| Go modules | `gomod` | `go.mod` |
| Cargo (Rust) | `cargo` | `Cargo.toml` |
| Composer (PHP) | `composer` | `composer.json` |
| Bundler (Ruby) | `bundler` | `Gemfile` |
| Hex (Elixir) | `hex` | `mix.exs` |
| Pub (Dart/Flutter) | `pub` | `pubspec.yaml` |
| Terraform | `terraform` | `*.tf` |

---

## Common Gotchas

| Gotcha | Correct Understanding |
|--------|----------------------|
| Push protection ≠ secret scanning | Push protection blocks on push; secret scanning alerts post-push |
| Dependabot alerts ≠ security updates | Alerts = inform; Updates = auto-fix PRs; enabled separately |
| CodeQL default suite ≠ all queries | Default is `code-scanning`; use `security-extended` for more coverage |
| Custom secret patterns use Hyperscan regex | Not PCRE — no lookaheads, different syntax |
| GHES validity checks | Not available on GHES; GHEC only |
| GHAS license | Required per unique committer on **private** repos; **not** on public |
| `open-pull-requests-limit: 0` | Disables version updates (not security updates) |
| Security overview scope | Organization-level only; not available at repo level |
| SARIF format version | GitHub accepts SARIF 2.1.0; other versions may fail upload |
| Dependency Review vs Dependabot | Dependency Review is a **workflow** for PRs; Dependabot runs on schedule |
