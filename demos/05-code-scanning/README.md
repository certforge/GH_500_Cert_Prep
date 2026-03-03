# Demo 05: Code Scanning with CodeQL

> **Domain:** 4 — Configure and Use Code Scanning with CodeQL
> **Goal:** Enable CodeQL scanning, understand the results, and upload 3rd-party SARIF.

---

## Prerequisites

- GHAS enabled on the repository
- Repository admin access
- GitHub Actions enabled

---

## What's in This Demo Directory

| File | Purpose |
|------|---------|
| `codeql-analysis.yml` | Annotated CodeQL workflow covering multiple languages |
| `vulnerable-app/app.py` | Python app with **intentional** SQL injection and XSS |
| `vulnerable-app/app.js` | JavaScript app with **intentional** prototype pollution and injection |
| `sarif-upload-example.yml` | Workflow showing 3rd-party SARIF upload |

> [!WARNING]
> The code in `vulnerable-app/` contains **real vulnerability patterns** that CodeQL will flag. These vulnerabilities are **intentional** for educational purposes. Never use this code in a production environment.

---

## Part 1: Enable CodeQL — Default Setup (Fastest)

The default setup requires no workflow file:

1. **Settings** → **Code security and analysis**
2. Under **Code scanning**, click **Set up** → **Default**
3. GitHub detects your repository's languages
4. Select query suite (default or extended)
5. Click **Enable CodeQL**

A hidden workflow runs automatically. Results appear in **Security > Code scanning**.

---

## Part 2: Enable CodeQL — Advanced Setup (This Demo)

For full control, use the `codeql-analysis.yml` workflow:

```bash
mkdir -p .github/workflows
cp demos/05-code-scanning/codeql-analysis.yml .github/workflows/codeql.yml
git add .github/workflows/codeql.yml
git commit -m "ci: add CodeQL analysis workflow"
git push
```

The workflow runs on push to main, on PRs, and weekly on schedule.

---

## Part 3: Trigger a Scan

```bash
# Make a small change to trigger the push event
echo "# CodeQL demo" >> README.md
git add README.md
git commit -m "docs: trigger CodeQL scan"
git push
```

Navigate to **Actions** → **CodeQL Analysis** to watch the workflow run.

After completion, go to **Security > Code scanning alerts** to see results.

---

## Part 4: Understand the Vulnerable App Results

When CodeQL scans `vulnerable-app/app.py` and `vulnerable-app/app.js`, it should detect:

### Expected Python Alerts (`app.py`)

| Alert | CWE | Location |
|-------|-----|----------|
| SQL Injection | CWE-89 | `get_user()` function |
| Reflected XSS | CWE-79 | `search()` function |

### Expected JavaScript Alerts (`app.js`)

| Alert | CWE | Location |
|-------|-----|----------|
| Prototype Pollution | CWE-400 | `mergeConfig()` function |
| SQL Injection | CWE-89 | `findUser()` function |

### Viewing Alert Details

1. Click an alert in **Security > Code scanning**
2. Read the rule description
3. Click **Show paths** (for taint-tracking alerts) to see the data flow from user input to vulnerable sink
4. Note: "Show paths" is only available for `path-problem` kind queries

---

## Part 5: Triage and Dismiss an Alert

For a false positive:

```bash
# Get alert number from Security tab URL, then dismiss via API
gh api \
  --method PATCH \
  repos/{owner}/{repo}/code-scanning/alerts/1 \
  --field state=dismissed \
  --field dismissed_reason="false positive" \
  --field dismissed_comment="Test input in this function is hardcoded; not user-controlled"
```

Via UI: Open the alert → **Dismiss alert** → select reason → confirm.

---

## Part 6: Upload 3rd-Party SARIF

To upload results from another tool (Semgrep, Snyk Code, Checkov, etc.):

```bash
# Assuming you have a SARIF file from a 3rd-party scanner
SARIF_FILE="results.sarif"

# Upload via API
gh api \
  --method POST \
  repos/{owner}/{repo}/code-scanning/sarifs \
  --field sarif="$(gzip -c ${SARIF_FILE} | base64)" \
  --field ref="refs/heads/main" \
  --field commit_sha="$(git rev-parse HEAD)" \
  --field tool_name="Semgrep"

# Or use the upload-sarif action in a workflow (see sarif-upload-example.yml)
```

---

## Part 7: List Code Scanning Alerts via API

```bash
# List all open code scanning alerts
gh api repos/{owner}/{repo}/code-scanning/alerts \
  --field state=open \
  --jq '.[] | {
    number: .number,
    rule: .rule.id,
    severity: .rule.severity,
    location: .most_recent_instance.location.path
  }'

# Filter by severity
gh api repos/{owner}/{repo}/code-scanning/alerts \
  --field severity=critical \
  --jq '.[].rule.id'

# Get a specific alert with full details
gh api repos/{owner}/{repo}/code-scanning/alerts/1
```

---

## Key Exam Points for This Demo

> [!IMPORTANT]
> - `security-events: write` permission is required to upload code scanning results
> - Swift code scanning requires `macos-latest` runner — not ubuntu
> - The `category` field in the `analyze` step is required when running multiple language scans
> - SARIF 2.1.0 is the required format — GitHub will reject other versions
> - Alert severity in GitHub is determined by `security-severity` in the SARIF, not just `level`
