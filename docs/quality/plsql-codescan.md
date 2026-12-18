# PL/SQL static analysis with SQLcl CODESCAN

This is the "Code quality" gate of `docs/control-tower-mvp.md` section 7. Checked with SQLcl 26.3.1.0.

## What CODESCAN is

A SQLcl command (`codescan`, alias `cdsc`) that checks `.sql .pks .pkb .pkh .pls .plb .pck .tps .tpb .apx` files against Trivadis PL/SQL and SQL coding guidelines (rule ids such as `G-3145`) and, for APEXLang `.apx` files, `APEX-nnn` rules. Per the notes in `tooling/browser/quality/plsql-lint.sh`, it needs no database connection and runs under `sql /nolog`.

Options from `help codescan`:

| Option | Meaning |
|---|---|
| `-path\|-p <dir>` | Directory to scan |
| `-format\|-f <fmt>` | `text`, `json` or `markdown` |
| `-output\|-out <file>` | Write the report to a new file |
| `-ignore\|-ig <ruleNo>` | Skip a rule |
| `-settings\|-stg <file>` | JSON settings file (an `ignore` array) |
| `-depth <n>` | Limit recursion; 0 scans only the given directory |
| `-list-rules\|-r` | List the rules |

## Ruleset and config approach

- Ruleset: all built-in rules, none disabled. `tooling/browser/quality/codescan.json` is `{"ignore": []}`.
- To accept a finding, add an entry with a reason in `codescan.json`. Do not use the `-ignore` flag in the gate, because it leaves no reason on record:

  ```json
  {"ignore": [{"ruleNo": "G-1050", "file": "db/packages/ct_shipment_api.pkb", "reason": "why it does not apply here"}]}
  ```

  Selectors (`ruleNo`, `file`, `component`, `property`) each narrow the scope; findings that match are excluded.
- Every ignore entry must have a `reason`, and is reviewed in the PR like code.

## Run it (copy-paste)

From the repo root. Wrapper script, which scans every tracked or new SQL/PL/SQL/`.apx` file:

```bash
bash tooling/browser/quality/plsql-lint.sh
```

One or more files (for example after changing the tool package; adjust the path to where the package lives):

```bash
bash tooling/browser/quality/plsql-lint.sh db/packages/ct_shipment_api.pks db/packages/ct_shipment_api.pkb
```

Output is one finding per line, `file:line:col RULE-ID message` (1-based). Verified example output:

```
t.pkb:4:9 G-3145 Avoid using SELECT * directly from a table or view
t.pkb:4:11 G-5060 Avoid unhandled exceptions
```

Raw command, for reference only (the wrapper runs the same command inside a temp directory because `-settings` is resolved relative to the scanned directory):

```bash
TERM=dumb sql -S -noupdates /nolog <<'SQL'
codescan -path db -settings codescan.json -format markdown
exit
SQL
```

## Reading and failing on results

Exit codes of `plsql-lint.sh`:

| Exit | Meaning | Action |
|---|---|---|
| 0 | Clean | Gate passes |
| 1 | Findings printed on stdout | Gate fails: fix, or accept with a reasoned entry in `codescan.json` |
| 2 | Tool error (no report, bad JSON, SQLcl missing) on stderr | Gate fails: fix the setup, do not treat as clean |

Notes from the script and from the test run:

- Reported line and column are 0-based in CODESCAN; the script converts them to 1-based.
- `sql` itself exits 0 even on errors, so only trust the script exit code, not a bare `sql` call.
- A rule named `ERR` is a syntax error found by CODESCAN. Treat it as a finding.
- `APEX-nnn` findings describe the whole application and have no real line. Run the script with no arguments (or pass every file of the app) for them to be reliable.
- The wrapper has no severity filter: any finding fails. Accepted findings carry a reason, see `scan-findings.md`.

## How Claude Code should invoke it after changes

1. After creating or editing any `.sql`, `.pks`, `.pkb`, `.apx` (or other SQL/PL/SQL) file, run `bash tooling/browser/quality/plsql-lint.sh <changed files>`.
2. On exit 1, fix the code and re-run until exit 0. Fix the cause; do not add ignore entries to silence a rule unless the rule truly does not apply, and then include the reason.
3. On exit 2, report the tool error to the user; do not claim a clean scan.
4. Before opening a PR or finishing a task, run the script once with no arguments, so the whole-app `APEX-nnn` rules are covered.
5. Per the MVP run order, run this gate first (with APEX-SERT), then utPLSQL, then Playwright.
6. State in the PR which commands were run and which were not.

CODESCAN works on files, not on the database. Code that Claude Code runs only through the SQLcl MCP server must also exist as a file in the repo to be scanned.
