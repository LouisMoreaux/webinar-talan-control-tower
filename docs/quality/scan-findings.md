# codescan and APEX-SERT findings

An example of a real run against app 400 with SQLcl 26.3.
Pass rule (MVP section 8): no high finding, and every other finding fixed or accepted with a reason.
No rule or config was changed to pass: `codescan.json` still has an empty ignore list.

| Scan | Before | After | Command |
|---|---|---|---|
| APEX-SERT | 21 (0 high, 15 medium, 6 low), score 87 | 4 (0 high, 4 medium, 0 low), score 97 | `bash tooling/browser/security/sert-scan.sh --connection <connection> --app 400` |
| codescan | 114 | 84 | `bash tooling/browser/quality/plsql-lint.sh $(git ls-files db tests applications \| grep -E '\.(sql\|pks\|pkb\|apx)$')` |

codescan is scoped to this project's `db/`, `tests/` and `applications/` files. Both scans still exit 1: every remaining
line is listed under Accepted.

## Fixed

codescan has no severity levels, so its findings are grouped by what they affect.

| Severity | Findings | Fix |
|---|---|---|
| SERT medium | Pages 1, 2, 5 without a page authorization scheme | `viewer` scheme on the pages |
| SERT medium | Button, card action and list/breadcrumb entries not matching their target page | `manager` on the New shipment buttons and the Edit card action; `viewer` on every navigation menu and breadcrumb entry |
| SERT medium, `APEX-024` | No session idle or length limit | 1 hour idle, 8 hours total |
| SERT medium, `APEX-029` | No error handling function | `CT_ERROR.HANDLE` (`db/packages/ct_error.pks` / `.pkb`) |
| SERT medium | Shipments report: maximum row count 1000 | 999 |
| SERT low, `APEX-026` | Duplicate submissions allowed on 6 pages | Turned off on every page |
| `APEX-004`, `APEX-005` | Agent read tools and 6 dynamic actions without authorization | `viewer` scheme |
| `APEX-020` | `create_shipment`, the one agent tool that writes, ran without confirmation | `userApproval` with `requiresConfirmation` |
| PL/SQL, maintainability | `G-2110`, `G-2160`, `G-7430`, `G-8110` in `CT_SHIPMENT_API` | Subtype and `%type` declarations, assignments moved to the body, single return, no `count(*)` for existence |
| PL/SQL, style and error handling | `G-1010`, `G-5020`, `G-5080`, `G-7110`, `G-9030` in pages 3, 6 and the agent | Block labels, named exceptions instead of `sqlcode between`, the backtrace goes to the debug log, named notation, conversion default |

Also changed so the scan could run: page 1 held a multibyte character (`·`) in its SQL, which makes SERT end with
status `Failed` (upstream issue 69, see `docs/quality/tooling-setup.md`). It is now `unistr('\00B7')`, same output.

## Accepted

### APEX-SERT

| Rule (all medium) | Reason |
|---|---|
| Build Status: Run and Develop | This is the development workspace and the app is edited in App Builder. Set "Run Application Only" on a production deployment |
| Compatibility Mode: 26.1 | 26.1 is the "26.1 to 26.2" level, the newest one. The SERT rules are copied from 24.2 |
| Debug Mode: Allowed | `runtime.debugging` imports without effect (the dictionary stays "Allowed" with `true` and `false`). Debugging is needed in the development workspace; turn it off in the production deployment |
| Run Authorization on Public Pages: No | "Yes" would run the `viewer` scheme on the login page and block sign-in |

### codescan, application rules

| Rule | Count | Reason |
|---|---|---|
| `APEX-002`, `APEX-009`, `APEX-031` | 3 | The analyzer reads flat properties that APEXlang 26.2 writes in groups or has deprecated. `APEX_APPLICATIONS` shows authorization `viewer`, session state protection `Enabled`, exact substitutions `Yes` |
| `APEX-021` | 1 | Asks for `modernizeApp`. `APEX_APPLICATIONS.MODERNIZATION_AVAILABLE` is `No` |
| `APEX-020` | 4 | `today`, `get_shipments`, `get_shipment` and `refresh_dashboard` only read data or refresh the page. `create_shipment`, the one that writes, requires confirmation |
| `APEX-FR-1753` | 8 | The bind variables are the agent tool parameters, not page items |

### codescan, PL/SQL and SQL

| Rule | Count | Reason |
|---|---|---|
| `G-1050` literals | 40 | Status values and JSON keys, DDL defaults and check constraints, view, chart and card SQL. A constant per value would hide it |
| `G-5050` hard-coded errors | 22 | Each number is bound to a named exception in the package spec, and the message is the text the user reads |
| `G-5060` unhandled exceptions | 4 | Errors must reach the caller: `CT_ERROR`, the page or the agent. A `when others` that only re-raises adds nothing |
| `G-3145` | 1 | A `select *` over a `values` list of literals in the sample data, not a table |
| `PSR-203` | 1 | The outer-joined view's columns are selected |
