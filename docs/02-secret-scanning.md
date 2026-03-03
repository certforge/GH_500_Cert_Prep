# Domain 2: Configure and Use Secret Scanning (15%)

> **Exam weight:** 15% — Expect questions on push protection behavior, custom pattern syntax, validity checks, and alert lifecycle.

---

> [!NOTE]
> **Key Exam Points:**
> - Secret scanning and push protection are **two separate features** that must be enabled independently
> - Push protection blocks *before* the push reaches GitHub; secret scanning alerts are *post-push*
> - Custom patterns use **Hyperscan** regex, not PCRE — no lookaheads
> - Validity checks are **GHEC-only** — not available on GHES
> - Push protection bypass is logged and auditable

---

## What Is Secret Scanning?

Secret scanning automatically detects known secret patterns in repository content — code files, commit history, issues, pull requests, discussions, and wikis. When a match is found, a secret scanning alert is created in the Security tab.

GitHub maintains partnerships with 100+ cloud providers and service providers (AWS, Azure, GitHub, Google, Slack, Stripe, Twilio, etc.) to define and maintain secret patterns. GitHub also detects generic high-entropy strings.

---

## Secret Scanning vs. Push Protection

| Capability | Secret Scanning | Push Protection |
|-----------|----------------|----------------|
| **When it runs** | After push reaches GitHub | At push time (before GitHub accepts the push) |
| **What it does** | Creates an alert in Security tab | Blocks the push with an explanation |
| **Retroactive scanning** | Yes — scans existing content | No — only new pushes |
| **PR scanning** | Yes — detects in PR diff | Yes — blocks PR if secret found |
| **Issue/PR/Discussion scanning** | Yes | No |
| **Requires secret scanning enabled?** | Yes | Yes |
| **Enabled separately?** | Yes | Yes |

> [!IMPORTANT]
> You must enable secret scanning **before** you can enable push protection. They are hierarchically dependent but functionally separate.

---

## Enabling Secret Scanning

### Repository Level (UI)
1. Go to **Settings > Code security and analysis**
2. Enable **GitHub Advanced Security** (private repos)
3. Enable **Secret scanning**
4. Optionally enable **Push protection**

### Organization Level (UI)
1. Go to **Organization Settings > Code security and analysis**
2. Enable **Secret scanning** for all / new repositories
3. Enable **Push protection** for all / new repositories

### Via API

```bash
# Enable secret scanning on a repository
gh api --method PATCH repos/{owner}/{repo} \
  --field security_and_analysis='{"secret_scanning":{"status":"enabled"}}'

# Enable push protection
gh api --method PATCH repos/{owner}/{repo} \
  --field security_and_analysis='{"secret_scanning_push_protection":{"status":"enabled"}}'
```

---

## Push Protection: Flow and Behavior

### What Happens When Push Protection Triggers

1. Developer runs `git push`
2. GitHub receives the push and scans the diff
3. A known secret pattern is detected
4. **Push is blocked** — git returns an error with the secret type and location
5. Developer must either:
   - **Remove the secret** from the commit history and re-push
   - **Bypass the block** (if permitted by org policy)

### Bypass Flow

When bypass is enabled by the organization, a developer can override push protection by providing a reason. Bypass reasons are:

| Bypass Reason | When to Use |
|--------------|-------------|
| `false_positive` | Not actually a secret (e.g., test data that looks like a token) |
| `used_in_tests` | Secret is present intentionally for test infrastructure |
| `will_fix_later` | Will remediate before production use |

> [!WARNING]
> Every bypass is **logged in the audit log** with the actor, reason, repository, and timestamp. Organization owners and security managers can review bypass events. This is tested on the exam.

### Bypass Configuration

| Setting | Effect |
|---------|--------|
| Push protection enabled, bypass off | Pushes are always blocked; no bypass possible |
| Push protection enabled, bypass on (members) | Members can bypass with a reason |
| Push protection enabled, bypass on (specific roles) | Only designated roles can bypass |

---

## Secret Scanning Alert Lifecycle

| State | Meaning |
|-------|---------|
| Open | Secret detected; not yet resolved |
| Resolved – Revoked | Secret has been revoked at the provider |
| Resolved – False positive | Pattern matched but not a real secret |
| Resolved – Used in tests | Intentional test credential |
| Resolved – Won't fix | Acknowledged; not fixing at this time |

---

## Validity Checks

Validity checks contact the secret provider's API to verify whether a detected token is still active (not revoked).

| Detail | Value |
|--------|-------|
| **Platform availability** | GHEC only (not GHES) |
| **Supported providers** | GitHub tokens, select partners (AWS, GCP, Azure, Slack, Twilio, and others) |
| **What it shows** | "Active", "Inactive", or "Unknown" status on the alert |
| **When it runs** | Automatically when a new alert is created for a supported pattern |
| **Can it be disabled?** | Yes, per-repository or organization |

> [!WARNING]
> This is a GHEC-only feature. If an exam question describes a GHES environment, validity checks are not available.

---

## Custom Secret Patterns

Organization owners and repository admins can define custom patterns to detect organization-specific secrets that GitHub doesn't natively support.

### Configuration Steps

1. Go to **Settings > Code security > Custom patterns**
2. Click **New pattern**
3. Enter:
   - Pattern name
   - Secret format (Hyperscan-compatible regex)
   - Example secret (for validation)
4. Use **Dry run** to test against repo history
5. Publish the pattern

### Hyperscan Regex vs. PCRE

| Feature | PCRE | Hyperscan (GitHub Custom Patterns) |
|---------|------|-------------------------------------|
| Lookaheads `(?=...)` | ✅ | ❌ Not supported |
| Lookbehinds `(?<=...)` | ✅ | ❌ Not supported |
| Named groups | ✅ | ✅ |
| Non-capturing groups | ✅ | ✅ |
| Character classes | ✅ | ✅ |
| Quantifiers (`+`, `*`, `{n,m}`) | ✅ | ✅ |

```
# Valid Hyperscan pattern example: Internal API key
# Format: MYAPP-[A-Z0-9]{32}
MYAPP-[A-Z0-9]{32}

# Invalid — lookahead not supported
(?<=api_key=)[A-Za-z0-9]{40}
```

### Dry Run Feature

Before publishing a custom pattern, use the **dry run** feature to:
- Test the pattern against the full repository history
- See how many matches would be generated
- Identify false positives before alerting
- Refine the pattern before it goes live

> [!TIP]
> Always dry-run custom patterns on at least one representative repository before org-wide deployment. A poorly written pattern can generate thousands of false positive alerts.

---

## Supported Secret Types (Partner Patterns)

GitHub maintains partnerships with 100+ providers. A sample:

| Category | Examples |
|---------|---------|
| GitHub | GitHub PATs (`ghp_`), GitHub App tokens (`ghs_`), fine-grained PATs (`github_pat_`) |
| Cloud providers | AWS access keys, Azure storage keys, GCP API keys |
| Communication | Slack tokens, Twilio auth tokens |
| Payments | Stripe secret keys |
| Source control | GitLab PATs, Bitbucket access tokens |
| Databases | MongoDB Atlas, MySQL connection strings |

---

## Common Gotchas

| Gotcha | Correct Understanding |
|--------|-----------------------|
| "Secret scanning covers all content" | Secret scanning also scans issues, PRs, discussions, and wikis — not just code |
| "Push protection is on by default when secret scanning is enabled" | Push protection must be **explicitly enabled** after enabling secret scanning |
| "Bypassing push protection is untraceable" | All bypasses are logged in the organization audit log |
| "Custom patterns support full PCRE" | Custom patterns use **Hyperscan** — no lookaheads or lookbehinds |
| "Validity checks work on GHES" | Validity checks are **GHEC-only** |
| "Dismissing a secret alert revokes the secret" | Dismissal only changes the alert state in GitHub — it does **not** revoke or invalidate the actual credential |

---

## Summary

| Concept | Key Fact |
|---------|----------|
| Secret scanning | Post-push detection; covers code, commits, issues, PRs, discussions |
| Push protection | Pre-push blocking; must be enabled separately from secret scanning |
| Bypass | Allowed if configured; always logged in audit log |
| Alert states | Open → Resolved (Revoked, False Positive, Used in Tests, Won't Fix) |
| Validity checks | GHEC-only; checks if token is still active with provider |
| Custom patterns | Hyperscan regex; supports dry-run; repo or org scope |
| Partner patterns | 100+ providers; GitHub manages and updates patterns |
