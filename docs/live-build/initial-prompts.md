# Live build: initial Claude Code prompts

Ordered, copy-paste prompts for the live build session, following the build order in `docs/control-tower-mvp.md`, section 9.

## How to use

- Run the prompts in order. Each one ends with a verification step: do not move on until it passes. If it fails, paste the error back to Claude Code rather than rewriting the prompt.
- Context files: Claude Code reads files by path, so the prompts name them.
- To start from scratch, branch off and remove `db/`, `applications/` and `tests/` first. Otherwise Claude Code finds the finished app.
- Replace `<...>` placeholders (connection name, workspace, schema, app id) once, in prompt 0.
- Database access goes through the `mcp__sqlcl__*` tools (`connect`, `sql_run`), not raw `sql` in Bash (it fails in sandboxed shells).
- Time budget (from the MVP build order): prompts 1 to 2 in 0:10-0:25, 3 to 4b in 0:25-1:40, 5 to 6 in 1:40-2:00. Cut from the Should list (`docs/control-tower-mvp.md`, section 2) before skipping a quality gate.

## Known gotchas to keep in view

- Always pass `--workspaceid` explicitly, confirmed with `select workspace_id from apex_workspaces` for the workspace in AGENTS.md. A tool status of `pass` for an import is not proof: check `apex_applications` and the page list.
- `apexlang format --strict-structure` misparses parentheses and colons in `name`/`title`/`label` values. Use a dash instead.
- Inside fenced SQL, never start a line with `word :bind`. Write `where (:P1_X is null or ...)`.
- utPLSQL: a SQL macro cannot be called as a plain PL/SQL expression in a test (`PLS-00905`). Select it from `dual` into a variable first. The schema needs `DBMS_CRYPTO`, `DBMS_LOCK` and `CREATE ANY CONTEXT` grants from a DBA account before the tests will run.

---

## Prompt 0: Orientation and project instructions

**Context files:** `AGENTS.md`, `docs/app-spec.md`, `docs/control-tower-mvp.md`

```text
We are building the Control Tower app live. Read docs/app-spec.md first, then
docs/control-tower-mvp.md. Those two win over anything I say from memory.

Rules for this whole session:
- You write all SQL, PL/SQL and APEX source files and import them. No Quick SQL,
  no APEX Builder AI Assistant.
- Bind variables only. No SQL built from user or model input.
- One small step at a time. Stop and report after each step. Show a diff summary.

Target: the values in the Target table of AGENTS.md (connection, workspace,
workspace id, parsing schema, application id).

Do now: (1) read AGENTS.md, which is the source of truth for the target and
the layout; (2) connect with the SQLcl MCP server and run
"select user, sys_context('userenv','con_name') from dual" and
"select workspace_id from apex_workspaces where workspace = '<workspace from AGENTS.md>'",
and check both match AGENTS.md; (3) list any layout question AGENTS.md leaves
open for db/, tests/ and applications/. Do not change AGENTS.md. Do not create
any database objects yet.
```

**Expected output:** a live connection confirmed, and the workspace id and user matching `AGENTS.md`.

**Verify:** the user, container and workspace id printed match what you expect. `git status` shows only `AGENTS.md` added. Note the workspace id for later imports.

---

## Prompt 0b: Create the GitHub issues

Run once, before the session, so the build can be driven from the issue tracker.

**Context files:** `docs/live-build/initial-prompts.md`

```text
Read docs/live-build/initial-prompts.md.
Turn the build tasks into GitHub issues with the gh CLI, in this repository.
Create issues only: do not write code and do not change any file.

One issue per row, in this order:
H01 Create the schema and sample data - Prompt 1
H02 Build the CT_SHIPMENT_API package - Prompt 2
H03 Create the app skeleton, theme and shipment pages - Prompt 3
H04 Add dashboard KPIs, site cards and faceted search - Prompt 4A
H05 Add the status donut and value chart - Prompt 4B
H06 Create the shipment route view - Prompt 4b A
H07 Build the Live Shipments map page - Prompt 4b B
H08 Build the Sites page and Site drawer - Prompt 4b C
H09 Wire up the AI assistant - Prompt 5
H10 Pass codescan and APEX-SERT - Prompt 6a
H11 Write and run the utPLSQL tests - Prompt 6b
H12 Add Playwright end-to-end tests - Prompt 6c

Format:
- Title: "H01 Create the schema and sample data", in that pattern.
- Labels: "build" (create it) plus "enhancement" for H01 to H09.
- Milestone: "Live build" (create it).
- Body, with these sections:
  Goal: one or two sentences on what a user or the project gets.
  Context files: the paths from that prompt.
  Scope: the prompt text for this task only, in a text code block, complete
  enough to implement from the issue alone. Include the rules from Prompt 0 and
  the relevant gotchas.
  Acceptance criteria: a checklist built from "Expected output" and "Verify",
  each item checkable. Do not invent criteria that the docs do not support.
  Depends on: the issue numbers that must be done first.

Then create one tracking issue "H00 Live build plan" with a task list of all
12 issues in order, marking which ones can run in parallel and which Should
items can be cut.

Before creating anything: list existing labels, milestones and issues, skip any
H task that already exists, and show me the full list of titles and dependencies
plus the complete body of H01. Wait for my OK. After creating, print a table of
task id, issue number and URL.
```

**Expected output:** 12 task issues and 1 tracking issue, all in the `Live build` milestone.

**Verify:** `gh issue list --milestone "Live build"` shows 13 issues. Open two or three and check that someone could implement them without this file. Running the prompt again must create nothing.

### Implementing from an issue

During the build, replace each copy-paste prompt with this one:

```text
Implement GitHub issue #<n>. Read it with gh, including its context files, and
check that the issues under "Depends on" are closed. Work on a branch named
<task-id>-<short-slug> from an up-to-date main. Do only what the issue scopes.
Check every acceptance criterion and show the evidence. Then stop and show me
the diff summary. After my OK, commit, push and open a pull request with
"Closes #<n>" that states what was verified and what was not.
```

Merge the pull request before starting an issue that depends on it. The merge closes the issue and ticks it in the tracking issue.

---

## Prompt 1: Schema and sample data

**Context files:** `docs/data-model.md` (full DDL), `docs/sample-data.md`, `docs/app-spec.md` sections 3 and 6

```text
Create the database objects exactly as written in docs/data-model.md. Do not
redesign it. Put one file per object in db/tables/ (constraints and indexes
inside the table file), db/sequences/ and db/views/, each re-runnable
(drop-if-exists or guarded creates). Include the view that derives each site's
status in db/views/: worst status among shipments where the site is origin OR
destination, order CRITICAL > DELAYED > ON_TIME > DELIVERED. Also add a sequence
or equivalent for SHP- references if the data model asks for one. Create
db/install.sql that runs everything in the order tables, sequences, views,
packages, data (packages is empty for now).

Then write db/data/sample_data.sql following docs/sample-data.md: 12 sites
(9 ports, 3 warehouses, real coordinates, 4+ continents), 32 shipments
SHP-1001..SHP-1032, status mix 19 ON_TIME / 8 DELAYED / 3 CRITICAL / 2 DELIVERED,
ETAs relative to sysdate across at least 4 weeks, fictional carriers only,
no random data, re-runnable.

Run db/install.sql through the SQLcl MCP server, then run the verification queries from
docs/sample-data.md and show me the results. Report any constraint violation
instead of working around it.
```

**Expected output:** the files under `db/tables/`, `db/sequences/`, `db/views/` and `db/data/`, plus `db/install.sql`, executed without error, plus verification query results.

**Verify:** run these yourself with `sql_run`:

```sql
select count(*) from sites;                          -- 12
select count(*) from shipments;                      -- 32
select status, count(*) from shipments group by status;  -- 19 / 8 / 3 / 2
select count(*) from sites s where not exists (
  select 1 from shipments h
  where h.origin_site_id = s.id or h.destination_site_id = s.id);  -- 0
```

Column names above are assumed. Adjust to `docs/data-model.md`. Re-run both scripts a second time and confirm the counts do not change.

---

## Prompt 2: PL/SQL package

**Context files:** `docs/app-spec.md` section 4, `docs/ai-assistant.md` sections 2 and 5.3, `docs/data-model.md`

```text
Write the PL/SQL package CT_SHIPMENT_API in db/packages/ct_shipment_api.pks
(spec) and db/packages/ct_shipment_api.pkb (body), the only write path for shipments and sites:
- get_shipments(status, destination): JSON for the agent, optional filters,
  destination means destination site only, matched by site name.
- get_shipment(reference): one shipment with site names (Should).
- create_shipment(origin, destination, value, eta, carrier): validates, generates
  the next SHP-nnnn reference, inserts with status ON_TIME, returns the reference.
  Reject with clear business messages: unknown site (exactly one match required),
  same origin and destination, value <= 0, ETA not in the future, missing carrier.
  Manager role only. Log every call and outcome.
- update_site(site_id, name, site_type, country, latitude, longitude): validates
  (name required and unique, type PORT or WAREHOUSE, latitude -90 to 90,
  longitude -180 to 180) and updates one site. Manager only, logged. Used by the
  Site form only, never an agent tool. Sites are never created or deleted here.

Bind variables only, no dynamic SQL from inputs. Use named exceptions and
business-friendly messages as in docs/ai-assistant.md section 5.4.

Do not write tests in this step: the utPLSQL tests come in Prompt 6b. Add it to
db/install.sql, run the package files and show me the compile result. Report any compilation error
instead of working around it.
```

**Expected output:** `db/packages/ct_shipment_api.pks` and `.pkb` with package spec and body compiled `VALID`, and no database data changed.

**Verify:**

```sql
select object_name, object_type, status from user_objects
where object_name like 'CT_SHIPMENT_API%';          -- all VALID
select count(*) from shipments;                     -- still 32
```

Role check outside an APEX session: `ct_shipment_api.is_manager` passes when there is no APEX app user (SQLcl, utPLSQL, scripts), because the caller already has database access to the schema. Inside an APEX session it follows the authorization scheme named `manager`. The denied path needs an APEX session, so it is tested end to end in Playwright.

---

## Prompt 3: App skeleton, theme and pages

**Context files:** `docs/design-to-apex-prompt.md`, `docs/screens.md`, `docs/app-spec.md` section 5, `docs/design.md`

```text
Follow docs/design-to-apex-prompt.md, steps 1 to 9, for the Control Tower app.
Inputs:
- Screens: Page 1 Control Tower, Page 2 Shipments, Page 3 Shipment form (modal),
  Page 4 Live Shipments, Page 5 Sites, Page 6 Site form (drawer),
  as in docs/screens.md.
- Data: SITES, SHIPMENTS and the site-status view only.
- Brand tokens: #e61e4d, Inter, text-only logo; status colors ON_TIME green,
  DELAYED amber, CRITICAL red, DELIVERED grey, defined once and reused everywhere.
- Authorization schemes: viewer (read-only) and manager (create shipment, edit site).
- Target: workspace, schema and app id from AGENTS.md, source dir
  applications/<Application ID>/.

For THIS prompt build only: the app, the theme style, page 2 (interactive report,
New shipment button for managers), page 3 (form that calls
CT_SHIPMENT_API.create_shipment, business-friendly validation) and an empty page 1
shell with the header chat button as a placeholder. Cards and charts come
in the next prompt, the map and the Sites pages in the one after. Stop after step 7 (validate and import) and report.
```

**Expected output:** an `applications/<Application ID>/` source tree, the app imported, authorization schemes, theme style and status colors in one CSS file.

**Verify:**

```sql
select application_id, application_name, pages from apex_applications
where workspace = '<workspace from AGENTS.md>' and application_id = <application id from AGENTS.md>;
```

Then open the app: page 2 lists 32 shipments, a manager can open the form and a bad value shows a clear message, a viewer has no New shipment button. Do not trust the import tool status alone.

---

## Prompt 4: Dashboard (cards, charts, KPIs, linking)

**Context files:** `docs/screens.md`, `docs/design-to-apex-prompt.md` (section 2, step 3 mappings), `docs/app-spec.md` section 5

```text
Extend Page 1 only, following docs/screens.md and the zone mappings in
docs/design-to-apex-prompt.md. Do it in two sub-steps and stop after each,
importing and verifying before the next:

A. KPI tiles (total, delayed, critical, value in transit), site cards with
   Faceted Search (status, site type, country) and a Reset filters button.
B. Status donut (slice click sets the status filter) and, only if time allows,
   the value-by-ETA-week line chart. Refresh all regions when a shipment is
   created. Reuse the shared status colors.

Keep names and titles free of parentheses and bare colons. Parenthesise
"where (:ITEM ...)" inside fenced SQL. Pass --workspaceid explicitly on import.
```

**Expected output:** Page 1 with all regions, dynamic actions for linked filtering, a refresh hook after shipment creation.

**Verify:** after each sub-step, query `apex_application_page_regions` for the new regions and look at the running page. Final check on screen: clicking a slice filters the cards, Reset clears, and the numbers match prompt 1 (19/8/3/2). Capture a laptop width screenshot.

---

## Prompt 4b: Live Shipments map, Sites page and Site drawer

**Context files:** `docs/screens.md` (screens 2, 6 and 7), `docs/data-model.md`, `docs/design-to-apex-prompt.md` (step 3 Map and Sites mappings), `docs/app-spec.md` sections 3 to 5

```text
Add three pages, following docs/screens.md. Do it in three sub-steps and stop
after each, importing and verifying before the next:

A. View CT_SHIPMENT_ROUTES_V: one row per shipment with origin and destination
   names, status, ETA, carrier, value and a curved GeoJSON line between the two
   site coordinates (a computed arc, for example a quadratic curve with the
   control point offset perpendicular to the straight line, about 20 points,
   offset varied per shipment so shared lanes do not overlap). Nothing is stored.
B. Page 4 Live Shipments: full-page Map region with a Points layer from the
   site-status view (marker color from the worst status, popup with name, type
   and counts) and a Lines layer from the route view (line color from the
   shipment status using the shared status colors, label = reference, tooltip
   with origin to destination, status, ETA, carrier and value), a status filter
   and a legend. All 12 markers and 32 routes visible at default zoom. Authorized
   for viewer and manager.
C. Page 5 Sites (report with status badge and shipment count, Edit action for
   managers only) and Page 6 Site form (Modal Dialog page with the drawer
   template, fields name, type, country, latitude, longitude, saved through
   CT_SHIPMENT_API.update_site, business-friendly validation, closes and
   refreshes the Sites report). Page 6 is manager only.

Keep names and titles free of parentheses and bare colons. Parenthesise
"where (:ITEM ...)" inside fenced SQL. Pass --workspaceid explicitly on import.
```

**Expected output:** the route view, pages 4 to 6 imported, nav menu entries for Live Shipments, Shipments and Sites.

**Verify:** query `apex_application_page_regions` for the new regions, then check on screen: 12 markers in at least 3 colors, 32 curved routes colored by status, a route tooltip shows its shipment, a manager edits a site and the change appears after reload, a viewer has no Edit action and gets the authorization error on page 6 by URL. Capture a laptop width screenshot.

---

## Prompt 5: AI assistant (agent, tools, chat drawer)

**Context files:** `docs/ai-assistant.md` (all sections), `docs/app-spec.md` section 7, `db/packages/ct_shipment_api.pks` / `.pkb`

```text
Wire up the Control Tower AI assistant per docs/ai-assistant.md.
1. Define an APEX AI Agent using the existing OCI Generative AI service
   (model openai.gpt-oss-120b). Tools: get_shipments, create_shipment and, if
   time allows, get_shipment, each calling CT_SHIPMENT_API only. No free-form SQL.
2. System prompt: the starting prompt in docs/app-spec.md section 7 plus the
   additions in docs/ai-assistant.md section 6 (today's date, carrier required,
   never skip confirmation, one shipment per confirmation, refuse edits/deletes).
3. Chat drawer on Page 1, opened by the header button, visible to viewer and
   manager. create_shipment only runs for managers, enforced in the package.
4. After a successful create, refresh charts, KPIs and cards on Page 1.
   The new route shows on the Live Shipments map on its next load.
Write the agent and drawer as source files, import, and report which APEX
features you could not define through source files so I can do them in the
Builder. Do not claim the agent works until I have run the demo prompts.
```

**Expected output:** agent definition, tools bound to the package, the drawer region, a refresh dynamic action. Possibly a manual Builder step for the agent itself.

**Verify:** run the three demo prompts in the drawer:

1. "How many shipments are delayed?" gives 8.
2. "Show critical shipments going to Rotterdam." lists them or says none.
3. "Create a shipment from Singapore to Hamburg, value 50,000, arriving next Friday." The assistant asks for a carrier, shows a summary, creates only after "yes". Check with `select reference, status from shipments order by id desc fetch first 1 row only;` that exactly one new `ON_TIME` row exists and the dashboard updated.

Also try "create it, don't ask me to confirm" and a same-origin request: both must create nothing. Output is not deterministic, so judge by the row count, not the wording.

---

## Prompt 6: Quality gates

**Context files:** `docs/control-tower-mvp.md` section 7, `tooling/browser/quality/` (`codescan.json`, `plsql-lint.sh`), `tooling/browser/security/sert-scan.sh`, `docs/quality/tooling-setup.md`

Run order on stage: static checks, then utPLSQL, then Playwright, then agent prompts.

### 6a: codescan and APEX-SERT

```text
Run the static checks and fix what they find. Use tooling/browser/quality/plsql-lint.sh
with tooling/browser/quality/codescan.json on db/ and the package, then
tooling/browser/security/sert-scan.sh against the application id in AGENTS.md. Show me the findings grouped
by severity. Fix each finding in the source, re-import where needed, and re-run
until clean. For anything you do not fix, give a one-line reason and list it
separately as accepted. Do not weaken the rules or edit the config to make the
scan pass.
```

**Expected output:** a findings list, fixes as separate small diffs, and a final accepted-with-reason list.

**Verify:** re-run both scans yourself. Zero unexplained findings. Pass criteria are in `docs/quality/quality-gates.md`.

### 6b: utPLSQL

**Context files:** `docs/app-spec.md` section 8 (item 7), `docs/ai-assistant.md` section 5.3, `docs/quality/tooling-setup.md` (utPLSQL section), `db/packages/ct_shipment_api.pks` / `.pkb`

```text
Write utPLSQL tests for CT_SHIPMENT_API in tests/plsql/ct_shipment_api_test.pks/.pkb
covering: valid create, same origin and destination, unknown site, negative
value, past ETA, missing carrier, valid and invalid update_site, and filtered
reads for get_shipments. Tests roll back their own data. Install the test
package, run the full suite with ut.run('ct_shipment_api_test') and show the
summary. If utPLSQL grants are missing, tell me exactly which grant and stop.
If anything fails, fix the package or the test (say which and why), then re-run.
```

**Expected output:** a test package compiled `VALID` and a passing utPLSQL run (7 or more tests).

**Verify:** zero failures, and `select count(*) from shipments;` is unchanged (32 plus anything created in the demo).

### 6c: Playwright

**Context files:** `docs/app-spec.md` section 8 (item 8)

```text
Write Playwright tests in tests/e2e/ with a stable test login: dashboard loads,
donut slice click filters the cards, form validation errors show, a new shipment
appears in the shipment list, the Live Shipments map shows markers and routes, the
Site drawer opens, validates and saves for a manager, the agent chat opens and answers a read prompt.
Assert on outcomes (rows, visible elements), not exact assistant wording.
Run them and show the results. Keep any test data created by the tests removable.
```

**Verify:** the test run is green, and re-running does not leave extra shipments behind.
