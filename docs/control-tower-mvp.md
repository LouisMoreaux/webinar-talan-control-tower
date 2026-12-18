# MVP Specification: Control Tower (Oracle APEX)

**Session:** From Prompt to Production: Live APEX Development with AI, Built to Pass Review
**Format:** Two-hour live build
**Purpose:** Define the smallest app that shows maps, charts, cards and an AI agent, and can go through design and quality gates on stage.

---

## 1. Product summary

A logistics manager monitors shipments between ports and warehouses, spots delays at a glance, and can create a new shipment, either through a form or by talking to an AI agent.

**Primary user:** Operations manager
**Core question the app answers:** "What is delayed, where is it, and what do I do about it?"

---

## 1b. Environment and tooling (confirmed)

| Item | Choice |
|---|---|
| Database | Oracle Database 23.26.4.1.0 |
| APEX | 26.2.1 |
| AI provider | OCI Generative AI, model `openai.gpt-oss-120b` |
| Backend tests | utPLSQL |
| Frontend tests | Playwright |
| Development | Claude Code, connected to the database through the SQLcl MCP server |

---

## 2. MVP scope

### MVP feature list

Priority: **Must** = needed for the session to count as done. **Should** = in the plan, but cut if time runs short (see cut order).

| # | Feature | Description | Priority |
|---|---|---|---|
| 1 | Data model | 2 tables (`SITES`, `SHIPMENTS`) with sample data | Must |
| 2 | Dashboard page | Donut chart and KPI tiles on one page | Must |
| 3 | Site cards | Card region with status badge and KPIs, with faceted search | Must |
| 4 | Linked filtering | Clicking a chart slice filters the cards and other regions | Must |
| 5 | Shipments list and create form | Shipments list page, plus a modal form to create a shipment, with validation | Must |
| 6 | AI agent | Chat panel to monitor shipments and create one, with confirmation | Must |
| 7 | Branding | Custom theme built live in Theme Roller | Must |
| 8 | Quality gates | `codescan`, APEX-SERT, utPLSQL, Playwright, code review and security checks | Must |
| 9 | Value line chart | Value by ETA week | Should |
| 10 | Edit existing shipment | Same modal form, in edit mode | Should |
| 11 | Second agent read tool | `get_shipment(reference)` | Should |
| 12 | Live Shipments map | Own page with sites as markers and shipments as curved, status-colored route lines between sites, with label and tooltip | Must |
| 13 | Sites page and edit drawer | Sites report plus a drawer to edit a site (name, type, country, coordinates), manager only | Must |

### In scope

Everything in the feature list above, built through Claude Code as described in section 9, with two roles only: viewer (read-only) and manager (can create shipments, directly or through the agent, and edit sites).

### Out of scope (explicitly)

- Real-time tracking or carrier integrations
- Multi-tenant setup, or any roles beyond viewer and manager
- Route optimization or distance calculation
- Document upload, notifications, email
- Mobile native packaging (responsive layout only)
- Deleting shipments, and creating or deleting sites in the UI (sites can be edited, but are otherwise seed data)
- Live vehicle positions on the map (routes are derived from site coordinates only)
- Agent write tools other than `create_shipment`
- Quick SQL and the APEX Builder AI Assistant (see section 9)

### Cut order if time runs short

Cut from the Should items, in this order. The Must items, including the quality gates, are never cut.

1. Value line chart (feature 9)
2. Edit of existing shipments, keep create only (feature 10)
3. Second agent read tool (feature 11)

---

## 3. Data model

### `SITES`

| Column | Type | Notes |
|---|---|---|
| `site_id` | number, identity, PK | |
| `name` | varchar2(100) | e.g. "Port of Rotterdam" |
| `site_type` | varchar2(20) | `PORT` or `WAREHOUSE` |
| `country` | varchar2(60) | |
| `latitude` | number | |
| `longitude` | number | |

### `SHIPMENTS`

| Column | Type | Notes |
|---|---|---|
| `shipment_id` | number, identity, PK | |
| `reference` | varchar2(20), unique | e.g. `SHP-1042` |
| `origin_site_id` | FK to `SITES` | |
| `destination_site_id` | FK to `SITES` | Must differ from origin |
| `status` | varchar2(20) | `ON_TIME`, `DELAYED`, `CRITICAL`, `DELIVERED` |
| `eta` | date | |
| `value_amount` | number(12,2) | Greater than 0 |
| `carrier` | varchar2(60) | |
| `created_by`, `created_on` | audit columns | |

### Sample data

- **Sites:** 10 to 12 real locations, for example Rotterdam, Hamburg, Singapore, Shanghai, Los Angeles, New York, Dubai, Santos, plus a few warehouses.
- **Shipments:** 25 to 40 rows, spread across statuses (about 60% on time, 25% delayed, 10% critical, 5% delivered).
- **Generation:** Claude Code writes the DDL and the inserts from a prompt (no Quick SQL, no APEX Builder AI Assistant), and runs them against the database. Review the coordinates on screen so they are believable.

---

## 4. Application structure

### Page 1: Control Tower (home dashboard)

| Region | Type | Behavior |
|---|---|---|
| KPI tiles | Cards or badges | Total shipments, delayed, critical, total value in transit |
| Status chart | Donut | Shipments by status. Slice click filters cards and KPIs |
| Value chart | Line chart | Value by ETA week (Should, first to cut) |
| Site cards | Cards | One per site: name, type, country, badge, shipment count |
| Faceted search | Faceted search | Facets: status, site type, country |
| AI chat | Chat panel (drawer) | Opens from a button in the header |

### Page 2: Shipments (list)

- Interactive report of shipments, with a "New shipment" button (manager only).

### Page 3: Shipment form (modal)

- Fields: origin, destination, value, ETA, carrier.
- Status defaults to `ON_TIME` on create.

### Page 4: Live Shipments (map)

| Region | Type | Behavior |
|---|---|---|
| Map | Map region, full page | Site markers colored by worst shipment status, popup with site name, type and counts. One curved route line (airplane-route style) per shipment from origin to destination, colored by shipment status, with the reference as label and a tooltip with origin to destination, status, ETA, carrier and value |
| Status filter | Select list or facet | Show or hide routes by status |
| Legend | Static content | The four status colors |

Routes come from the view `CT_SHIPMENT_ROUTES_V`. Curves are computed, not stored.

### Page 5: Sites (list)

- Report of sites: name, type, country, status badge, shipment count. "Edit" action per row (manager only). No create or delete.

### Page 6: Site form (drawer)

- Drawer dialog to edit one site: name, type, country, latitude, longitude, with business-friendly validation. On save it closes and refreshes the Sites report.

### Interactions (Dynamic Actions)

- Chart slice click: set the status filter, refresh cards and KPIs.
- Reset filters button.
- After any shipment is created (form or agent): refresh charts, KPIs and cards. The Live Shipments map picks it up on its next load.
- After a site is edited (drawer): refresh the Sites report. Cards and the map show it on their next load.

---

## 5. AI agent

### Role

A logistics assistant embedded in the app. It answers questions about shipments and creates new ones. It only acts through defined tools, never through free-form SQL.

### Agent loop

APEX runs the agent loop natively (AI Agents, OCI Generative AI provider with `openai.gpt-oss-120b`). We do not write the orchestration: we define the agent, its system prompt and its tools. Each tool is backed by the PL/SQL package below.

### Tools (PL/SQL package)

| Tool | Type | Purpose |
|---|---|---|
| `get_shipments(status, destination)` | Read | List shipments, optionally filtered |
| `get_shipment(reference)` | Read | Details for one shipment |
| `create_shipment(origin, destination, value, eta, carrier)` | Write | Insert a shipment, only after user confirmation |

### System prompt (draft)

> You are a logistics assistant for the Control Tower app. Use only the provided tools. Never invent shipments, sites or values. Before creating a shipment, summarize the details and ask the user to confirm. If a field is missing or a site is unknown, ask for it. Keep answers short.

### Demo prompts

1. "How many shipments are delayed?"
2. "Show critical shipments going to Rotterdam."
3. "Create a shipment from Singapore to Hamburg, value 50,000, arriving next Friday." Then confirm, and watch the charts update and the new route appear on the Live Shipments map.

### Guardrails

- Write tool requires explicit confirmation in the conversation.
- Origin and destination are validated against `SITES`, and must differ.
- Value must be greater than 0 and ETA must be in the future.
- Tools run with the signed-in user's permissions.
- Tool calls and outcomes are logged for review.

---

## 6. Design gates

| Gate | Check |
|---|---|
| Branding | Color, font and logo applied via Theme Roller, saved as a theme style |
| Consistency | One status color scheme shared by map markers, route lines, charts, cards and badges |
| Layout | Dashboard readable on laptop and phone widths |
| Clarity | Labels, empty states and error messages are written for the business user |

---

## 7. Quality gates

| Gate | What we check live |
|---|---|
| Code quality (SQLcl `codescan`) | Run the `codescan` command on the generated SQL and PL/SQL, review the findings, and have Claude Code fix them until the scan is clean or the remaining items are justified. Manual review covers naming, bind variables, no hardcoded values and error handling |
| Security (APEX-SERT headless scan) | Run an APEX-SERT scan in headless mode against the application, review the findings, and fix them. Manual review covers no SQL built by concatenating user or model input, authorization schemes on pages and the agent package, session state protection, and no sensitive data in the agent prompt |
| Backend tests (utPLSQL) | Tests on the PL/SQL tool package: valid create, same origin and destination rejected, unknown site rejected, negative value rejected, past ETA rejected, read tools return the expected filtered rows |
| Frontend tests (Playwright) | Dashboard loads with chart and cards; clicking a chart slice filters the cards; the shipment form shows validation errors; a new shipment appears in the list; the Live Shipments map shows markers and routes; the site drawer opens, validates and saves; the agent chat opens and answers a read prompt |
| Agent behavior | Scripted prompts, including an attempt to create a shipment without confirmation and an attempt to use an unknown site |

**Run order on stage:** `codescan` and APEX-SERT first (static checks, fast feedback loop with Claude Code fixing the findings), then utPLSQL (deterministic), then Playwright, then the agent prompts. Agent output from the model is not deterministic, so assert on the outcome (a row exists or not, a refusal happened) rather than on exact wording.

---

## 8. Success criteria

The session succeeds when all **Must** criteria are true by the 2:00 mark. The **Should** criteria are a bonus and never replace a Must.

**Must**

1. The home page shows a donut status chart, KPI tiles and site cards with sample data. The Live Shipments page shows sites and curved shipment routes on a map.
2. Clicking a chart slice filters the other regions. A manager can edit a site in the Sites drawer.
3. A manager can create a shipment through the form, with validation errors shown clearly. A viewer cannot.
4. The agent answers demo prompts 1 and 2 correctly, and creates a shipment in demo prompt 3 only after confirmation, after which the charts and KPIs update and the new route shows on the map.
5. The agent rejects invalid input (unknown site, same origin and destination, value of 0 or less, past ETA).
6. The app has a custom theme applied through Theme Roller, with one status color scheme shared by map, routes, charts, cards and badges.
7. The utPLSQL and Playwright tests pass.
8. `codescan` and APEX-SERT have been run, no high finding remains, and every other finding is fixed or accepted with a reason.
9. The code review and security checklist have been run.

**Should**

10. The line chart and shipment edit are in place.

---

## 9. Build approach and order (maps to the 2-hour session)

### Approach: a full Claude Code session

The whole app is built by prompting Claude Code. Quick SQL and the APEX Builder AI Assistant are not used.

- **Database work:** Claude Code writes and runs the SQL and PL/SQL (tables, sample data, tool package, utPLSQL tests) through the SQLcl MCP server.
- **APEX work:** Claude Code produces the application as source files (for example an exported, split APEX application) and imports it into the workspace. The APEX Builder is then used to view and run the result.
- **Version control:** The project lives in a Git repository, so every step is a visible diff and code review is natural.
- **Prompt discipline:** Start with a spec file and a short project instructions file (conventions, naming, security rules), so each prompt is small and repeatable.

### Build order

| Time | Step |
|---|---|
| 0:00-0:10 | Intro, the spec and project instructions, target result |
| 0:10-0:25 | Database: tables and sample data generated and run by Claude Code |
| 0:25-0:45 | App creation, pages and theme (branding) |
| 0:45-1:05 | Cards and faceted search |
| 1:05-1:25 | Live Shipments map (sites and curved routes), Sites page and drawer |
| 1:25-1:40 | Charts, KPIs and linking |
| 1:40-1:50 | AI agent (tool package and chat panel) |
| 1:50-2:00 | Design and quality gates, recap |

The pace here is a risk: generating and importing APEX application files takes iterations. Rehearse the loop before presenting it.

The quality gates need real time. If the build runs late, cut from the list in section 2 rather than skipping them, since they are the promise of the session title.
