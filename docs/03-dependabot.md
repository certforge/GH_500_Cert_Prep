# Domain 3: Configure and Use Dependabot (35%)

> **Exam weight:** 35% — The heaviest domain. Expect deep questions on `dependabot.yml` syntax, alert lifecycle, dismiss reasons, and the difference between alerts/security updates/version updates.

---

> [!NOTE]
> **Key Exam Points:**
> - Three distinct Dependabot capabilities: Alerts (free), Security Updates (free), Version Updates (configurable)
> - `open-pull-requests-limit: 0` disables **version updates only** — security updates are unaffected
> - `groups` batches version update PRs — does NOT apply to security updates by default
> - Dependabot Alerts are powered by the GitHub Advisory Database
> - Auto-dismiss rules can automatically close low-severity or development-only alerts

---

## Three Dependabot Capabilities

| Capability | Trigger | Output | License Required? |
|-----------|---------|--------|------------------|
| **Dependabot Alerts** | New CVE in Advisory DB matching a dependency | Security alert in Security tab | No — free for all repos |
| **Dependabot Security Updates** | Dependabot alert created | Pull request to bump vulnerable dependency | No — free for all repos |
| **Dependabot Version Updates** | Configured schedule | Pull request to bump dependency to latest | No — free for all repos (config required) |

> [!IMPORTANT]
> Alerts, Security Updates, and Version Updates are **three separate features** that must be enabled independently. Enabling alerts does not enable security updates, and vice versa.

---

## Dependabot Alerts

### How Alerts Are Generated

1. GitHub parses the repository's dependency manifest files (package.json, requirements.txt, pom.xml, etc.) into the **dependency graph**
2. When a new advisory is added to the **GitHub Advisory Database** that matches a dependency in the graph, a Dependabot alert is created
3. Alerts are also created when a new manifest is pushed or when the repo's dependencies change

### Alert Information

Each alert includes:
- Affected package name and version
- Vulnerability description
- CVE / GHSA identifier
- CVSS severity score (Low, Medium, High, Critical)
- Whether a fix is available (patched version)
- Dependency scope (runtime vs. development)

### Alert Lifecycle

```
New CVE in Advisory DB
        ↓
Dependabot Alert Created (Open)
        ↓
   ┌────┴────────────────┐
   ↓                     ↓
Fix merged           Manually dismissed
   ↓                     ↓
Fixed             Dismissed (with reason)
                         ↓
                  Auto-dismissed (by rule)
```

### Alert Dismiss Reasons

| Reason | When to Use |
|--------|-------------|
| `tolerable_risk` | Risk accepted; mitigating controls in place |
| `no_bandwidth` | Will not fix at this time |
| `inaccurate` | False positive; does not actually apply |
| `not_used` | Vulnerable code path is not exercised |
| `test_code` | Only affects test dependencies |

---

## Dependabot Security Updates

When an alert is created for a dependency with a known fix (a patched version), Dependabot Security Updates automatically opens a pull request to update the dependency.

### Conditions for a Security Update PR

- Dependabot Security Updates must be enabled for the repo
- A patched version must exist
- The update must not introduce a breaking change (semver compatible)
- The `open-pull-requests-limit` has not been reached (applies to version updates, but security updates may also be limited)

### Security Updates vs. Version Updates

| Aspect | Security Updates | Version Updates |
|--------|-----------------|----------------|
| **Trigger** | CVE in a dependency | New version available |
| **Controlled by** | Repo settings (on/off) | `dependabot.yml` config |
| **`open-pull-requests-limit`** | Not limited by this setting | Limited by this setting |
| **`groups` applies?** | Not by default | Yes |
| **Required to configure?** | No config needed | Yes, `dependabot.yml` required |

---

## Dependabot Version Updates: dependabot.yml

Version updates require a `.github/dependabot.yml` file. This is the most exam-tested configuration.

### Minimum Valid Configuration

```yaml
version: 2
updates:
  - package-ecosystem: "npm"
    directory: "/"
    schedule:
      interval: "weekly"
```

### Complete Annotated Configuration

```yaml
version: 2           # Always 2 — this is the only supported schema version

updates:
  # ── npm / yarn / pnpm ──────────────────────────────────────────────────────
  - package-ecosystem: "npm"
    directory: "/"              # Path to package.json relative to repo root
    schedule:
      interval: "weekly"        # daily | weekly | monthly
      day: "monday"             # For weekly only: monday–sunday
      time: "04:00"             # 24h UTC time for the check to run
      timezone: "America/New_York"  # IANA timezone; time is converted from this tz

    open-pull-requests-limit: 10  # Max open version-update PRs (default: 5)
                                   # Set to 0 to disable version updates (NOT security updates)
    target-branch: "main"          # Branch to open PRs against (default: default branch)

    # Group multiple deps into one PR
    groups:
      production-dependencies:
        dependency-type: "production"   # production | development
      dev-dependencies:
        dependency-type: "development"
      patch-updates:
        update-types:                   # Alternative: group by semver change type
          - "patch"

    # Ignore specific dependencies or versions
    ignore:
      - dependency-name: "lodash"
        versions: ["4.x", "5.x"]       # Semver ranges to skip
      - dependency-name: "aws-sdk"      # Ignore all versions of this dep
      - dependency-name: "express"
        update-types: ["version-update:semver-major"]  # Skip major updates

    # PR metadata
    labels:
      - "dependencies"
      - "security"
    reviewers:
      - "octocat"
      - "security-team"
    assignees:
      - "octocat"
    milestone: 4                   # Milestone number (integer, not name)
    commit-message:
      prefix: "deps"               # Prefix for commit message
      include: "scope"

    # Auto-dismiss stale PRs when a newer update exists
    auto-dismissed-stale-prs: true

    # Allow specific dependencies (allowlist mode — when you want to restrict what's updated)
    allow:
      - dependency-name: "express"
      - dependency-type: "direct"    # direct | indirect | all | production | development

  # ── pip / Python ───────────────────────────────────────────────────────────
  - package-ecosystem: "pip"
    directory: "/"
    schedule:
      interval: "monthly"

  # ── GitHub Actions ─────────────────────────────────────────────────────────
  - package-ecosystem: "github-actions"
    directory: "/"         # Always "/" for GitHub Actions (scans .github/workflows/)
    schedule:
      interval: "weekly"

  # ── Docker ─────────────────────────────────────────────────────────────────
  - package-ecosystem: "docker"
    directory: "/docker"   # Directory containing Dockerfile
    schedule:
      interval: "weekly"
```

### Package Ecosystem Values (Memorize These)

| Ecosystem | Value | Manifest File |
|-----------|-------|--------------|
| npm / yarn / pnpm | `npm` | `package.json` |
| pip / pipenv / poetry | `pip` | `requirements.txt`, `Pipfile`, `pyproject.toml` |
| Maven | `maven` | `pom.xml` |
| Gradle | `gradle` | `build.gradle` |
| NuGet / .NET | `nuget` | `*.csproj`, `packages.config` |
| Docker | `docker` | `Dockerfile` |
| GitHub Actions | `github-actions` | `.github/workflows/*.yml` |
| Go modules | `gomod` | `go.mod` |
| Cargo (Rust) | `cargo` | `Cargo.toml` |
| Composer (PHP) | `composer` | `composer.json` |
| Bundler (Ruby) | `bundler` | `Gemfile` |
| Hex (Elixir) | `hex` | `mix.exs` |
| Pub (Dart/Flutter) | `pub` | `pubspec.yaml` |
| Terraform | `terraform` | `*.tf` |
| Swift / Xcode | `swift` | `Package.swift` |

---

## Auto-Dismiss Rules

Auto-dismiss rules automatically close Dependabot alerts that match configured criteria. Useful for reducing noise from low-priority alerts.

### Configuring Auto-Dismiss Rules (UI)
1. Go to **Security > Dependabot**
2. Click **Auto-dismiss rules**
3. Create a rule specifying: severity levels, dependency scopes, package names

### Auto-Dismiss vs. Manual Dismiss

| Aspect | Auto-Dismiss | Manual Dismiss |
|--------|-------------|----------------|
| **Who does it** | GitHub (automated) | Developer/security engineer |
| **Trigger** | Rule match at alert creation | User action |
| **Audit trail** | Yes | Yes |
| **Reopens if CVE updated?** | Rule re-evaluates | No automatic reopen |

---

## Common Gotchas

| Gotcha | Correct Understanding |
|--------|-----------------------|
| `open-pull-requests-limit: 0` disables all Dependabot | It only disables **version updates**. Security updates are not affected |
| `groups` applies to security updates | Groups apply to version updates by default. Security update grouping is separate |
| `ignore` blocks security updates | `ignore` affects both version and security updates — use carefully |
| Dependabot works without `dependabot.yml` | True for Dependabot **Alerts** and **Security Updates**. Version updates require `dependabot.yml` |
| `schedule.time` is local time | `schedule.time` is **UTC** unless `schedule.timezone` is specified |
| Dependabot PRs always target the default branch | `target-branch` can override this behavior |

---

## Summary

| Concept | Key Fact |
|---------|----------|
| Alerts | Free; powered by GitHub Advisory Database; no config needed |
| Security Updates | Free; auto-opens PRs for vulnerable deps; enable in settings |
| Version Updates | Requires `dependabot.yml`; configures schedule, groups, ignore, limit |
| `open-pull-requests-limit` | Default 5; 0 disables version updates (not security updates) |
| `groups` | Batches version updates into one PR; multiple group strategies available |
| `ignore` | Skip specific deps or version ranges; semver syntax |
| Auto-dismiss rules | Auto-close alerts matching severity/scope/package criteria |
| Dismiss reasons | `tolerable_risk`, `no_bandwidth`, `inaccurate`, `not_used`, `test_code` |
