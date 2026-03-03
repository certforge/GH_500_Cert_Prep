# Domain 4: Configure and Use Code Scanning (25%)

> **Exam weight:** 25% — Expect questions on workflow configuration, language support, SARIF, alert triage, and the difference between default setup and advanced setup.

---

> [!NOTE]
> **Key Exam Points:**
> - Code scanning has two setup modes: **default** (zero-config) and **advanced** (custom workflow)
> - Compiled languages (C, C++, C#, Java, Kotlin, Swift) require a build step
> - SARIF 2.1.0 is the format GitHub accepts for code scanning results
> - Recommended scan schedule: weekly via cron — catches new queries even when code doesn't change
> - CodeQL is not the only tool — any SARIF-producing tool can upload results
> - `fail-on` in the workflow controls when the workflow exits non-zero (for PR gates)

---

## What Is Code Scanning?

Code scanning is a GHAS feature that analyzes source code for security vulnerabilities using static analysis. The primary engine is **CodeQL**, GitHub's semantic analysis tool, but any SARIF-compatible static analysis tool can upload results.

Code scanning alerts appear in the **Security > Code scanning** tab.

---

## Default Setup vs. Advanced Setup

| Aspect | Default Setup | Advanced Setup |
|--------|---------------|---------------|
| **Configuration** | No file needed — configured in UI | Requires `.github/workflows/codeql.yml` |
| **Customization** | Limited (query suite, languages, schedule) | Full control over all workflow options |
| **Who manages the workflow?** | GitHub (hidden managed workflow) | You |
| **Where to enable** | Settings > Security > Code security and analysis | Add workflow file to repo |
| **Query updates** | Automatic | Controlled by action version pin |
| **Best for** | Most repositories — quick enablement | Complex builds, custom queries, org-specific config |

> [!TIP]
> Default setup is the recommended starting point. Switch to advanced setup when you need custom build commands, specific query suites, or integration with non-standard CI.

---

## Code Scanning Workflow Anatomy

```yaml
name: CodeQL Analysis

on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main]
  schedule:
    - cron: '0 2 * * 1'    # Weekly Monday at 2am UTC (recommended)

jobs:
  analyze:
    name: Analyze (${{ matrix.language }})
    runs-on: ubuntu-latest   # Use macos-latest for Swift; windows-latest for some .NET

    permissions:
      actions: read
      contents: read
      security-events: write  # Required to upload code scanning results

    strategy:
      fail-fast: false
      matrix:
        language: [javascript-typescript, python]
        # Valid values: c-cpp, csharp, go, java-kotlin,
        #               javascript-typescript, python, ruby, swift

    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Initialize CodeQL
        uses: github/codeql-action/init@v3
        with:
          languages: ${{ matrix.language }}
          # Override default query suite:
          queries: security-extended
          # Use a config file for more options:
          # config-file: ./.github/codeql-config.yml

      # For compiled languages only — can use autobuild or manual build
      - name: Autobuild
        uses: github/codeql-action/autobuild@v3
        # Only needed for: c-cpp, csharp, java-kotlin, swift

      # If autobuild fails, replace with manual build:
      # - name: Manual build
      #   run: |
      #     make clean
      #     make all

      - name: Perform CodeQL Analysis
        uses: github/codeql-action/analyze@v3
        with:
          category: "/language:${{ matrix.language }}"
          # Control when the step fails:
          # fail-on: error   # Fails if CodeQL produces any errors (not the same as alert severity)
```

---

## Language Support Matrix

| Language Group | Matrix Value | Build Required? | Runner OS |
|---------------|-------------|----------------|-----------|
| C / C++ | `c-cpp` | Yes | ubuntu, windows, macos |
| C# / .NET | `csharp` | Yes | ubuntu, windows |
| Go | `go` | No | ubuntu, windows, macos |
| Java / Kotlin | `java-kotlin` | Yes | ubuntu, windows, macos |
| JavaScript / TypeScript | `javascript-typescript` | No | ubuntu, windows, macos |
| Python | `python` | No | ubuntu, windows, macos |
| Ruby | `ruby` | No | ubuntu, windows, macos |
| Swift | `swift` | Yes | macos only |

> [!WARNING]
> Swift analysis **must** run on macOS runners. Using `ubuntu-latest` with Swift will fail. This is a commonly tested gotcha.

---

## Query Suites

| Suite | `queries:` Value | Query Count | Use Case |
|-------|----------------|-------------|---------|
| Default (code-scanning) | `security-and-quality` or omit | ~300 | Balanced — high precision, low noise |
| Security-extended | `security-extended` | ~400 | Broader security coverage, some lower confidence |
| Security-and-quality | `security-and-quality` | ~500 | Security + code quality/maintainability |

> [!IMPORTANT]
> The **default** query suite is the `code-scanning` suite. However, GitHub may use the name `security-and-quality` in the default setup UI. Know both names — they refer to different things depending on context. In the `queries:` field of the workflow, use `security-extended` for the extended suite.

---

## CodeQL Configuration File

For advanced control, reference a configuration file:

```yaml
# .github/codeql-config.yml
name: "Custom CodeQL Config"

queries:
  - uses: security-extended     # Use a built-in query suite

# Override with a specific query pack
# queries:
#   - uses: codeql/javascript-queries@latest
#     from: codeql/javascript-queries
#     path: Security/CWE-079/ReflectedXss.ql

paths:
  - src/                        # Only analyze these paths

paths-ignore:
  - "**/*.test.js"              # Exclude test files
  - node_modules/
  - dist/
```

---

## SARIF: Static Analysis Results Interchange Format

SARIF 2.1.0 is the format GitHub uses for code scanning results. Understanding SARIF is exam-critical.

### Key SARIF Fields

```json
{
  "$schema": "https://raw.githubusercontent.com/oasis-tcs/sarif-spec/master/Schemata/sarif-schema-2.1.0.json",
  "version": "2.1.0",
  "runs": [
    {
      "tool": {
        "driver": {
          "name": "CodeQL",
          "version": "2.14.0",
          "rules": [
            {
              "id": "js/sql-injection",
              "name": "SqlInjection",
              "shortDescription": { "text": "Database query built from user-controlled sources" },
              "properties": {
                "tags": ["security", "correctness"],
                "problem.severity": "error",
                "security-severity": "8.8"
              }
            }
          ]
        }
      },
      "results": [
        {
          "ruleId": "js/sql-injection",
          "level": "error",                   // error | warning | note
          "message": { "text": "..." },
          "locations": [
            {
              "physicalLocation": {
                "artifactLocation": { "uri": "src/app.js" },
                "region": { "startLine": 42, "startColumn": 5 }
              }
            }
          ],
          "partialFingerprints": {            // Used for deduplication
            "primaryLocationLineHash": "abc123"
          },
          "relatedLocations": [...]           // For taint-tracking "show paths"
        }
      ]
    }
  ]
}
```

### SARIF Level to GitHub Severity Mapping

| SARIF `level` | GitHub Severity | `security-severity` Score |
|--------------|----------------|--------------------------|
| `error` | Critical (9.0–10.0) or High (7.0–8.9) | Determined by `security-severity` |
| `warning` | Medium (4.0–6.9) | Determined by `security-severity` |
| `note` | Low (0.1–3.9) | Determined by `security-severity` |
| `none` | None | N/A |

---

## Uploading 3rd-Party SARIF Results

Any SARIF-producing tool (Semgrep, Checkmarx, Snyk Code, etc.) can upload results to GitHub:

```yaml
- name: Upload SARIF results
  uses: github/codeql-action/upload-sarif@v3
  with:
    sarif_file: results.sarif          # Path to SARIF file
    category: "semgrep"                # Label for this tool's results
    # checkout_path: ${{ github.workspace }}  # Optional: base path for locations
  if: always()   # Upload even if the scan step failed
```

> [!NOTE]
> `upload-sarif` requires the `security-events: write` permission in the job. Without it, the upload fails silently or returns a permissions error.

---

## Alert Interpretation

### Alert States

| State | Meaning |
|-------|---------|
| Open | Active alert; not yet remediated or dismissed |
| Fixed | The code was changed; the alert no longer triggers |
| Dismissed | Manually dismissed; underlying code not changed |

### Dismiss Reasons (Code Scanning)

| Reason | When to Use |
|--------|-------------|
| `false positive` | The alert is not a real vulnerability |
| `used in tests` | Only occurs in test code; no production risk |
| `won't fix` | Risk accepted; not fixing at this time |

### "Show Paths" (Taint Tracking)

For data flow / taint tracking alerts, the "Show paths" link traces the flow of untrusted data from **source** (user input) through **sanitizers** to **sink** (dangerous operation like a SQL query). This is how CodeQL identifies SQL injection and XSS vulnerabilities.

---

## Common Gotchas

| Gotcha | Correct Understanding |
|--------|-----------------------|
| "Autobuild works for all languages" | Autobuild only works for compiled languages. Interpreted languages (Python, JS, Ruby, Go) don't need a build step |
| "CodeQL `error` level means the tool errored" | `error` is a SARIF **severity level** for alerts, not a tool execution error |
| "Swift runs on ubuntu-latest" | Swift code scanning **requires macOS runners** |
| "Default setup uses the same queries as advanced" | Default setup may use a different default query suite than what you configure in a manual workflow |
| "SARIF 2.0 works with GitHub" | GitHub requires **SARIF 2.1.0** — other versions may fail |
| "Code scanning blocks PRs by default" | Code scanning does NOT block PRs by default — you must configure required status checks in branch protection/rulesets |

---

## Summary

| Concept | Key Fact |
|---------|----------|
| Default setup | Zero-config UI option; GitHub manages hidden workflow |
| Advanced setup | Custom `.github/workflows/codeql.yml`; full control |
| Compiled languages | C, C++, C#, Java, Kotlin, Swift — require build step |
| Interpreted languages | Go, JavaScript/TypeScript, Python, Ruby — no build needed |
| Swift requirement | macOS runner only |
| Query suites | `code-scanning` (default), `security-extended`, `security-and-quality` |
| SARIF version | 2.1.0 required |
| 3rd-party SARIF | `upload-sarif` action; requires `security-events: write` |
| PR gating | Requires code scanning job as required status check |
| Schedule | Weekly cron recommended — catches new queries |
