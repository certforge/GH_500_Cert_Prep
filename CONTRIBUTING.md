# Contributing to gh-500-cert-prep

Contributions are welcome. This repo is a community study resource for the GH-500 exam.

## What We Accept

- Corrections to factual errors in docs or metadata
- Additional examples or clarifications for existing topics
- Improvements to demo walkthroughs (clarity, steps, config examples)
- Script improvements (error handling, portability)
- New hands-on demos that map to official exam objectives

## What We Do Not Accept

- Practice test questions or quiz content
- Azure DevOps or non-GitHub CI/CD content
- Third-party tool promotions
- Speculative content not tied to official exam objectives

## Workflow

1. Fork the repo
2. Create a branch: `git checkout -b fix/dependabot-example`
3. Make your change with substantive content (no placeholders)
4. Ensure any `.yml` files are valid YAML (use `yamllint` or an online validator)
5. Open a pull request with a clear description of the change and which exam domain it affects

## Style Guidelines

- Use GitHub-flavored Markdown
- Use admonitions for exam tips: `> [!NOTE]`, `> [!TIP]`, `> [!WARNING]`, `> [!IMPORTANT]`
- Use fenced code blocks with language identifiers: ` ```yaml `, ` ```bash `, ` ```python `
- Tables for comparisons, not prose lists
- One blank line before and after headings

## Security

If you discover a real security issue in this repository, please follow the process in [`.github/SECURITY.md`](.github/SECURITY.md).

Do **not** open a public issue for security vulnerabilities.

Note: `demos/05-code-scanning/vulnerable-app/` contains **intentional** vulnerabilities for educational purposes. Do not open issues or PRs to fix those — they are the point of the demo.
