# Quality tooling: lint, utPLSQL and APEX-SERT

Tested on Autonomous Database 23.26.4.1.0 with APEX 26.2.1. Workspace and parsing schema are the ones in
`AGENTS.md`.

## PL/SQL and SQL lint (SQLcl CODESCAN)

```bash
bash tooling/browser/quality/plsql-lint.sh
```

With no arguments it scans every SQL, PL/SQL and APEXlang source in the repo. Exit 0 clean, 1 findings, 2 tool error.
It needs SQLcl 26.3 and python3, and no database connection.

No rule is excluded: `tooling/browser/quality/codescan.json` has an empty ignore list.

- The `APEX-nnn` application rules are reported. They show line 1 and judge a whole application, so run without file
  arguments for reliable results.
- Files keep their relative path in the temporary copy, and the settings file is the one next to the script.

## utPLSQL

utPLSQL v3.2.3 is installed in schema `UT3` with public synonyms, without the DDL trigger. The `UT3` password is
`UT3_PASSWORD` in `.env` (ignored by Git).

```sql
exec ut.run(user)
```

Leave a blank line after `--%suite(...)`, otherwise utPLSQL reports that the suite package does not exist.
Calling `ut` as `ADMIN` fails with ORA-06598; run tests from the parsing schema.

## APEX-SERT

APEX-SERT v24.2.27.1: applications 2100 (APEX-SERT) and 2101 (Administration) in workspace `SERT`, schemas `SERT_CORE`
and `SERT_PUB`.

```bash
bash tooling/browser/security/sert-scan.sh --connection "<connection from AGENTS.md>" --app <application id>
```

Exit 0 no failed rule, 1 failed rules, 2 tool error. Add `--brief` to leave out the fix guidance.

### How it was installed

- As `ADMIN`, over the **LOW** service (`install.sql`). HIGH fails with ORA-12838.
- `sert.properties`: blank workspace id, placeholder email addresses, `guardian_switch = none`,
  `builder_extension_job = none`.
- The `<include file="product/guardianController.xml">` entry was removed from `controller.xml` in the local copy used
  for the install. Guardian's installer insists on an `ACDC` user and blocks the whole install even when Guardian is
  switched off.
- Rules for 26.2: `sert_core.rules_pkg.upgrade_rules` (run once, then commit).
- Grants to the parsing schema: `execute` on `sert_core.eval_pkg`; `read` on `sert_core.evals_pub_v`,
  `eval_results_pub_v` and `rules_pub_v`.
- Builder extension: your project workspace only (Extensions > SERT > Evaluations).

Uninstall: `@product/sert/uninstall/uninstall_sert.sql` from the SERT sources, as `ADMIN`.

### Limits

- The 26.2 rule set holds 116 rules **copied from 24.2**. Nothing specific to APEX 25.x or 26.x is checked, AI agents
  included.
- Upstream issue 69: multibyte characters in an application's PL/SQL can raise ORA-06502 during a scan.
- Exceptions and approvals are made in the SERT UI. None exist.
- Placeholder email addresses mean SERT sends no usable notifications.
