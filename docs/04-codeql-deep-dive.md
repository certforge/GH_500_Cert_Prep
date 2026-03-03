# Domain 4: CodeQL Deep Dive (25%)

> **Exam weight:** Part of Domain 4 (25% total). This document covers CodeQL internals, taint tracking, query authoring concepts, and the CodeQL CLI — topics that appear in deeper exam questions.

---

> [!NOTE]
> **Key Exam Points:**
> - CodeQL works by treating code as a relational database and running queries against it
> - Three phases: extraction (build DB) → analysis (run queries) → interpretation (generate SARIF)
> - Taint tracking traces untrusted data from **source** → through **sanitizers** → to **sink**
> - CodeQL databases are language-specific — one DB per language
> - `codeql database analyze` outputs SARIF; `codeql query run` executes a single query

---

## How CodeQL Works — Three Phases

```
Source Code
    ↓
[1. Extraction]     CodeQL parses source code into a relational database
    ↓               (AST, control flow, data flow, type hierarchy)
CodeQL Database
    ↓
[2. Analysis]       CodeQL queries (.ql files) run against the database
    ↓               Queries express security properties as logical predicates
Query Results
    ↓
[3. Interpretation] Results are formatted as SARIF and uploaded to GitHub
    ↓
Code Scanning Alerts
```

### What the CodeQL Database Contains

The database is not just raw code — it's a structured representation:

| Component | What's Captured |
|-----------|----------------|
| Abstract Syntax Tree (AST) | Code structure: functions, expressions, statements |
| Control Flow Graph (CFG) | Possible execution paths through the code |
| Data Flow Graph | How values move between program points |
| Type Hierarchy | Class relationships, interfaces, inheritance |
| Call Graph | Which functions call which |

---

## CodeQL Query Language

CodeQL queries are written in the QL language, a declarative, logic-based language. You don't need to write queries for the exam, but you should understand their structure.

```ql
/**
 * @name SQL Injection
 * @description Finds SQL queries built from user-controlled input
 * @kind path-problem                   // Enables "Show paths" in GitHub UI
 * @problem.severity error
 * @security-severity 8.8
 * @id js/sql-injection
 * @tags security
 *       external/cwe/cwe-089
 */
import javascript
import semmle.javascript.security.dataflow.SqlInjectionQuery

// This is a taint-tracking query
// It finds paths from user-controlled sources to SQL sinks
from SqlInjection::Configuration cfg, DataFlow::PathNode source, DataFlow::PathNode sink
where cfg.hasFlowPath(source, sink)
select sink.getNode(), source, sink, "SQL query built from $@", source.getNode(), "user input"
```

### Key Query Annotations

| Annotation | Values | Description |
|------------|--------|-------------|
| `@kind` | `problem`, `path-problem`, `metric`, `diagnostic` | Query type; `path-problem` enables "Show paths" |
| `@problem.severity` | `error`, `warning`, `recommendation` | Maps to SARIF alert level |
| `@security-severity` | 0.0–10.0 (CVSS scale) | Maps to GitHub alert severity |
| `@id` | `language/query-name` | Unique query identifier (appears as `ruleId` in SARIF) |
| `@tags` | `security`, `correctness`, `maintainability`, `external/cwe/cwe-NNN` | Categorization |

---

## Taint Tracking and Data Flow

Taint tracking is CodeQL's most powerful security analysis technique. It identifies vulnerabilities where untrusted data reaches a dangerous operation.

### Source → Sanitizer → Sink Model

```
[Source]          User-controlled input
(HTTP request         ↓
parameters,       if it reaches...
form data,
headers)          [Sanitizer]        (may or may not exist)
                  Encoding, validation
                  parameterization
                      ↓
                  [Sink]             Dangerous operation
                  SQL query,         → Vulnerability detected
                  HTML output,
                  exec() call
```

### Common Sources and Sinks

| Vulnerability | Source (Tainted Data) | Sink (Dangerous Operation) |
|--------------|----------------------|--------------------------|
| SQL Injection | HTTP request params | SQL query string |
| XSS | HTTP request body | HTML response body |
| Command Injection | User input | `exec()`, `spawn()`, `system()` |
| Path Traversal | File path from user | `fs.readFile()`, `open()` |
| SSRF | URL from user | HTTP client call |

### "Show Paths" in GitHub UI

When a CodeQL query has `@kind path-problem`, the resulting GitHub alert includes a **"Show paths"** link that displays the full data flow path from source to sink. This is invaluable for understanding and reproducing the vulnerability.

---

## CodeQL CLI

The CodeQL CLI is used for running CodeQL outside of GitHub Actions — in local development or 3rd-party CI systems.

### CLI Workflow

```bash
# Step 1: Create a CodeQL database from source code
codeql database create ./mydb \
  --language=javascript \
  --source-root=./src

# For compiled languages, provide the build command:
codeql database create ./mydb \
  --language=java \
  --command="mvn package -DskipTests"

# Step 2: Analyze the database with a query suite
codeql database analyze ./mydb \
  javascript-security-extended.qls \
  --format=sarif-latest \
  --output=results.sarif \
  --sarif-add-query-help

# Step 3: Upload SARIF to GitHub (using gh CLI or API)
gh api --method POST repos/{owner}/{repo}/code-scanning/sarifs \
  --field sarif="$(gzip -c results.sarif | base64)" \
  --field ref="refs/heads/main" \
  --field commit_sha="$(git rev-parse HEAD)"
```

### Useful CLI Commands

| Command | Purpose |
|---------|---------|
| `codeql database create` | Extract source code into a CodeQL database |
| `codeql database analyze` | Run queries against a database; output SARIF |
| `codeql database upgrade` | Upgrade a database to a newer CodeQL version |
| `codeql query run` | Run a single `.ql` query against a database |
| `codeql pack download` | Download a CodeQL query pack |
| `codeql pack create` | Create a new query pack |
| `codeql resolve languages` | List supported languages and their extractor paths |

---

## Query Packs and Suites

### Query Suites (Built-In)

| Suite File | Display Name | Content |
|-----------|-------------|---------|
| `{lang}-code-scanning.qls` | Default | High-precision, low-noise queries |
| `{lang}-security-extended.qls` | Security Extended | More security queries, some lower confidence |
| `{lang}-security-and-quality.qls` | Security and Quality | Security + maintainability |

### Custom Query Packs

Organizations can publish private or public query packs to the GitHub Container Registry (GHCR).

```yaml
# In codeql-config.yml — reference a custom pack
queries:
  - uses: my-org/my-security-queries@v1.0.0
```

---

## Advanced CodeQL Workflow Options

### Multiple Languages

```yaml
strategy:
  matrix:
    include:
      - language: javascript-typescript
        build-mode: none
      - language: java-kotlin
        build-mode: autobuild
      - language: python
        build-mode: none
      - language: c-cpp
        build-mode: manual  # Use this when autobuild fails

steps:
  - if: matrix.build-mode == 'manual'
    name: Custom build
    run: |
      cmake -B build .
      cmake --build build
```

### Build Mode Options (New in CodeQL v3)

| Build Mode | Value | When to Use |
|-----------|-------|------------|
| Automatic | `autobuild` | Let CodeQL try to build automatically |
| None | `none` | Interpreted languages — no build needed |
| Manual | `manual` | Provide your own build steps |

---

## CodeQL and Repository Rulesets

You can require code scanning to pass before merging using Repository Rulesets:

1. In the ruleset, add the rule: **Require code scanning results**
2. Configure:
   - **Tool name**: `CodeQL`
   - **Alert severity threshold**: `High or higher`
   - **Security severity threshold**: `High or higher`
3. Apply the ruleset to target branches

This blocks PRs from merging if CodeQL finds alerts at or above the configured severity.

---

## Common Gotchas

| Gotcha | Correct Understanding |
|--------|-----------------------|
| "CodeQL needs a build for JS/Python" | Interpreted languages don't need a build step — `build-mode: none` |
| "autobuild works for all compiled languages" | Autobuild may fail for complex Maven, Gradle, or CMake projects — use manual build instead |
| "`@problem.severity error` fails the workflow" | Severity annotations affect alert classification, NOT workflow exit code. Use `fail-on:` in the analyze step to control exit behavior |
| "One CodeQL database covers all languages" | Each language needs its **own database** — run multiple language jobs in a matrix |
| "CodeQL query packs are the same as query suites" | Packs are distributable collections; suites are selection lists within or across packs |
| "The `category` field in `analyze` is optional" | `category` is required when scanning multiple languages to avoid overwriting results |

---

## Summary

| Concept | Key Fact |
|---------|----------|
| CodeQL pipeline | Extract → Analyze → Interpret (SARIF) |
| Database contents | AST, CFG, data flow, type hierarchy, call graph |
| Taint tracking | Source → sanitizer → sink model for data flow vulnerabilities |
| "Show paths" | Requires `@kind path-problem`; shows full data flow in GitHub UI |
| CodeQL CLI | `database create` → `database analyze` → upload SARIF |
| Query suites | `code-scanning` (default), `security-extended`, `security-and-quality` |
| Build mode | `none` for interpreted; `autobuild` or `manual` for compiled |
| Multi-language | Use a matrix; specify `category` in `analyze` step |
| Repository Rulesets | Can enforce minimum severity threshold for code scanning results |
