#!/usr/bin/env bash
# =============================================================================
# sign-in.sh: sign an agent-browser session in to the Control Tower app
# Usage  : tooling/browser/sign-in.sh [--headed]
#          --headed   show the browser window
# Needs  : agent-browser, and APPLICATION_URL, USER, PASSWORD in .env at the repo root
#          (CT_ENV_FILE=<path> reads another file, e.g. from a git worktree, which has no .env)
# Output : the name of the signed-in session, to pass as --session on every agent-browser command
# Exit   : 0 signed in, 1 sign-in failed, 2 usage or setup error
# Notes  : .env is parsed, never sourced: USER would otherwise collide with the shell's own USER.
#          The password goes to agent-browser on stdin, and the saved auth profile is deleted on exit.
# =============================================================================
set -u

die() { echo "sign-in: $2" >&2; exit "$1"; }

headed=()
case "${1:-}" in
   "")       ;;
   --headed) headed=(--headed) ;;
   *)        die 2 "usage: sign-in.sh [--headed]" ;;
esac

command -v agent-browser >/dev/null 2>&1 || die 2 "agent-browser not found (npm i -g agent-browser && agent-browser install)"
root="$(cd "$(dirname "$0")/../.." && pwd -P)"
env_file="${CT_ENV_FILE:-$root/.env}"
[ -f "$env_file" ] || die 2 "no such file: $env_file"

# value of KEY in the env file: last assignment wins, one pair of surrounding quotes is removed
env_value() {
   local line value="" re="^[[:space:]]*(export[[:space:]]+)?$1[[:space:]]*=(.*)$"
   while IFS= read -r line || [ -n "$line" ]; do
      line="${line%$'\r'}"
      [[ $line =~ $re ]] && value="${BASH_REMATCH[2]}"
   done < "$env_file"
   value="${value#"${value%%[![:space:]]*}"}"
   value="${value%"${value##*[![:space:]]}"}"
   case "$value" in
      \"*\") value="${value#\"}"; value="${value%\"}" ;;
      \'*\') value="${value#\'}"; value="${value%\'}" ;;
   esac
   printf '%s' "$value"
}

url="$(env_value APPLICATION_URL)"
user="$(env_value USER)"
password="$(env_value PASSWORD)"
[ -n "$url" ]      || die 2 "APPLICATION_URL is missing in $env_file"
[ -n "$user" ]     || die 2 "USER is missing in $env_file"
[ -n "$password" ] || die 2 "PASSWORD is missing in $env_file"

cd "$root" || die 2 "cannot enter $root"
session="$(agent-browser session id --scope worktree --prefix ct)" || die 2 "cannot get a session name"
ab() { agent-browser --session "$session" "$@"; }

# a closed session has no cookies, so every run starts on the login page
ab close >/dev/null 2>&1
trap 'ab auth delete "$session" >/dev/null 2>&1' EXIT

printf '%s' "$password" | ab auth save "$session" --url "$url" --username "$user" --password-stdin \
   --username-selector '#P9999_USERNAME' --password-selector '#P9999_PASSWORD' \
   --submit-selector 'button.t-Button--hot' >/dev/null || die 1 "could not save the login profile"
ab ${headed[@]+"${headed[@]}"} auth login "$session" >/dev/null || die 1 "login form not found at APPLICATION_URL"
ab wait --fn "document.readyState === 'complete' && !document.querySelector('#P9999_PASSWORD')" >/dev/null \
   || die 1 "still on the login page: check USER, PASSWORD and the user's role (session $session)"

echo "$session"
