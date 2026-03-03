# GH-500 Domain Weights & Study Time Recommendations

---

## Domain Weight Table

| # | Domain | Weight | Study Priority | Recommended Study Time* |
|---|--------|--------|---------------|------------------------|
| 3 | Configure and Use Dependabot and Dependency Review | **35%** | 🔴 Critical | ~10–12 hours |
| 4 | Configure and Use Code Scanning with CodeQL | **25%** | 🔴 Critical | ~7–9 hours |
| 1 | Describe GHAS Security Features & Functionality | 15% | 🟡 Important | ~4–5 hours |
| 2 | Configure and Use Secret Scanning | 15% | 🟡 Important | ~4–5 hours |
| 5 | GHAS Best Practices, Results & Corrective Measures | 10% | 🟢 Supplemental | ~3 hours |

*Assuming ~30 hours total study time for a practitioner with GitHub experience.

---

## Visual Weight Distribution

```
Domain 3 (Dependabot + Dep Review)  ████████████████████████████████████  35%
Domain 4 (Code Scanning / CodeQL)   █████████████████████████            25%
Domain 1 (GHAS Overview)            ███████████████                       15%
Domain 2 (Secret Scanning)          ███████████████                       15%
Domain 5 (Best Practices)           ██████████                            10%
```

---

## What the Weights Tell You

### Domain 3 at 35% — This is the exam's center of gravity

You will almost certainly see detailed questions about `dependabot.yml` syntax. Know these options by heart:
- `package-ecosystem` — valid values for every supported ecosystem
- `schedule.interval` / `schedule.day` / `schedule.time` / `schedule.timezone`
- `groups` — how to group updates into a single PR
- `ignore` — semver range syntax for ignoring versions
- `open-pull-requests-limit` — default value, what `0` means
- `auto-dismissed-stale-prs`

Also know the conceptual differences between:
- Dependabot Alerts vs. Dependabot Security Updates vs. Dependabot Version Updates
- Dependency Review Action (PR workflow) vs. Dependabot (scheduled)
- SBOM format (SPDX), export method, and what it contains

### Domain 4 at 25% — CodeQL is complex; focus on configuration

Key areas:
- Which languages require a build step vs. which don't
- The three query suites and when to use each
- Workflow structure: `init` → `autobuild` → `analyze`
- SARIF concepts: schema, fields, how to upload 3rd-party results
- Alert interpretation: severity levels, "show paths," taint tracking

### Domains 1, 2, and 5 — Conceptual but exam-tested

These domains tend toward conceptual questions rather than config syntax:
- GHAS feature availability (GHEC vs. GHES, public vs. private)
- Push protection behavior and bypass flow
- CVE vs. CWE, CVSS scoring thresholds
- Security Manager role permissions
- Security Overview scope and access

---

## Recommended Study Sequence

```
Week 1: Domains 1 + 2 (foundation)
  ├── docs/01-ghas-overview.md
  ├── docs/02-secret-scanning.md
  ├── demos/01-enable-ghas/README.md
  └── demos/02-secret-scanning/README.md

Week 2: Domain 3 (deepest — most exam weight)
  ├── docs/03-dependabot.md          ← Read twice
  ├── docs/03-dependency-review.md
  ├── demos/03-dependabot/dependabot.yml   ← Study every option
  └── demos/04-dependency-review/dependency-review.yml

Week 3: Domain 4 (CodeQL + Code Scanning)
  ├── docs/04-code-scanning.md
  ├── docs/04-codeql-deep-dive.md
  ├── demos/05-code-scanning/codeql-analysis.yml
  └── demos/05-code-scanning/vulnerable-app/  ← Understand what CodeQL flags

Week 4: Domain 5 + Review
  ├── docs/05-best-practices.md
  ├── demos/06-security-at-scale/README.md
  ├── QUICK-REFERENCE.md            ← Full review
  └── exam-metadata/key-terms-glossary.md  ← Final check
```

---

## High-Value Topics by Domain (Exam Focus Areas)

### Domain 3 High-Value Topics
- [ ] Writing a complete, valid `dependabot.yml` from scratch
- [ ] Difference between security updates and version updates
- [ ] Dependency Review Action configuration options
- [ ] SBOM: what it is, how to export, SPDX format
- [ ] `ignore` rule semver range syntax
- [ ] `groups` configuration structure
- [ ] Dependabot alert dismiss reasons
- [ ] Auto-dismiss rules configuration

### Domain 4 High-Value Topics
- [ ] Languages requiring a build step (C, C++, C#, Java, Kotlin, Swift)
- [ ] `code-scanning` vs `security-extended` vs `security-and-quality` query suites
- [ ] SARIF 2.1.0 schema fields
- [ ] Uploading 3rd-party SARIF with `upload-sarif` action
- [ ] CodeQL workflow triggers and recommended schedule
- [ ] How to configure CodeQL for multiple languages in one workflow
- [ ] Taint tracking and "show paths" feature
- [ ] Alert dismiss reasons for code scanning

### Domain 2 High-Value Topics
- [ ] Difference between secret scanning alerts and push protection
- [ ] What happens during a push protection block (user experience)
- [ ] Custom pattern regex syntax (Hyperscan, not PCRE)
- [ ] Validity checks — what they do, which providers, GHEC-only
- [ ] Secret scanning alert states and resolution options
