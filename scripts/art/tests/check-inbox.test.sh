#!/usr/bin/env bash
# check-inbox notifies about files new since the last notification, and only after a whole listing.
# Stubs stand in for proton-drive and notify-send, so no account or desktop is touched.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/check-inbox.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
passed=0
failed=0

# Each listing is a made-up file named after the last part of the remote path.
cat >"$work/proton-drive" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$CASE/calls"
echo "$XDG_CACHE_HOME" >>"$CASE/caches"

if [ -n "${STUB_ERROR:-}" ]; then
  echo "$STUB_ERROR" >&2
  exit 1
fi

if [ "${3##*/}" = "${FAIL_ON:-}" ]; then
  echo '['
  echo "made-up failure" >&2
  exit 1
fi

cat "$CASE/remote/${3##*/}.json"
STUB

cat >"$work/notify-send" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" >>"$CASE/notified"
exit "${NOTIFY_STATUS:-0}"
STUB
chmod +x "$work/proton-drive" "$work/notify-send"

# Exported once, so no later line can reach an installed tool or the desktop.
unset BASH_ENV DBUS_SESSION_BUS_ADDRESS
export PATH="$work:$PATH"

for tool in proton-drive notify-send; do
  if [ "$(command -v "$tool")" != "$work/$tool" ]; then
    echo "the stub $tool is not first on PATH" >&2

    exit 1
  fi
done

start() {
  case_folder="$(mktemp -d "$work/case-XXXXXX")"
  root="$case_folder/local root"
  mkdir -p "$case_folder/remote" "$root"
}

file() {
  jq -nc --arg uid "$1" --arg revision "$2" --arg name "$3" \
    '{uid: $uid, type: "file", name: {ok: true, value: $name}, activeRevision: {uid: $revision}}'
}

folder() {
  jq -nc --arg uid "$1" '{uid: $uid, type: "folder", name: {ok: true, value: "made up/folder"}}'
}

listing() {
  local name="$1"
  shift

  printf '%s\n' "$@" | jq -s . >"$case_folder/remote/$name.json"
}

run_check() {
  rm -f "$case_folder/notified"
  output="$(CASE="$case_folder" "$script" /shared-with-me/Inbox "$root" 2>&1)"
  code=$?
}

check() {
  local label="$1"
  shift

  if "$@"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAIL ($label): code=$code"
    echo "$output"
  fi
}

says() {
  [[ "$output" == *"$1"* ]]
}

notified() {
  grep -qxF -- "$1" "$case_folder/notified" 2>/dev/null
}

silent() {
  [ ! -e "$case_folder/notified" ]
}

seen() {
  cat "$root/.inbox-seen" 2>/dev/null
}

start
listing Inbox "$(file one r1 'idle.kra')" "$(file two r1 'run.kra')"
run_check
check "check succeeds on first run" [ "$code" = 0 ]
check "check notifies count on first run" notified "2 new files in the Inbox"
check "check notifies name on first run" notified "run.kra"
check "check keeps notification until dismissed" notified "--urgency=critical"
check "check prints names" says "idle.kra"
check "check only lists" [ "$(cat "$case_folder/calls")" = "filesystem list /shared-with-me/Inbox --json" ]
check "check removes cache" [ ! -e "$(head -n 1 "$case_folder/caches")" ]

run_check
check "check succeeds when nothing is new" [ "$code" = 0 ]
check "check sends no notification when nothing is new" silent
check "check says nothing is new" [ "$output" = "no new files" ]

listing Inbox "$(file one r1 'idle.kra')" "$(file two r1 'run.kra')" "$(file three r1 'jump.kra')"
run_check
check "check notifies only new file" notified "1 new file in the Inbox"
check "check leaves announced file out" [ "$(grep -c 'idle.kra' "$case_folder/notified")" = 0 ]

listing Inbox "$(file one r2 'idle.kra')" "$(file two r1 'run.kra')" "$(file three r1 'jump.kra')"
run_check
check "check counts replaced file as new" notified "idle.kra"

start
listing Inbox "$(folder deeper)"
listing deeper "$(folder deepest)"
listing deepest "$(file one r1 'nested.kra')"
run_check
check "check notifies file in subfolder" notified "nested.kra"
check "check lists subfolder by uid" grep -qx "filesystem list /shared-with-me/Inbox/deepest --json" "$case_folder/calls"

start
hostile=$'-n <b>&amp; $(touch "$CASE/ran")\n\t\e[31m\u202e \\074i\\076.kra'
listing Inbox "$(file one r1 "$hostile")" "$(file two r1 "$(printf 'x%.0s' {1..200})")" \
  '{"uid":"three","type":"file","name":{"ok":false,"error":{"name":"made up"}}}'
run_check
check "check succeeds with hostile name" [ "$code" = 0 ]
# shellcheck disable=SC2016
check "check strips controls and escapes markup and backslashes" \
  notified '-n &lt;b&gt;&amp;amp; $(touch "$CASE/ran")[31m \\074i\\076.kra'
check "check never runs name" [ ! -e "$case_folder/ran" ]
check "check ends options before name" notified "--"
check "check caps long name" notified "$(printf 'x%.0s' {1..60})..."
check "check names undecryptable file" notified "(unreadable name)"

start
listing Inbox "$(file 1 r a)" "$(file 2 r b)" "$(file 3 r c)" "$(file 4 r d)" "$(file 5 r e)" \
  "$(file 6 r f)" "$(file 7 r g)"
run_check
check "check shows fifth name" notified "e"
check "check leaves sixth name out" [ "$(grep -cx 'f' "$case_folder/notified")" = 0 ]
check "check counts names left out" notified "and 2 more"

start
listing Inbox "$(file one r1 'idle.kra')"
run_check
before="$(seen)"
listing Inbox "$(file two r1 'run.kra')" "$(folder deeper)"
listing deeper "$(file three r1 'jump.kra')"
FAIL_ON=deeper run_check
check "check fails when listing fails partway" [ "$code" = 1 ]
check "check sends no notification when listing fails partway" silent
check "check keeps seen list when listing fails partway" [ "$(seen)" = "$before" ]
echo '[{"uid":' >"$case_folder/remote/deeper.json"
run_check
check "check fails when listing is cut off" [ "$code" = 1 ]
check "check sends no notification when listing is cut off" silent
: >"$case_folder/remote/deeper.json"
run_check
check "check fails when listing is blank" [ "$code" = 1 ]

start
listing Inbox
run_check
check "check succeeds on empty Inbox" [ "$code" = 0 ]
check "check sends no notification on empty Inbox" silent

start
listing Inbox "$(file one r1 'idle.kra')"
NOTIFY_STATUS=1 run_check
check "check fails when notification fails" [ "$code" = 1 ]
check "check saves no seen list when notification fails" [ ! -e "$root/.inbox-seen" ]
check "check leaves no temporary list" [ -z "$(find "$root" -name '.inbox-seen-*')" ]
run_check
check "check notifies again after failed notification" notified "idle.kra"

start
STUB_ERROR="You need to login first" run_check
check "check fails when signed out" [ "$code" = 1 ]
check "check says to sign in again when signed out" says "Sign in again: proton-drive auth login"
check "check sends no notification when signed out" silent

start
listing Inbox "$(file one r1 'idle.kra')"
exec 8>"$root/.pull.lock"
flock -n 8
(
  sleep 1
  touch "$case_folder/released"
) &
exec 8>&-
run_check
check "check waits for pull to release lock" [ -e "$case_folder/released" ]
check "check notifies after waiting" notified "idle.kra"

echo "passed=$passed failed=$failed"
[ "$failed" = 0 ]
