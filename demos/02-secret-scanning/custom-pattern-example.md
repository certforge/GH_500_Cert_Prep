# Custom Secret Pattern Example

> **Goal:** Define a custom Hyperscan-compatible regex pattern that detects an organization-specific internal API key format.

---

## Scenario

Your organization issues internal API keys with this format:
```
ACME-[ENV]-[4 uppercase alpha]-[8 digits]
```

Examples:
- `ACME-PROD-BETA-12345678`
- `ACME-STAG-AUTH-87654321`
- `ACME-DEV-CORE-11223344`

Secret scanning doesn't know about your internal format. You need a custom pattern.

---

## Step 1: Design the Hyperscan Regex

> [!IMPORTANT]
> GitHub custom patterns use **Hyperscan** regex syntax, not PCRE. Key difference: no lookaheads (`(?=...)`), no lookbehinds (`(?<=...)`).

```
# The pattern (Hyperscan-compatible)
ACME-(?:PROD|STAG|DEV)-[A-Z]{4}-[0-9]{8}
```

### Pattern Breakdown

| Pattern Component | Matches | Notes |
|------------------|---------|-------|
| `ACME-` | Literal prefix | Case-sensitive |
| `(?:PROD\|STAG\|DEV)-` | Environment prefix | Non-capturing alternation |
| `[A-Z]{4}-` | 4 uppercase letters + dash | Service identifier |
| `[0-9]{8}` | 8 digits | Unique key ID |

### What It Matches

```
ACME-PROD-AUTH-12345678   ✅ Match
ACME-DEV-CORE-00000001    ✅ Match
ACME-PROD-auth-12345678   ❌ No match (lowercase auth)
ACME-UAT-AUTH-12345678    ❌ No match (UAT not in alternation)
```

---

## Step 2: Create the Custom Pattern (UI)

1. Navigate to the organization: **Org Settings** (or repo: **Repo Settings**)
2. Click **Code security** → **Secret scanning** → **Custom patterns**
3. Click **New pattern**
4. Fill in:
   - **Pattern name:** `ACME Internal API Key`
   - **Secret format:** `ACME-(?:PROD|STAG|DEV)-[A-Z]{4}-[0-9]{8}`
   - **Example secret:** `ACME-PROD-AUTH-12345678`
5. Click **Save and dry run**

---

## Step 3: Dry Run

The dry run scans existing repository content (without creating alerts) to preview matches.

### Interpreting Dry Run Results

| Result | Meaning | Action |
|--------|---------|--------|
| 0 matches | No existing leaks or pattern too narrow | Verify pattern is correct |
| Expected matches | Pattern correctly identifies known test cases | Proceed to publish |
| Unexpected matches | Pattern too broad → false positives | Tighten the regex |
| Thousands of matches | Pattern is dangerously broad | Do NOT publish without fixing |

> [!WARNING]
> Always dry-run on a representative repository before enabling org-wide. A broad pattern on a large org can generate thousands of alerts and overwhelm your security team.

---

## Step 4: Create the Custom Pattern via API

```bash
# Create a custom pattern at the organization level
gh api \
  --method POST \
  -H "Accept: application/vnd.github+json" \
  orgs/{org}/secret-scanning/patterns \
  --field name="ACME Internal API Key" \
  --field pattern="ACME-(?:PROD|STAG|DEV)-[A-Z]{4}-[0-9]{8}" \
  --field secret_type="acme_api_key" \
  --field keywords='["ACME"]'

# List existing custom patterns
gh api orgs/{org}/secret-scanning/patterns \
  --jq '.[] | {id: .id, name: .name, pattern: .pattern}'

# Update a custom pattern
gh api \
  --method PUT \
  orgs/{org}/secret-scanning/patterns/{pattern_id} \
  --field name="ACME Internal API Key v2" \
  --field pattern="ACME-(?:PROD|STAG|DEV|UAT)-[A-Z]{4}-[0-9]{8}"

# Delete a custom pattern
gh api \
  --method DELETE \
  orgs/{org}/secret-scanning/patterns/{pattern_id}
```

---

## Common Custom Pattern Mistakes

| Mistake | Problem | Fix |
|---------|---------|-----|
| Using PCRE lookahead `(?=...)` | Hyperscan doesn't support lookaheads | Remove or restructure pattern |
| Using `\b` word boundaries | Limited support in Hyperscan | Use `[^A-Za-z0-9]` character class boundaries |
| No literal anchor | Pattern too generic; matches unrelated content | Add literal prefix (company name, key prefix) |
| Skipping dry run | Publishing may flood team with alerts | Always dry-run first |
| Only matching at start of line `^` | Won't match secrets in middle of line | Remove `^` or use more general anchoring |

---

## Regex Reference: Valid Hyperscan Constructs

```
# Character classes
[A-Z]           Uppercase letters
[a-z0-9]        Lowercase + digits
[A-Za-z0-9_-]  Alphanumeric + underscore + hyphen

# Quantifiers
{8}             Exactly 8
{4,8}           4 to 8
{4,}            4 or more
+               One or more
*               Zero or more
?               Zero or one

# Groups (non-capturing)
(?:abc|def)     Match "abc" or "def" (non-capturing — preferred)
(abc|def)       Capturing group (works, but non-capturing is more efficient)

# Literals and escaping
\.              Literal dot
\-              Literal hyphen (usually not needed in character classes)
\d              Digit (equivalent to [0-9])
\w              Word character [A-Za-z0-9_]
\s              Whitespace

# NOT supported in Hyperscan
(?=...)         Positive lookahead ❌
(?!...)         Negative lookahead ❌
(?<=...)        Positive lookbehind ❌
(?<!...)        Negative lookbehind ❌
```
