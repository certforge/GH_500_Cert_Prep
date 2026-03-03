# Demo 02: Secret Scanning — Enable, Test, and Respond

> **Domain:** 2 — Configure and Use Secret Scanning
> **Goal:** Enable secret scanning and push protection, trigger a test alert, and walk through the response workflow.

---

## Prerequisites

- GHAS enabled on the repository (see Demo 01)
- Repository admin access
- `gh` CLI installed and authenticated

---

## Part 1: Enable Secret Scanning and Push Protection

### Via UI

1. **Settings** → **Code security and analysis**
2. Next to **Secret scanning**, click **Enable**
3. Next to **Push protection**, click **Enable**

### Via API

```bash
export REPO="owner/repo-name"

gh api \
  --method PATCH \
  repos/${REPO} \
  --field security_and_analysis='{
    "secret_scanning": {"status": "enabled"},
    "secret_scanning_push_protection": {"status": "enabled"}
  }'
```

---

## Part 2: Trigger a Test Secret Scanning Alert

GitHub's secret scanning recognizes GitHub Personal Access Tokens (PATs) by pattern. You can trigger a test alert using a **non-functional** placeholder pattern in a non-production branch.

> [!WARNING]
> Never commit real credentials — even for testing. The test below uses a structurally valid but non-functional token pattern. GitHub will still detect the pattern and create an alert (which you can immediately close as a false positive).

### Using a GitHub-Style PAT Pattern (Non-Functional)

```bash
# Create a test file with a GitHub PAT-shaped token (non-functional)
# This will trigger a secret scanning alert in the Security tab
cat > test-secret-pattern.txt << 'EOF'
# This file is for secret scanning demo purposes only.
# The token below matches GitHub's PAT pattern but is not a valid credential.
# EDUCATIONAL USE ONLY — delete this file immediately after the demo.
GITHUB_TOKEN=ghp_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
EOF

git add test-secret-pattern.txt
git commit -m "demo: add non-functional PAT pattern for secret scanning demo"
git push
```

After pushing, navigate to **Security > Secret scanning alerts** to see the alert.

### Expected Alert Details

| Field | Value |
|-------|-------|
| Secret type | GitHub Personal Access Token |
| Repository | Your test repo |
| Location | `test-secret-pattern.txt`, line 4 |
| State | Open |
| Push protection | Not triggered (pushed after the fact) |

---

## Part 3: Test Push Protection

Push protection blocks the push before it reaches GitHub. Test it with a branch push:

```bash
# Create a test branch
git checkout -b demo/push-protection-test

# Add a file with a recognizable secret pattern
cat > credentials-test.txt << 'EOF'
# Push protection demo — non-functional token
API_KEY=ghp_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
EOF

git add credentials-test.txt
git commit -m "test: push protection with PAT pattern"

# This push should be BLOCKED by push protection
git push origin demo/push-protection-test
```

### Expected Output When Push Is Blocked

```
remote: Push rejected.
remote:
remote: GitHub Advanced Security: Push Protection
remote:
remote: Push cannot contain secrets. To push this commit:
remote:   1. Remove the secret from your code.
remote:   2. Contact your admin if you believe this is a false positive.
remote:
remote: Secret type: github_personal_access_token
remote: Secret location: credentials-test.txt, line 2
remote:
remote: To bypass this block and push anyway:
remote:   https://github.com/{owner}/{repo}/security/secret-scanning/push-protection
```

### Bypass (If Configured)

If your organization allows bypass:

```bash
# Push with bypass — will prompt for reason in the web UI or via API
# The bypass URL is provided in the blocked push output
# Navigate to the URL and select a bypass reason:
# - false_positive
# - used_in_tests
# - will_fix_later
```

---

## Part 4: View and Resolve Alerts

### Via UI

1. Go to **Security > Secret scanning alerts**
2. Click the alert to see details: secret type, location, suggested remediation
3. To resolve:
   - Select **Close as** → choose reason
   - Or click **Revoke and close** (for supported providers)

### Via API

```bash
export REPO="owner/repo-name"

# List all open secret scanning alerts
gh api repos/${REPO}/secret-scanning/alerts \
  --jq '.[] | {number: .number, type: .secret_type, state: .state}'

# Get a specific alert
gh api repos/${REPO}/secret-scanning/alerts/1

# Resolve an alert (dismiss as false positive)
gh api \
  --method PATCH \
  repos/${REPO}/secret-scanning/alerts/1 \
  --field state=resolved \
  --field resolution=false_positive \
  --field resolution_comment="Test token — not a real credential"

# Clean up: delete the test file
git rm test-secret-pattern.txt credentials-test.txt
git commit -m "demo: remove test credential files"
git push
```

---

## Part 5: Configure Alert Notifications

Control who receives secret scanning alert notifications:

```bash
# Organization-wide: all security alerts go to a specific team
gh api \
  --method PUT \
  orgs/{org}/teams/{team_slug}/repos/{owner}/{repo}
# Then configure team notification preferences in Settings > Notifications
```

In the UI: **Settings > Code security and analysis > Secret scanning** → configure the notification recipients.

---

## Key Takeaways

| Concept | Observed in This Demo |
|---------|----------------------|
| Post-push scanning | Alert created after push — scanning happens asynchronously |
| Push protection timing | Block happens synchronously at push time |
| Bypass audit trail | Bypass reasons are logged in the audit log |
| Alert resolution | Multiple resolution states: revoked, false positive, used in tests, won't fix |
| API access | Full CRUD access to secret scanning alerts via REST API |
