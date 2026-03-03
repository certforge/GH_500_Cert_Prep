"""
EDUCATIONAL DEMO: Vulnerable Python Application
================================================
This file contains INTENTIONAL security vulnerabilities for CodeQL scanning demonstration.
These vulnerabilities are real patterns that CodeQL will detect.

DO NOT use this code in production.
DO NOT use these patterns in your applications.

Vulnerabilities present:
  1. SQL Injection (CWE-89) — get_user(), search_products()
  2. Reflected XSS (CWE-79) — render_profile()
  3. Command Injection (CWE-78) — run_report()
  4. Path Traversal (CWE-22) — read_file()
  5. Hardcoded credential (secret scanning) — DB_PASSWORD constant

These patterns are used in GH-500 exam preparation to demonstrate
what GitHub Advanced Security / CodeQL detects and why.
"""

import sqlite3
import subprocess
import os
from flask import Flask, request, render_template_string

app = Flask(__name__)

# ─────────────────────────────────────────────────────────────────────────────
# VULNERABILITY: Hardcoded credential
# Secret scanning will flag this pattern.
# In real code: use environment variables or a secrets manager.
# ─────────────────────────────────────────────────────────────────────────────
DB_PASSWORD = "super_secret_db_password_123!"  # noqa: S105 — intentional for demo
API_KEY = "sk_live_AAAAAAAAAAAAAAAAAAAAAAAAAAAA"  # noqa: S105 — intentional for demo


def get_db_connection():
    """Returns a database connection. In this demo, uses SQLite."""
    return sqlite3.connect("demo.db")


# ─────────────────────────────────────────────────────────────────────────────
# VULNERABILITY 1: SQL Injection (CWE-89)
# CodeQL rule: py/sql-injection
#
# The user-supplied `user_id` parameter is interpolated directly into the
# SQL query string. An attacker can manipulate the query by injecting SQL syntax.
#
# Example exploit: user_id = "1 OR 1=1 --" → returns all users
# Example exploit: user_id = "1; DROP TABLE users --" → destructive
#
# Fix: Use parameterized queries → cursor.execute("SELECT * FROM users WHERE id = ?", (user_id,))
# ─────────────────────────────────────────────────────────────────────────────
@app.route("/user")
def get_user():
    user_id = request.args.get("id")  # Untrusted user input (source)

    conn = get_db_connection()
    cursor = conn.cursor()

    # INTENTIONAL SQL INJECTION — CodeQL should flag this line (sink)
    query = f"SELECT * FROM users WHERE id = {user_id}"  # noqa: S608
    cursor.execute(query)  # Tainted data flows from user input to SQL query

    user = cursor.fetchone()
    conn.close()
    return str(user)


# ─────────────────────────────────────────────────────────────────────────────
# VULNERABILITY 2: SQL Injection — more complex pattern (CWE-89)
# CodeQL rule: py/sql-injection
#
# String concatenation builds a SQL query from user-controlled values.
# ─────────────────────────────────────────────────────────────────────────────
@app.route("/products")
def search_products():
    category = request.args.get("category", "")
    sort_by = request.args.get("sort", "name")

    conn = get_db_connection()
    cursor = conn.cursor()

    # INTENTIONAL SQL INJECTION — string concatenation with user input
    query = "SELECT * FROM products WHERE category = '" + category + "' ORDER BY " + sort_by  # noqa: S608
    cursor.execute(query)

    results = cursor.fetchall()
    conn.close()
    return str(results)


# ─────────────────────────────────────────────────────────────────────────────
# VULNERABILITY 3: Reflected XSS (CWE-79)
# CodeQL rule: py/reflected-xss
#
# User-supplied data is rendered directly into an HTML template without
# escaping. An attacker can inject malicious JavaScript.
#
# Example exploit: name = "<script>document.cookie</script>"
#
# Fix: Use Jinja2 autoescaping (enabled by default) or explicitly escape:
#      from markupsafe import escape; name = escape(name)
# ─────────────────────────────────────────────────────────────────────────────
@app.route("/profile")
def render_profile():
    name = request.args.get("name", "Anonymous")  # Untrusted user input (source)

    # INTENTIONAL XSS — name is rendered without escaping (sink)
    html = f"<html><body><h1>Welcome, {name}!</h1></body></html>"

    # render_template_string without autoescaping context
    return render_template_string(html)  # Tainted data reaches HTML output


# ─────────────────────────────────────────────────────────────────────────────
# VULNERABILITY 4: Command Injection (CWE-78)
# CodeQL rule: py/command-line-injection
#
# User-supplied data is passed to a shell command without sanitization.
# An attacker can inject shell metacharacters to execute arbitrary commands.
#
# Example exploit: report_name = "monthly; cat /etc/passwd"
#
# Fix: Use subprocess with a list (not shell=True):
#      subprocess.run(["generate-report", report_name], check=True)
# ─────────────────────────────────────────────────────────────────────────────
@app.route("/report")
def run_report():
    report_name = request.args.get("report")  # Untrusted user input (source)

    # INTENTIONAL COMMAND INJECTION — shell=True with user-controlled input (sink)
    result = subprocess.run(
        f"generate-report --name {report_name}",  # noqa: S602, S607
        shell=True,  # noqa: S602 — intentional for demo
        capture_output=True,
        text=True,
    )
    return result.stdout


# ─────────────────────────────────────────────────────────────────────────────
# VULNERABILITY 5: Path Traversal (CWE-22)
# CodeQL rule: py/path-injection
#
# User-supplied filename is used to construct a file path without validation.
# An attacker can use "../" sequences to read files outside the intended directory.
#
# Example exploit: filename = "../../etc/passwd"
#
# Fix: Validate the resolved path stays within the base directory:
#      safe_path = os.path.realpath(os.path.join(base_dir, filename))
#      if not safe_path.startswith(base_dir): raise ValueError("Invalid path")
# ─────────────────────────────────────────────────────────────────────────────
@app.route("/file")
def read_file():
    filename = request.args.get("name")  # Untrusted user input (source)
    base_dir = "/var/app/uploads"

    # INTENTIONAL PATH TRAVERSAL — no canonicalization or boundary check (sink)
    file_path = os.path.join(base_dir, filename)
    with open(file_path, "r") as f:  # noqa: PTH123 — intentional for demo
        return f.read()


if __name__ == "__main__":
    app.run(debug=True)
