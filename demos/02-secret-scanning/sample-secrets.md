# Sample Secret Patterns — Educational Reference

> [!WARNING]
> This file contains **example patterns** that look like secrets. They are all structurally valid but **non-functional** — they are not real credentials and will not work with any service. This file exists to demonstrate what secret scanning detects and how secret patterns are structured.
>
> **Never commit real secrets to a repository, even a private one.**

---

## Why This File Exists

Security engineers learning secret scanning need to understand what patterns GitHub detects. This file shows the structure of common secret types — enabling you to understand:
- What the regex pattern looks like (to tune custom patterns)
- What CodeQL and secret scanning would flag
- How to test secret scanning in a demo environment

---

## GitHub Token Patterns

GitHub generates several types of tokens with recognizable prefixes:

| Token Type | Prefix | Format | Description |
|-----------|--------|--------|-------------|
| Classic Personal Access Token | `ghp_` | `ghp_` + 36 alphanumeric chars | Created in Settings > Developer settings > PATs |
| Fine-grained PAT | `github_pat_` | `github_pat_` + base62 chars | Newer, repository-scoped PATs |
| GitHub App Installation Token | `ghs_` | `ghs_` + 36 alphanumeric chars | Short-lived; created by GitHub Apps |
| GitHub Actions Token | `gha_` | `gha_` + 36 alphanumeric chars | Ephemeral; used in workflow runs |
| OAuth Token | `gho_` | `gho_` + 36 alphanumeric chars | OAuth app access tokens |
| Refresh Token | `ghr_` | `ghr_` + 36 alphanumeric chars | OAuth refresh tokens |

### Non-Functional Example Patterns

```
# Classic PAT (non-functional — all 'A' placeholder characters)
ghp_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA

# Fine-grained PAT (non-functional)
github_pat_AAAAAAAAAAAAAAAAAAAAAA_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA

# GitHub App token (non-functional)
ghs_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
```

---

## AWS Access Key Pattern

AWS Access Key IDs always start with `AKIA` (long-term) or `ASIA` (temporary).

```
# Format: AKIA + 16 uppercase alphanumeric characters (non-functional)
AWS_ACCESS_KEY_ID=AKIAIOSFODNN7EXAMPLE
AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY

# Temporary credentials use ASIA prefix
AWS_ACCESS_KEY_ID=ASIAIOSFODNN7EXAMPLE
```

> [!NOTE]
> `AKIAIOSFODNN7EXAMPLE` and `wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY` are the AWS documentation examples. They are well-known non-functional patterns. Real secret scanning will still flag them.

---

## Stripe API Key Pattern

```
# Stripe secret key format: sk_live_ or sk_test_ prefix (non-functional)
STRIPE_SECRET_KEY=sk_live_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA

# Stripe publishable key (lower risk, but still detected)
STRIPE_PUBLISHABLE_KEY=pk_live_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
```

---

## Slack Token Pattern

```
# Slack Bot Token (non-functional)
SLACK_BOT_TOKEN=xoxb-0000000000-0000000000000-AAAAAAAAAAAAAAAAAAAAAAAA

# Slack App Token
SLACK_APP_TOKEN=xapp-0-AAAAAAAAAAAA-0000000000000-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
```

---

## Generic High-Entropy Strings

GitHub secret scanning also detects high-entropy strings that don't match known patterns:

```
# A 40-char hex string (looks like a git commit hash but in a "credential" context)
API_SECRET=a94a8fe5ccb19ba61c4c0873d391e987982fbbd3

# Base64-encoded string (32 bytes → 44 chars)
JWT_SECRET=YWJjZGVmZ2hpamtsbW5vcHFyc3R1dnd4eXoxMjM0NTY=
```

---

## How Secret Scanning Detects These

Secret scanning uses two mechanisms:

### 1. Partner Patterns (High Confidence)
For each partner (AWS, Stripe, GitHub, etc.), GitHub maintains regex patterns developed in partnership with the provider. Matches are automatically sent to the provider for validity checking (GHEC only).

### 2. Custom Patterns
Organizations can add their own Hyperscan-compatible regex patterns to detect internal secrets:

```
# Example: internal API key pattern
# MYAPP-[A-Z]{4}-[0-9]{8}
MYAPP-BETA-12345678
MYAPP-PROD-87654321
```

---

## What Happens When a Pattern Matches

```
Push received by GitHub
        ↓
Secret scanning scans the diff/content
        ↓
Pattern match found
        ↓
    [Push Protection?]
    Yes → Push blocked   No → Alert created in Security tab
                                      ↓
                         (For partner patterns) Validity check sent to provider
                                      ↓
                         Alert marked Active/Inactive/Unknown
```
