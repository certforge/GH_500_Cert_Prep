/**
 * EDUCATIONAL DEMO: Vulnerable JavaScript Application
 * =====================================================
 * This file contains INTENTIONAL security vulnerabilities for CodeQL scanning demonstration.
 * These vulnerabilities are real patterns that CodeQL (javascript-typescript) will detect.
 *
 * DO NOT use this code in production.
 * DO NOT use these patterns in your applications.
 *
 * Vulnerabilities present:
 *   1. SQL Injection (CWE-89) — findUser(), searchItems()
 *   2. Prototype Pollution (CWE-400) — mergeConfig(), applyDefaults()
 *   3. Command Injection (CWE-78) — executeCommand()
 *   4. Reflected XSS via express (CWE-79) — renderPage()
 *   5. Hardcoded API key (secret scanning) — const API_KEY
 *
 * These patterns exist to demonstrate what GitHub Advanced Security / CodeQL
 * detects and why, for GH-500 exam preparation.
 */

const express = require("express");
const { exec } = require("child_process");
const sqlite3 = require("sqlite3").verbose();

const app = express();
app.use(express.json());

// ─────────────────────────────────────────────────────────────────────────────
// VULNERABILITY: Hardcoded credential
// Secret scanning will flag this. Use environment variables instead.
// ─────────────────────────────────────────────────────────────────────────────
const API_KEY = "ghp_AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"; // intentional — demo only
const DB_SECRET = "production_db_password_supersecret!"; // intentional — demo only

const db = new sqlite3.Database(":memory:");

// ─────────────────────────────────────────────────────────────────────────────
// VULNERABILITY 1: SQL Injection (CWE-89)
// CodeQL rule: js/sql-injection
//
// User-supplied `userId` is interpolated directly into the SQL string.
// CodeQL's taint tracking follows the data flow from the HTTP request (source)
// to the database query (sink).
//
// Exploit: GET /user?id=1%20OR%201%3D1 → returns all users
//
// Fix: Use parameterized queries:
//   db.get("SELECT * FROM users WHERE id = ?", [userId], callback)
// ─────────────────────────────────────────────────────────────────────────────
app.get("/user", (req, res) => {
  const userId = req.query.id; // Source: user-controlled input

  // INTENTIONAL SQL INJECTION — template literal concatenates untrusted input (sink)
  const query = `SELECT * FROM users WHERE id = ${userId}`; // CWE-89
  db.get(query, (err, row) => {
    if (err) return res.status(500).json({ error: err.message });
    res.json(row);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// VULNERABILITY 2: SQL Injection — string concatenation variant (CWE-89)
// ─────────────────────────────────────────────────────────────────────────────
app.get("/search", (req, res) => {
  const term = req.query.term;
  const category = req.query.category;

  // INTENTIONAL SQL INJECTION — string concatenation with two user inputs
  const query =
    "SELECT * FROM items WHERE name LIKE '%" +
    term + // unsanitized
    "%' AND category = '" +
    category + // unsanitized
    "'";

  db.all(query, (err, rows) => {
    if (err) return res.status(500).json({ error: err.message });
    res.json(rows);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// VULNERABILITY 3: Prototype Pollution (CWE-400)
// CodeQL rule: js/prototype-pollution
//
// Recursive object merge without key validation allows an attacker to set
// properties on Object.prototype, affecting all JavaScript objects.
//
// Exploit payload: {"__proto__": {"isAdmin": true}}
// After mergeConfig({}, payload), every object has .isAdmin === true
//
// Fix: Use Object.create(null) for target, or validate that key !== '__proto__'
//      and key !== 'constructor' and key !== 'prototype'
// ─────────────────────────────────────────────────────────────────────────────
function mergeConfig(target, source) {
  // INTENTIONAL PROTOTYPE POLLUTION — no key validation (sink)
  for (const key in source) {
    if (typeof source[key] === "object" && source[key] !== null) {
      if (!target[key]) target[key] = {};
      mergeConfig(target[key], source[key]); // Recursive merge
    } else {
      target[key] = source[key]; // Pollutes __proto__ if key is "__proto__"
    }
  }
  return target;
}

app.post("/config", (req, res) => {
  const userConfig = req.body; // Source: untrusted user input
  const baseConfig = { theme: "light", lang: "en" };

  // INTENTIONAL PROTOTYPE POLLUTION — merges user-controlled object without validation
  const result = mergeConfig(baseConfig, userConfig); // Tainted flow
  res.json(result);
});

// ─────────────────────────────────────────────────────────────────────────────
// VULNERABILITY 4: Prototype Pollution via property assignment (CWE-400)
// Another common pattern CodeQL detects
// ─────────────────────────────────────────────────────────────────────────────
function applyDefaults(obj, defaults) {
  const keys = Object.keys(defaults);
  for (const key of keys) {
    // INTENTIONAL — dynamic property assignment from user-controlled key
    obj[key] = obj[key] !== undefined ? obj[key] : defaults[key]; // CWE-400
  }
  return obj;
}

app.post("/defaults", (req, res) => {
  const input = req.body;
  const defaultSettings = { timeout: 30, retries: 3 };
  // Caller controls the keys and values in input
  const merged = applyDefaults(input, defaultSettings);
  res.json(merged);
});

// ─────────────────────────────────────────────────────────────────────────────
// VULNERABILITY 5: Command Injection (CWE-78)
// CodeQL rule: js/command-line-injection
//
// User-supplied input is passed to exec() without sanitization.
// An attacker can inject shell metacharacters.
//
// Exploit: GET /ping?host=127.0.0.1;cat%20/etc/passwd
//
// Fix: Validate and whitelist the host format (IP or hostname only),
//      or use execFile() with an argument array instead of exec().
// ─────────────────────────────────────────────────────────────────────────────
app.get("/ping", (req, res) => {
  const host = req.query.host; // Source: user-controlled input

  // INTENTIONAL COMMAND INJECTION — user input concatenated into shell command (sink)
  exec(`ping -c 1 ${host}`, (error, stdout, stderr) => {
    // CWE-78: shell=true equivalent
    if (error) return res.status(500).send(stderr);
    res.send(stdout);
  });
});

// ─────────────────────────────────────────────────────────────────────────────
// VULNERABILITY 6: Reflected XSS (CWE-79)
// CodeQL rule: js/reflected-xss
//
// User-supplied `name` is embedded in HTML response without encoding.
//
// Exploit: GET /greet?name=<script>alert(document.cookie)</script>
//
// Fix: Use a templating engine with auto-escaping, or explicitly encode:
//      const safeName = name.replace(/[&<>"']/g, c => '&#'+c.charCodeAt(0)+';');
// ─────────────────────────────────────────────────────────────────────────────
app.get("/greet", (req, res) => {
  const name = req.query.name || "Guest"; // Source: user-controlled input

  // INTENTIONAL XSS — name is embedded in HTML without encoding (sink)
  res.send(`
    <html>
      <body>
        <h1>Hello, ${name}!</h1>
      </body>
    </html>
  `); // CWE-79: unencoded user data in HTML
});

app.listen(3000, () => {
  console.log("Demo server running on port 3000 — FOR EDUCATIONAL USE ONLY");
});
