# Control Tower

Oracle APEX app, built live with Claude Code. Read `docs/app-spec.md` first, then `docs/control-tower-mvp.md`.

## Session rules

- Claude Code writes all SQL, PL/SQL and APEX source files and imports them. No Quick SQL, no APEX Builder AI Assistant.
- Bind variables only. No SQL built from user or model input.
- One small step at a time. Stop and report after each step, with a diff summary.

## Target

Fill in your own values before the first session.

| Item | Value |
|---|---|
| SQLcl saved connection (via SQLcl MCP) | `<connection>` |
| APEX workspace | `<workspace>` |
| Workspace ID | `<workspace id>` |
| Parsing schema | `<parsing schema>` |
| Application ID | `400` |

Before any import, confirm `select user from dual` returns the parsing schema, and pass the workspace ID explicitly.

## Layout

File names follow `docs/live-build/initial-prompts.md`.

- `db/`: one folder per object type, one file per object, each re-runnable:
  - `db/tables/` (`sites.sql`, `shipments.sql`, ...), constraints and indexes stay in the table file
  - `db/sequences/`, `db/views/` (`ct_site_status_v.sql`, ...)
  - `db/packages/` (`ct_shipment_api.pks` / `.pkb`, ...)
  - `db/data/` (`sample_data.sql`)
  - `db/install.sql` runs everything in this order: tables, sequences, views, packages, data
- `tests/`: utPLSQL package in `tests/plsql/` (`ct_shipment_api_test.pks` / `.pkb`), Playwright specs in `tests/e2e/`
- `applications/<Application ID>/`: application source (APEXlang). Edit the files here, then validate and import with the SQLcl MCP:
  - Once per checkout: export app <Application ID> to an empty temporary directory (command under "Export first", without `-expcomponents`) and copy its `control-tower/workspace-components/` into `applications/<Application ID>/`. The app references the workspace's AI service, so validate fails with `REFERENCE_NOT_FOUND` without it. Git ignores the copy.
  - `apex validate -input <abs path>/applications/<Application ID>`
  - `apex import -input <abs path>/applications/<Application ID> -files <abs path of each changed file> -workspaceid <Workspace ID> -id <Application ID> -schema <Parsing Schema>`
  - Check `apex_applications` and the page list afterwards, a "successful" import is not proof.
  - Run the import from a connection with no APEX session attached, otherwise it fails with ORA-20987.

## APEXlang rules

- **Standard components first.** Build with what APEX ships: region and item types, template components, template options, declarative Dynamic Actions, Theme Roller.
- **Ask before custom code.** When no standard component meets the requirement, stop before writing any custom HTML, CSS or JavaScript: say what the closest standard component lacks and what you would write, then wait for a yes.
- **File by file.** Other people may change app <Application ID> in parallel, so export, edit and import only the files your task changes. A whole-app import overwrites their work: ask before running one, and before deleting a component.
- **Export first.** Others may have changed your files in the workspace, and an import overwrites them. Before editing a file under `applications/<Application ID>/`:
  1. Confirm `git status` is clean for that file. If it is not, stop and ask.
  2. With the SQLcl MCP, export to an empty temporary directory. The app lands in `<abs temp path>/control-tower/`.
     - Pages: `apex export -applicationid <Application ID> -exptype APEXLANG -expcomponents "PAGE:<n>" -dir <abs temp path>`
     - Any other file: drop `-expcomponents` (APEXlang rejects shared components there) and take only that file from the full export.
  3. Copy it over its counterpart in `applications/<Application ID>/`.
  4. Read `git diff` on it and keep every change from the workspace. The export also reorders properties and adds blank lines, so look past that noise.

  Right before the import, export the same files to a new directory and compare with the first export. Any difference is a change made in the meantime: merge it into `applications/<Application ID>/` first.

## Browser verification

A step that changes a page, shared component or CSS is done only after it is seen working in the browser. After the import:

1. Sign in: `tooling/browser/sign-in.sh` prints a session name. Pass `--session <name>` on every `agent-browser` command (`agent-browser skills get core` lists them). The script reads the credentials from the root `.env` itself (`APPLICATION_URL`, `USER`, `PASSWORD`), so leave that file unopened.
2. Open each changed page and exercise the changed behavior. Wait on a URL or known text: APEX pages may never reach `networkidle`.
3. Check the result with `snapshot -i` and `errors`. Take a screenshot only to judge theme or layout.
4. Report what was checked, then `agent-browser --session <name> close`.

If sign-in fails or you are not allowed to run it, report the step as not verified in the browser.

## Theme and roles

- Theme style is `Control Tower`, a Theme Roller style based on Vita (the JSON is in `applications/<Application ID>/shared-components/themes/universal-theme/theme.apx`, the compiled CSS is a theme static file). After changing its JSON, re-save it in Theme Roller to recompile, then export the app into `applications/<Application ID>/`. Custom CSS goes on top through the app CSS file URLs (`applications/<Application ID>/application.apx`). Theme Roller owns the palette, buttons and radius. Font, status colors, badges and `--u-*` tokens live in one file, `applications/<Application ID>/shared-components/static-files/css/control-tower.css`. Vita hard-codes some component colors, so the CSS file also overrides those variables. Details in `docs/design.md`. Do not add hex colors to regions.
- Brand tokens decided: primary `#e61e4d`, font Inter, text-only logo.
- Authorization schemes `viewer` and `manager` match app roles by role name (`Viewer`, `Manager`, set in `applications/<Application ID>/shared-components/acl-roles.apx`). `viewer` also admits managers. `CT_SHIPMENT_API.is_manager` calls the scheme named `manager`.
- Roles are assigned per user in the app's access control list, not in the source. A user with no role cannot open the app.
