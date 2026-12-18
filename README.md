# Control Tower

Material from the webinar **From Prompt to Production: Live APEX Development with AI, Built to Pass Review**,
presented by [Louis Moreaux](https://github.com/LouisMoreaux) and [Plamen Mushkov](https://github.com/plamen9).

**Watch the recording:** [Two Experts. Two Hours. One Live Build Application](https://www.youtube.com/watch?v=KMKisFZMdYQ) (YouTube)

Control Tower is an Oracle APEX app for a logistics manager. It answers one question: *what is delayed, where is it,
and what do I do about it?* It was built by prompting Claude Code, which wrote the SQL, PL/SQL and APEX source files
and imported them.

![How Control Tower fits together](docs/diagram/control-tower-overview.svg)

## What the app does

- Dashboard with KPI tiles, charts, site cards and faceted search
- Shipment list and a validated form to create a shipment
- Live map with curved, status-colored routes between sites
- Site maintenance for managers
- An AI assistant that answers questions and creates a shipment after confirmation

![Control Tower dashboard](docs/img/screenshots/dashboard.png)

![Live Shipments map](docs/img/screenshots/live-shipments.png)

<img src="docs/img/screenshots/assistant.png" alt="The Control Tower assistant" width="360">

## Follow the webinar

| Start here | What it is |
|---|---|
| [Build prompts](docs/live-build/initial-prompts.md) | The ordered prompts that build the app, each with a check |
| [Plamen's prompt](docs/live-build/plamen-prompt.md) | The prompt that restyled the app, with its change requests |
| [AGENTS.md](AGENTS.md) | The project instructions Claude Code reads |
| [implement-issue skill](.claude/skills/implement-issue/SKILL.md) | Takes one GitHub issue to a pull request |

## Run it yourself

### Prerequisites

- Oracle Database 23.26 or later and APEX 26.2
- An APEX workspace, its parsing schema and a workspace administrator
- [SQLcl](https://www.oracle.com/database/sqldeveloper/technologies/sqlcl/) 26.3
- Access to OCI Generative AI, model `openai.gpt-oss-120b`, and an OCI API key
- For the backend tests, [utPLSQL v3](https://www.utplsql.org/). For the browser tests, Node.js

### 1. Database

Clone this repository, start SQLcl in its root folder and connect as the parsing schema:

```sql
@db/install.sql
```

This creates the tables, sequence, views and packages, and loads the sample data (12 sites, 32 shipments).

### 2. AI service

Copy the two service templates and fill in your OCI values, as described in [setup/README.md](setup/README.md). The
import in the next step creates the service.

### 3. Application

In SQLcl, with the absolute path of your clone:

```sql
apex validate -input /path/to/repo/applications/400
```

```sql
apex import -input /path/to/repo/applications/400 -workspaceid <workspace id> -id 400 -schema <parsing schema>
```

Use another `-id` if 400 is taken. An import replaces the app with that ID. Find your workspace ID with
`select workspace_id, workspace from apex_workspaces;`. A deprecation warning about `faviconHtml` is harmless.

Then enter the private key of the web credential, step 3 of [setup/README.md](setup/README.md).

### 4. Roles

In App Builder, open the app, then Shared Components, Application Access Control, Add User Role Assignment. Give each
workspace user the `Manager` or `Viewer` role. A user with no role cannot open the app.

### 5. Tests

- Backend: [PL/SQL unit testing](docs/quality/plsql-testing.md) (utPLSQL)
- Browser: [end-to-end tests](tests/e2e/README.md) (Playwright)

To work on the app with Claude Code, fill in the Target table in [AGENTS.md](AGENTS.md). The browser sign-in script
`tooling/browser/sign-in.sh` needs `agent-browser` and `APPLICATION_URL`, `USER` and `PASSWORD` in a `.env` file at
the root, which Git ignores.

## Repository map

| Folder | Content |
|---|---|
| `applications/400/` | APEX application source (APEXlang) |
| `db/` | Tables, views, packages and sample data |
| `docs/` | Specifications, design guide, build prompts and quality gates |
| `setup/` | AI service templates |
| `tests/` | utPLSQL and Playwright tests |
| `tooling/` | Lint, security scan and browser sign-in scripts |

## Documentation

- [MVP specification](docs/control-tower-mvp.md) and [application specification](docs/app-spec.md)
- [Screens](docs/screens.md), [data model](docs/data-model.md) and [sample data](docs/sample-data.md)
- [AI assistant](docs/ai-assistant.md)
- [Design guide](docs/design.md) and [design-to-APEX prompt](docs/design-to-apex-prompt.md)
- [Quality gates](docs/quality/quality-gates.md), [tool setup](docs/quality/tooling-setup.md),
  [CODESCAN](docs/quality/plsql-codescan.md) and [example scan findings](docs/quality/scan-findings.md)

## License

[MIT](LICENSE)
