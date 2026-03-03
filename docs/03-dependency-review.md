# Domain 3: Dependency Review (35%)

> **Exam weight:** Part of Domain 3 (35% total). Dependency Review is a distinct feature from Dependabot — it is a PR-based workflow check, not a scheduled alert system.

---

> [!NOTE]
> **Key Exam Points:**
> - Dependency Review is implemented as a **GitHub Actions workflow** using `actions/dependency-review-action`
> - It checks **pull requests** for newly introduced vulnerable or license-incompatible dependencies
> - It requires GHAS license for private repos (free for public repos)
> - `fail-on-severity` threshold controls what severity blocks the PR
> - `deny-licenses` uses **SPDX identifiers** — not license names
> - `deny-packages` uses **purl (package URL) format**
> - SBOM exports use **SPDX 2.3** format

---

## What Is Dependency Review?

Dependency Review is a GitHub feature that analyzes pull requests for:
- Newly introduced dependencies with known vulnerabilities
- Dependencies with incompatible or forbidden licenses
- Dependencies that have been explicitly blocked by your organization

It runs as a **GitHub Actions workflow** and can block PR merging if it finds issues.

---

## Dependency Review vs. Dependabot

| Aspect | Dependency Review | Dependabot |
|--------|------------------|-----------|
| **When it runs** | On every PR that changes dependencies | On schedule (or when new CVE is published) |
| **What it checks** | Changes introduced in the PR diff | All existing dependencies |
| **Output** | Workflow status (pass/fail) | Security alerts + optional PRs |
| **Blocks merge?** | Yes (if configured as required status check) | No — Dependabot alerts don't block merges |
| **Config file** | `.github/workflows/dependency-review.yml` | `.github/dependabot.yml` |
| **GHAS required?** | Yes (private repos) | No (alerts/updates are free) |

---

## Implementing the Dependency Review Action

### Minimum Workflow

```yaml
# .github/workflows/dependency-review.yml
name: Dependency Review

on:
  pull_request:
    branches: [main, develop]  # Only run on PRs targeting these branches

permissions:
  contents: read                # Required to read the dependency graph

jobs:
  dependency-review:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Dependency Review
        uses: actions/dependency-review-action@v4
```

### Full Configuration with All Options

```yaml
name: Dependency Review

on:
  pull_request:
    branches: [main]

permissions:
  contents: read
  pull-requests: write   # Required to post comments on PRs

jobs:
  dependency-review:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Dependency Review
        uses: actions/dependency-review-action@v4
        with:
          # Fail on vulnerabilities at or above this severity
          # Options: low | moderate | high | critical
          fail-on-severity: high

          # Block dependencies with these licenses (SPDX identifiers)
          deny-licenses: GPL-2.0, GPL-3.0, AGPL-3.0, LGPL-2.0, LGPL-2.1

          # Alternatively, only allow these licenses (allowlist mode)
          # allow-licenses: MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC

          # Block specific packages by package URL (purl)
          deny-packages: >-
            pkg:npm/lodash@4.17.20,
            pkg:pypi/requests@2.25.0

          # Fail if vulnerable dependencies are used in these scopes
          # Options: runtime | development | unknown
          fail-on-scopes: runtime, unknown

          # Post a summary comment on the PR
          comment-summary-in-pr: always  # always | on-failure | never

          # Warn (don't fail) on base branch vulnerabilities
          warn-only: false

          # Retry on rate limiting
          retry-on-snapshot-warnings: true
          retry-on-snapshot-warnings-timeout: 120
```

---

## Configuration Options Reference

| Option | Values | Default | Description |
|--------|--------|---------|-------------|
| `fail-on-severity` | `low`, `moderate`, `high`, `critical` | `low` | Minimum severity to fail the check |
| `deny-licenses` | SPDX identifiers (comma-separated) | None | Licenses that cause failure |
| `allow-licenses` | SPDX identifiers (comma-separated) | None | Allowlist mode — all others fail |
| `deny-packages` | purl format (comma-separated) | None | Specific packages to block |
| `allow-packages` | purl format (comma-separated) | None | Allowlist — all others allowed |
| `fail-on-scopes` | `runtime`, `development`, `unknown` | `runtime` | Which dependency scopes to check |
| `comment-summary-in-pr` | `always`, `on-failure`, `never` | `never` | Whether to post PR comment |
| `warn-only` | `true`, `false` | `false` | Warn instead of failing |

---

## License Identifiers (SPDX)

The exam may test knowledge of SPDX license identifier syntax.

| License | SPDX Identifier | Type |
|---------|----------------|------|
| MIT License | `MIT` | Permissive |
| Apache License 2.0 | `Apache-2.0` | Permissive |
| BSD 2-Clause | `BSD-2-Clause` | Permissive |
| BSD 3-Clause | `BSD-3-Clause` | Permissive |
| ISC License | `ISC` | Permissive |
| GNU GPL v2 | `GPL-2.0` | Copyleft |
| GNU GPL v3 | `GPL-3.0` | Copyleft |
| GNU AGPL v3 | `AGPL-3.0` | Copyleft |
| GNU LGPL v2.1 | `LGPL-2.1` | Weak copyleft |

> [!TIP]
> For commercial software, organizations typically deny `GPL-*` and `AGPL-*` licenses because they require source code disclosure. The `allow-licenses` approach is safer — it only permits explicitly approved licenses.

---

## Package URL (purl) Format

Package URLs uniquely identify a package across ecosystems. Used in `deny-packages` and `allow-packages`.

```
pkg:{type}/{namespace}/{name}@{version}?{qualifiers}#{subpath}
```

| Component | Description | Example |
|-----------|-------------|---------|
| `type` | Package ecosystem | `npm`, `pypi`, `maven`, `nuget`, `cargo` |
| `namespace` | Scope or group (optional) | `@babel` for scoped npm, `org.apache` for Maven |
| `name` | Package name | `lodash` |
| `version` | Specific version (optional) | `4.17.20` |

### Examples

```
pkg:npm/lodash@4.17.20          # Specific version of lodash
pkg:npm/%40babel/core@7.0.0     # Scoped npm package (@babel/core)
pkg:pypi/requests@2.28.0        # Python package
pkg:maven/org.apache.struts/struts2-core@2.5.29  # Maven artifact
pkg:nuget/Newtonsoft.Json@13.0.1   # NuGet package
```

---

## Dependency Graph and SBOM

### Dependency Graph

The dependency graph is GitHub's representation of all dependencies in a repository, built by parsing manifest files. It is the foundation for both Dependabot alerts and dependency review.

| Manifest Type | Ecosystem | Parsed From |
|--------------|-----------|-------------|
| `package.json` | npm | Dependency names + versions |
| `package-lock.json` / `yarn.lock` | npm | Exact resolved versions (more accurate) |
| `requirements.txt` | pip | Pinned or unpinned versions |
| `Pipfile.lock` | pip | Exact locked versions |
| `pom.xml` | Maven | Direct + transitive dependencies |
| `go.sum` | Go | Exact checksums |

> [!NOTE]
> Lock files provide more accurate dependency information than manifest files. If both exist, GitHub uses the lock file for the dependency graph.

### SBOM Export

An SBOM (Software Bill of Materials) is a machine-readable inventory of all software components in a project.

```bash
# Export SBOM via API (SPDX 2.3 format)
gh api repos/{owner}/{repo}/dependency-graph/sbom > sbom.spdx.json

# The response includes:
# - spdxVersion: "SPDX-2.3"
# - creationInfo (tool, timestamp)
# - packages[] — one entry per dependency
#   - name, versionInfo, downloadLocation
#   - licenseConcluded, licenseDeclared
#   - SPDXID
```

### SBOM Formats

| Format | GitHub Support | Use Case |
|--------|---------------|---------|
| SPDX 2.3 | ✅ (default) | Open source compliance, licensing |
| CycloneDX 1.4 | ✅ | Security, supply chain risk |

---

## Making Dependency Review a Required Check

To block PR merges when Dependency Review fails:

1. Create the dependency review workflow (`.github/workflows/dependency-review.yml`)
2. Go to **Settings > Branches > Branch protection rules** (or Rulesets)
3. Add **Required status checks**
4. Add the job name: `dependency-review`

> [!TIP]
> Use **Repository Rulesets** instead of legacy branch protection rules — they support organization-wide enforcement.

---

## Common Gotchas

| Gotcha | Correct Understanding |
|--------|-----------------------|
| "Dependency Review is part of Dependabot" | They are **separate features**. Dependency Review is a workflow action; Dependabot is an alert + PR system |
| "`fail-on-severity: low` means only low alerts fail" | It means alerts at `low` severity **or higher** fail. It's a minimum threshold, not an exact match |
| "License checking uses license names" | License checking uses **SPDX identifiers** (e.g., `MIT`, `Apache-2.0`), not full license names |
| "Dependency Review requires GHAS on public repos" | Dependency Review is **free on public repos** — no GHAS license needed |
| "SBOM is only for compliance" | SBOM is also used for vulnerability management, license compliance, and supply chain security audits |
| "`fail-on-scopes: development`" | This fails if dev dependencies have vulnerabilities — add only if you want that strictness |

---

## Summary

| Concept | Key Fact |
|---------|----------|
| What it is | GitHub Actions workflow that checks PRs for vulnerable/unlicensed dependencies |
| Action | `actions/dependency-review-action@v4` |
| `fail-on-severity` | Minimum severity that fails the check (low/moderate/high/critical) |
| `deny-licenses` | SPDX identifiers of forbidden licenses |
| `deny-packages` | purl format for specific packages |
| `fail-on-scopes` | Which dep scopes to enforce (runtime/development/unknown) |
| SBOM format | SPDX 2.3 (default) or CycloneDX 1.4; exported via API |
| Blocking merge | Make dependency-review job a required status check |
| vs. Dependabot | PR-time check; Dependabot is scheduled; both are needed for full coverage |
