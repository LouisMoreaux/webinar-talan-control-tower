# Quality gates for generated code

Minimum gates a change must pass before generated code (SQL, PL/SQL, APEX pages, tests) is accepted. They match the MVP success criteria (utPLSQL and Playwright tests pass; `codescan` and APEX-SERT run, findings fixed or accepted with a reason; review checklist run).

Tool setup and usage live in `tooling-setup.md`, `plsql-codescan.md` and `plsql-testing.md` (all in `docs/quality/`). Findings from a real run are in `scan-findings.md`. This page only defines the gates.

## Gates

| # | Gate | Pass criteria | Run by | Blocking |
|---|------|---------------|--------|----------|
| 1 | Secrets scan ([gitleaks](https://github.com/gitleaks/gitleaks)) | Zero findings on the staged diff or branch. A false positive is allowlisted with a comment, never ignored silently. | Claude Code or developer before commit; CI on the PR | Yes |
| 2 | PL/SQL CodeScan (SQLcl `codescan`, see `plsql-codescan.md`) | No high severity findings. Remaining findings are fixed or listed with a one-line reason. | Claude Code via SQLcl, then developer reviews | Yes for high severity, advisory for the rest |
| 3 | utPLSQL tests (see `plsql-testing.md`) | All tests pass, including the rejection cases (same origin and destination, unknown site, value <= 0, past ETA) the read tools, and `update_site` (valid and invalid). No tests skipped or disabled to get green. | Claude Code via SQLcl MCP; re-run by developer | Yes |
| 4 | APEX-SERT scan | No high severity findings on the application. Remaining findings fixed or accepted with a reason. | Claude Code (headless scan), developer reviews | Yes for high severity, advisory for the rest |
| 5 | Browser e2e smoke (Playwright) | Dashboard loads with chart and cards; a chart slice filters the cards; shipment form shows validation errors; a new shipment appears in the list; the Live Shipments map shows markers and routes; the site drawer opens, validates and saves; agent chat opens and answers a read prompt. Assert on outcomes, not model wording. | Playwright run (agent or developer) | Yes |
| 6 | Import check | The exported app and database objects install cleanly into a fresh workspace and schema with no errors or invalid objects (`user_objects` has no INVALID rows), and the app starts. | Developer or Claude Code via SQLcl and APEX import | Yes |
| 7 | Manual review | A human reads the diff against the checklist: bind variables only (no concatenated SQL), no hardcoded values, error handling, authorization schemes on pages and the agent package, session state protection, no sensitive data in agent prompts, no secrets. | Human reviewer | Yes |

## Order

Fast static checks first, then deterministic tests, then the browser, then human review:
1 secrets, 2 CodeScan, 4 APEX-SERT, 3 utPLSQL, 6 import check, 5 e2e smoke, 7 manual review.

## Accepting a finding

A non-blocking or accepted finding needs a written reason (PR description or code comment). "Fix or justify" is the rule; silent suppression fails the gate.

## Live demo subset (2-hour build)

Minimum to run on stage, all blocking:

1. Secrets scan (seconds, run before any commit).
2. PL/SQL CodeScan, with Claude Code fixing findings.
3. utPLSQL tests.
4. Browser e2e smoke (reduced to the dashboard load, form validation and new-shipment flows).
5. Manual review, using a short version of the checklist (bind variables, authorization, no secrets).

Deferred to the full pipeline outside the demo: the APEX-SERT scan if time is short (state this on stage), and the full import check on a fresh workspace.
