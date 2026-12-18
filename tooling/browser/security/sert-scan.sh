#!/usr/bin/env bash
# =============================================================================
# sert-scan.sh: run an APEX-SERT security evaluation of one application, headless, and report the findings
# Usage  : sert-scan.sh --connection <saved SQLcl connection> --app <application id>
#          --connection  a connection saved in SQLcl (conn -save ...); never stored in this repo
#          --app         the id of the application to scan (it must be in the workspace of that connection's schema)
#          --brief       list the failed rules only, without the fix guidance
# Needs  : SQLcl (`sql`), SERT installed (a database prerequisite, checked first; a miss exits 2), and execute on sert_core.eval_pkg
#          for the connection's schema; no APEX session. The result also stays in SERT (evaluation row, committed).
# Output : the score, every failed rule (severity, rule, page, component, current value; a failure with an exception that is not
#          approved shows its status), most severe first, then one "how to fix" block per failed rule from SERT's own rule text
# Exit   : 0 no failed rule, 1 failed rules, 2 usage or tool error (never a pass)
# =============================================================================
set -u
conn=""; app=""; brief=0
while [ $# -gt 0 ]; do
   case "$1" in
      --connection) conn="${2:-}"; shift 2 ;;
      --app)        app="${2:-}"; shift 2 ;;
      --brief)      brief=1; shift ;;
      -h|--help)    sed -n '3,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
      *)            echo "sert-scan: unknown option: $1" >&2; exit 2 ;;
   esac
done
[ -n "$conn" ] || { echo "sert-scan: --connection is required" >&2; exit 2; }
case "$app" in ''|*[!0-9]*) echo "sert-scan: --app must be a number" >&2; exit 2 ;; esac
command -v sql >/dev/null 2>&1 || { echo "sert-scan: SQLcl (sql) not found" >&2; exit 2; }

work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
# Preflight: one read-only data dictionary query on the same connection. SERT is a database prerequisite.
cat > "$work/preflight.sql" <<'SQL'
set feedback off verify off heading off pagesize 0 linesize 200 trimspool on
select 'PREFLIGHT' || chr(9) ||
       case when not exists (select 1 from all_users where username = 'SERT_CORE') then 'SERT_ABSENT'
            when not exists (select 1 from all_objects where owner = 'SERT_CORE' and object_name = 'EVAL_PKG' and object_type = 'PACKAGE') then 'NO_GRANT'
            else 'OK' end
  from dual;
exit
SQL
TERM=dumb sql -S -name "$conn" @"$work/preflight.sql" >"$work/preflight.log" 2>&1
case "$(awk -F'\t' '/^PREFLIGHT/ {gsub(/[ \t\r]+$/, "", $2); print $2}' "$work/preflight.log")" in
   OK) ;;
   SERT_ABSENT) echo "sert-scan: APEX-SERT is not installed in this database (a database prerequisite). Setup: docs/quality/tooling-setup.md" >&2; exit 2 ;;
   NO_GRANT)    echo "sert-scan: this schema cannot execute sert_core.eval_pkg: the grant is missing. Ask your DBA for it. Setup: docs/quality/tooling-setup.md" >&2; exit 2 ;;
   *)           echo "sert-scan: SQLcl could not run the SERT preflight; first lines of the log:" >&2; head -n 15 "$work/preflight.log" >&2; exit 2 ;;
esac
script="$work/scan.sql"; log="$work/scan.log"
cat > "$script" <<'SQL'
set feedback off verify off heading off pagesize 0 linesize 4000 trimspool on serveroutput on long 100000 longchunksize 100000
whenever sqlerror exit failure
variable eval_id number
-- SERT's engine, called directly: it needs no APEX session (see docs/quality/tooling-setup.md)
begin
  sert_core.eval_pkg.eval(
    p_application_id    => to_number('&1'),
    p_rule_set_key      => 'SERT-SECURITY',
    p_run_in_background => 'N',
    p_eval_id_out       => :eval_id);
end;
/
commit;
select 'SCAN' || chr(9) || e.eval_id || chr(9) || trim(e.application_name) || chr(9) || trim(e.score) || chr(9) || trim(e.job_status)
       || chr(9) || trim(e.approved_score)
  from sert_core.evals_pub_v e
 where e.eval_id = :eval_id;
-- result carries the exception status of a failure; SERT counts only PASS and APPROVED as passed (eval_pkg.calc_score)
select 'FINDING' || chr(9) || r.rule_severity_key || chr(9) || r.rule_name || chr(9) || r.result || chr(9) || nvl(r.full_page_name, '-')
       || chr(9) || nvl(coalesce(r.component_name, r.item_name, r.region_name, r.shared_comp_name), '-')
       || chr(9) || nvl(r.current_value, '-')
  from sert_core.eval_results_pub_v r
 where r.eval_id = :eval_id
   and r.result not in ('PASS', 'APPROVED')
 order by decode(r.rule_severity_key, 'HIGH', 1, 'MEDIUM', 2, 3), r.rule_name, r.page_id;
select 'RULE' || chr(9) || k.rule_severity_key || chr(9) || k.rule_name || chr(9) || k.risk || chr(9) || nvl(k.help_url, '-')
       || chr(10) || trim(k.fix) || chr(10) || 'ENDRULE'
  from sert_core.rules_pub_v k
 where k.rule_id in (select r.rule_id from sert_core.eval_results_pub_v r where r.eval_id = :eval_id and r.result not in ('PASS', 'APPROVED'))
 order by decode(k.rule_severity_key, 'HIGH', 1, 'MEDIUM', 2, 3), k.rule_name;
exit
SQL
TERM=dumb sql -S -name "$conn" @"$script" "$app" >"$log" 2>&1
rc=$?
if [ $rc -ne 0 ] || grep -qE 'ORA-[0-9]+|SP2-[0-9]+|SQL Error|Connection failed' "$log" || ! grep -q '^SCAN' "$log"; then
   echo "sert-scan: SQLcl could not run the scan (exit $rc); first lines of the log:" >&2
   head -n 15 "$log" >&2
   exit 2
fi
status="$(awk -F'\t' '/^SCAN/ {gsub(/[ \t]+$/, "", $5); print $5}' "$log")"
[ "$status" = "Completed" ] || { echo "sert-scan: evaluation ended with status '$status'" >&2; exit 2; }
awk -F'\t' '/^SCAN/ {gsub(/[ \t\r]+$/, "", $6); printf "SERT scan of application %s (%s): eval %s, score %s%s\n", "'"$app"'", $3, $2, $4,
                     ($6 != "" ? ", with approved exceptions " $6 : "")}' "$log"
n="$(grep -c '^FINDING' "$log")"
if [ "$n" -eq 0 ]; then echo "no failed rules"; exit 0; fi
awk -F'\t' '/^FINDING/ {gsub(/[ \t]+$/, "", $7); printf "%-6s %-40s page: %s | component: %s | value: %s%s\n", $2, $3, $5, $6, $7,
                        ($4 != "FAIL" ? " | exception " $4 : "")}' "$log"
echo "$n failed rule results ($(grep -c '^FINDING.HIGH' "$log") high, $(grep -c '^FINDING.MEDIUM' "$log") medium, $(grep -c '^FINDING.LOW' "$log") low)"

if [ "$brief" -eq 0 ]; then
   echo
   echo "How to fix (SERT's rule text, written for the APEX builder: apply each change to the matching attribute in the app's"
   echo "source; 'docs' is the path of the Oracle APEX documentation page for the rule):"
   awk -F'\t' '/^RULE\t/ {gsub(/[ \t]+$/, "", $5); printf "\n[%s] %s (%s)\n  docs: %s\n", $2, $3, $4, $5; infix=1; next}
        /^ENDRULE/ {infix=0; next}
        infix {gsub(/[ \t]+$/, ""); if ($0 == "No data found") $0 = "(SERT has no fix text for this rule; see the docs page)"; print "  " $0}' "$log"
fi
exit 1
