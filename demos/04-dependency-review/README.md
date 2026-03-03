# Demo 04: Dependency Review Action

> **Domain:** 3 — Dependency Review
> **Goal:** Add the Dependency Review Action to a pull request workflow and configure it to block unsafe dependencies.

---

## Prerequisites

- GHAS enabled on the repository (private repos) or public repository
- A repository with dependency manifest files
- GitHub Actions enabled

---

## What Is Dependency Review?

The Dependency Review Action (`actions/dependency-review-action`) runs in a pull request workflow and compares the dependency changes introduced in the PR against the GitHub Advisory Database. It:

- Identifies newly introduced vulnerable dependencies
- Checks for forbidden licenses (SPDX identifiers)
- Blocks PR merge if configured thresholds are exceeded

---

## Step 1: Create the Workflow File

Copy `dependency-review.yml` from this directory to `.github/workflows/dependency-review.yml` in your target repository:

```bash
mkdir -p .github/workflows
cp path/to/demos/04-dependency-review/dependency-review.yml \
   .github/workflows/dependency-review.yml
git add .github/workflows/dependency-review.yml
git commit -m "ci: add Dependency Review workflow"
git push
```

---

## Step 2: Make It a Required Status Check

For the Dependency Review to block PR merges, make it required:

### Via Branch Protection Rules (Legacy)
1. **Settings** → **Branches** → **Branch protection rules**
2. Edit the rule for your protected branch (e.g., `main`)
3. Enable **Require status checks to pass before merging**
4. Search for and add: `dependency-review`
5. Save

### Via Repository Rulesets (Recommended)
1. **Settings** → **Rules** → **Rulesets**
2. Create or edit a ruleset targeting your protected branches
3. Add rule: **Require status checks**
4. Add check: `dependency-review`

---

## Step 3: Test the Workflow

### Scenario A: PR with Vulnerable Dependency

Create a PR that introduces a vulnerable npm package:

```bash
git checkout -b demo/add-vulnerable-dep
# Add a known vulnerable version of a package
echo '{"dependencies":{"lodash":"4.17.15"}}' > package.json
git add package.json
git commit -m "test: add lodash 4.17.15 (vulnerable)"
git push origin demo/add-vulnerable-dep
gh pr create --title "Test: vulnerable dependency" --body "Demo PR for dependency review"
```

**Expected behavior:** Dependency Review workflow fails; PR merge is blocked (if required check is configured).

### Scenario B: PR with Forbidden License

```bash
git checkout -b demo/add-gpl-dep
# GPL-3.0 licensed package in package.json
echo '{"dependencies":{"some-gpl-package":"1.0.0"}}' > package.json
git add package.json
git commit -m "test: add GPL-licensed package"
git push origin demo/add-gpl-dep
gh pr create --title "Test: GPL-licensed dep" --body "License check demo"
```

**Expected behavior:** If `deny-licenses: GPL-3.0` is configured, the workflow fails.

---

## Step 4: Interpret the Results

When the Dependency Review Action runs:

### Passing Check
```
✅ dependency-review — No dependency changes with security vulnerabilities or license issues found.
```

### Failing Check
```
❌ dependency-review — Dependency review found 2 vulnerabilities.

  lodash 4.17.15 (Critical)
  ├── CVE-2021-23337 — Command Injection via template
  └── Fix available: 4.17.21

  node-fetch 2.6.0 (High)
  ├── CVE-2022-0235 — Exposure of Sensitive Information
  └── Fix available: 2.6.7
```

---

## Step 5: SBOM Export

After merging, export an SBOM to document your dependency inventory:

```bash
# Export SBOM in SPDX 2.3 format
gh api repos/{owner}/{repo}/dependency-graph/sbom > sbom.spdx.json

# Pretty-print and inspect
cat sbom.spdx.json | jq '{
  spdxVersion: .sbom.spdxVersion,
  name: .sbom.name,
  packageCount: (.sbom.packages | length),
  created: .sbom.creationInfo.created
}'
```

---

## Workflow Configuration Reference

See the fully annotated `dependency-review.yml` file in this directory for all configuration options with inline comments.

---

## Key Takeaways

| Concept | Observed |
|---------|---------|
| PR-time checking | Dependency Review runs on PR open/update — not on schedule |
| Blocking merge | Requires "Required status check" configuration |
| Severity threshold | `fail-on-severity` controls what severity fails the check |
| License enforcement | SPDX identifiers; `deny-licenses` or `allow-licenses` |
| Comment on PR | `comment-summary-in-pr: always` posts a summary comment |
| vs. Dependabot | Dependency Review catches new additions; Dependabot monitors existing |
