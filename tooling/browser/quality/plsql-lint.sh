#!/usr/bin/env bash
# =============================================================================
# plsql-lint.sh: Trivadis PL/SQL & SQL Coding Guidelines via SQLcl CODESCAN
# Usage  : plsql-lint.sh [--repo <dir>] [--settings <file>] [--raw-paths] [files...]
#          --repo <dir>       the repo the files belong to (default: the git repo of
#                             the current directory). Paths are shown relative to it.
#          --settings <file>  CODESCAN settings (default: codescan.json next to this script)
#          --raw-paths        print the paths as given, not relative to the repo
#          no files           every SQL/PL/SQL source tracked in the repo
# Output : file:line:col RULE-ID message   (line and col are 1-based)
# Exit   : 0 clean, 1 findings, 2 tool error
# Rules  : https://trivadis.github.io/plsql-and-sql-coding-guidelines/
#          No rule is excluded: tooling/browser/quality/codescan.json has an empty ignore list. To accept a finding, add
#          {"ruleNo":"G-1050","reason":"why it does not apply here"} to it.
# Notes  : APEXlang (.apx) files go to CODESCAN as they are: it reads the sql/plsql blocks inside them, applies the
#          Trivadis rules and reports the line in the .apx file. Its own APEX-nnn rules (security defaults, error
#          handling function, ...) are reported too. They describe a whole application and have no real line, so run
#          without file arguments (or pass every file of the app) for them to be reliable.
#          SQLcl CODESCAN facts this script works around (SQLcl 26.3):
#          - it needs no database connection (it runs under /nolog)
#          - needs a terminal: TERM=dumb lets it run from hooks and CI
#          - -settings is resolved relative to the scanned directory, so the files
#            and the settings are copied into one temp dir and scanned together
#            (files keep their path relative to the repo, which the APEX-nnn rules need)
#          - reported line/col are 0-based
#          - "sql" exits 0 even on errors: a missing/invalid JSON report is a tool error
#          - with no findings the report file is empty (not "[]")
#          - it reports some syntax errors, under the rule name ERR (for example a bare APEX statement outside
#            begin ... end;). Treat ERR as a finding: the standards say APEX PL/SQL starts with begin or declare
# =============================================================================
set -u

sql_exts='sql pks pkb pkh pls plb pck tps tpb prc fnc trg vw apx'
codescan_exts='sql pks pkb pkh pls plb pck tps tpb apx'   # what CODESCAN itself picks up

repo=""; settings=""; raw_paths=0
while [ $# -gt 0 ]; do
   case "$1" in
      --repo)       repo="${2:-}"; shift 2 ;;
      --settings)   settings="${2:-}"; shift 2 ;;
      --raw-paths)  raw_paths=1; shift ;;
      --)           shift; break ;;
      -*)           echo "plsql-lint: unknown option: $1" >&2; exit 2 ;;
      *)            break ;;
   esac
done

command -v sql >/dev/null 2>&1 || { echo "plsql-lint: SQLcl 'sql' not found on PATH" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "plsql-lint: python3 not found" >&2; exit 2; }

if [ -z "$repo" ]; then repo="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "plsql-lint: not in a git repo; pass --repo" >&2; exit 2; }; fi
repo="$(cd "$repo" 2>/dev/null && pwd -P)" || { echo "plsql-lint: no such repo directory" >&2; exit 2; }
[ -n "$settings" ] || settings="$(cd "$(dirname "$0")" && pwd -P)/codescan.json"
[ -f "$settings" ] || { echo "plsql-lint: no such settings file: $settings" >&2; exit 2; }

is_sql() {
   local ext="${1##*.}"; ext="$(printf '%s' "$ext" | tr 'A-Z' 'a-z')"
   case " $sql_exts " in *" $ext "*) return 0;; esac; return 1
}

files=()
if [ $# -eq 0 ]; then
   while IFS= read -r f; do is_sql "$f" && files+=("$repo/$f"); done \
      < <(cd "$repo" && git ls-files --cached --others --exclude-standard)
else
   for f in "$@"; do
      [ -f "$f" ] || { echo "plsql-lint: no such file: $f" >&2; exit 2; }
      is_sql "$f" && files+=("$f")
   done
fi
[ ${#files[@]} -eq 0 ] && exit 0

tmp="$(mktemp -d "${TMPDIR:-/tmp}/plsql-lint.XXXXXX")"; tmp="$(cd "$tmp" && pwd -P)"
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/src"
cp "$settings" "$tmp/src/codescan.json"
: > "$tmp/map.tsv"
i=0
for f in "${files[@]}"; do
   i=$((i + 1))
   base="$(basename "$f")"; ext="${base##*.}"; ext="$(printf '%s' "$ext" | tr 'A-Z' 'a-z')"
   abs="$(cd "$(dirname "$f")" && pwd -P)/$base"
   # keep the repo layout in the copy; a file outside the repo gets its own folder
   case "$abs" in "$repo"/*) copy="${abs#"$repo"/}";; *) copy="outside$i/$base";; esac
   case " $codescan_exts " in *" $ext "*) ;; *) copy="$copy.sql";; esac
   mkdir -p "$tmp/src/$(dirname "$copy")"
   cp "$f" "$tmp/src/$copy"
   if [ "$raw_paths" -eq 1 ]; then shown="$f"
   else shown="${abs#"$repo"/}"
   fi
   printf '%s\t%s\n' "$copy" "$shown" >> "$tmp/map.tsv"
done

printf 'codescan -path %s/src -settings codescan.json -format json -output %s/report.json\nexit\n' "$tmp" "$tmp" > "$tmp/run.sql"
( cd "$tmp" && TERM=dumb sql -S -noupdates /nolog @run.sql < /dev/null > "$tmp/sqlcl.log" 2>&1 )

python3 - "$tmp" <<'PY'
import json, os, sys
tmp = sys.argv[1]
report = os.path.join(tmp, "report.json")
if not os.path.isfile(report):
    log = open(os.path.join(tmp, "sqlcl.log"), errors="replace").read().strip()
    sys.stderr.write("plsql-lint: CODESCAN produced no report:\n" + log + "\n")
    sys.exit(2)
# no findings: CODESCAN writes an empty report, and its log says "0 total distinct warnings"
if os.path.getsize(report) == 0:
    log = open(os.path.join(tmp, "sqlcl.log"), errors="replace").read()
    if " 0 total distinct warnings" in log:
        sys.exit(0)
    sys.stderr.write("plsql-lint: CODESCAN wrote an empty report:\n" + log.strip() + "\n")
    sys.exit(2)
try:
    data = json.load(open(report))
except ValueError as e:
    sys.stderr.write("plsql-lint: CODESCAN report is not valid JSON: %s\n" % e)
    sys.exit(2)
shown = dict(l.rstrip("\n").split("\t", 1) for l in open(os.path.join(tmp, "map.tsv")))
out = []
for entry in data:
    name = os.path.realpath(os.path.join(tmp, "src", entry["file"]))
    rel = os.path.relpath(name, os.path.join(tmp, "src"))
    path = shown.get(rel, rel)
    for i in entry.get("issues", []):
        out.append((path, int(i["line"]) + 1, int(i["col"]) + 1, i["ruleNo"], i["msg"]))
out.sort(key=lambda t: (t[0], t[1], t[2], t[3]))
for t in out:
    print("%s:%d:%d %s %s" % t)
sys.exit(1 if out else 0)
PY
