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

if [[ "$(readlink "/proc/$$/fd/9")" == */.pull.lock ]]; then
  echo proton-drive >>"$CASE/inherited-lock"
fi

if [ -d "$XDG_CACHE_HOME" ] && [ -z "$(ls -A "$XDG_CACHE_HOME")" ]; then
  echo "$(stat -c %a "$XDG_CACHE_HOME") $XDG_CACHE_HOME" >>"$CASE/caches"
fi

echo made-up >"$XDG_CACHE_HOME/cache-crypto.sqlite"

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

if [[ "$(readlink "/proc/$$/fd/9")" == */.pull.lock ]]; then
  echo notify-send >>"$CASE/inherited-lock"
fi

exit "${NOTIFY_STATUS:-0}"
STUB
chmod +x "$work/proton-drive" "$work/notify-send"

# A mktemp whose seen list file refuses every write, as a full disk would.
mkdir "$work/full"
cat >"$work/full/mktemp" <<'STUB'
#!/usr/bin/env bash
case "$*" in
  *.inbox-seen-*)
    ln -s /dev/full "${1%XXXXXX}full"
    echo "${1%XXXXXX}full"
    ;;
  *) exec "$REAL_MKTEMP" "$@" ;;
esac
STUB
chmod +x "$work/full/mktemp"
REAL_MKTEMP="$(command -v mktemp)"
export REAL_MKTEMP

# Exported once, so no later line can reach an installed tool or the desktop.
unset BASH_ENV EXTRA_PATH DBUS_SESSION_BUS_ADDRESS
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
  jq -nc --arg uid "$1" --arg name "${2:-$1}" '{uid: $uid, type: "folder", name: {ok: true, value: $name}}'
}

listing() {
  local name="$1"
  shift

  printf '%s\n' "$@" | jq -s . >"$case_folder/remote/$name.json"
}

run_check() {
  rm -f "$case_folder/notified"
  mkdir -p "$case_folder/user-cache"
  output="$(XDG_CACHE_HOME="$case_folder/user-cache" CASE="$case_folder" \
    PATH="${EXTRA_PATH:+$EXTRA_PATH:}$PATH" "$script" /shared-with-me/Inbox "$root" 2>&1)"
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

gone() {
  [ -n "$1" ] && [ ! -e "$1" ]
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
  # A broken script can leave a link to /dev/full here, which never stops reading.
  if [ -f "$root/.inbox-seen" ]; then
    cat "$root/.inbox-seen"
  fi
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
cache="$(head -n 1 "$case_folder/caches" 2>/dev/null)"
check "check gives tool empty cache only user can read" [ "${cache%% *}" = 700 ]
check "check removes cache" gone "${cache#700 }"
check "check keeps lock from both tools" [ ! -e "$case_folder/inherited-lock" ]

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
check "check replaces seen list with current files" [ "$(seen)" = $'one r2\ntwo r1\nthree r1' ]

start
listing Inbox "$(folder artist 'Artist One')"
listing artist "$(file one r1 'idle.kra')" "$(folder poses 'Poses')"
listing poses "$(file two r1 'nested.kra')"
run_check
check "check names folder of file in subfolder" notified "Artist One/idle.kra"
check "check names whole path of deeper file" notified "Artist One/Poses/nested.kra"
check "check prints path" says "Artist One/Poses/nested.kra"
check "check lists subfolder by uid" grep -qx "filesystem list /shared-with-me/Inbox/poses --json" "$case_folder/calls"

start
listing Inbox "$(folder hostile $'<b>&/\n\e[31m\u202e \\074')"
listing hostile "$(file one r1 'idle.kra')"
run_check
check "check strips and escapes hostile folder name" notified '&lt;b&gt;&amp;_??[31m? \\074/idle.kra'

# Each row is a folder name as JSON, then the way it shows.
lookalike_names=(
  'with lookalike slashes|a\u2044b\u2215c\u29f8d\uff0fe|a_b_c_d_e'
  'with unusual spaces|Artist\u00a0\u3000\u2028 One|Artist One'
  'with zero width space|Art\u200bist|Art?ist'
  'with blank letters|Art\u3164is\u2800t|Art?is?t'
)

for row in "${lookalike_names[@]}"; do
  IFS='|' read -r kind written shown <<<"$row"
  start
  listing Inbox '{"uid":"artist","type":"folder","name":{"ok":true,"value":"'"$written"'"}}'
  listing artist "$(file one r1 'idle.kra')"
  run_check
  check "check shows folder name $kind apart from real one" notified "$shown/idle.kra"
done

start
long_y="$(printf 'y%.0s' {1..200})"
long_z="$(printf 'z%.0s' {1..200})"
listing Inbox "$(folder artist "$long_y")"
listing artist "$(folder poses "$long_z")"
listing poses "$(file one r1 'final.kra')"
run_check
check "check cuts long folder path and keeps file name" \
  notified "${long_y:0:60}.../${long_z:0:23}.../final.kra"

start
# The payload holds no slash, since a slash in a name turns into an underscore.
export RAN_FILE="$case_folder/ran"
hostile=$'-n <b>&amp; $(touch "$RAN_FILE")\n\t\e[31m\u202e \\074i\\076.kra'
listing Inbox "$(file one r1 "$hostile")" "$(file two r1 "$(printf 'x%.0s' {1..200})")" \
  '{"uid":"three","type":"file","name":{"ok":false},"activeRevision":{"uid":"r1"}}'
run_check
check "check succeeds with hostile name" [ "$code" = 0 ]
# shellcheck disable=SC2016
check "check strips controls and escapes markup and backslashes" \
  notified '-n &lt;b&gt;&amp;amp; $(touch "$RAN_FILE")???[31m? \\074i\\076.kra'
check "check never runs name" [ ! -e "$RAN_FILE" ]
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
run_check
check "check notifies again after failed notification" notified "idle.kra"

before="$(seen)"
listing Inbox "$(file two r1 'run.kra')"
EXTRA_PATH="$work/full" run_check
check "check fails when seen list cannot be written" [ "$code" != 0 ]
check "check keeps old seen list when write fails" [ "$(seen)" = "$before" ]
check "check leaves no temporary list when write fails" [ -z "$(find "$root" -name '.inbox-seen-*')" ]

# Each row lacks one thing the check needs from an item.
unreadable_items=(
  'file without revision|{"uid":"one","type":"file","name":{"ok":true,"value":"a"}}'
  'file with empty revision|{"uid":"one","type":"file","name":{"ok":true,"value":"a"},"activeRevision":{"uid":""}}'
  'file with numeric revision|{"uid":"one","type":"file","name":{"ok":true,"value":"a"},"activeRevision":{"uid":7}}'
  'item without uid|{"type":"file","name":{"ok":true,"value":"a"},"activeRevision":{"uid":"r1"}}'
  'item without type|{"uid":"one","name":{"ok":true,"value":"a"},"activeRevision":{"uid":"r1"}}'
)

for row in "${unreadable_items[@]}"; do
  start
  listing Inbox "${row#*|}"
  run_check
  check "check fails on ${row%%|*}" [ "$code" = 1 ]
  check "check sends no notification on ${row%%|*}" silent
done

start
listing Inbox "$(file one r1 'idle.kra')"
run_check
before="$(seen)"
listing Inbox "$(file two r1 'run.kra')" "$(folder artist 'Artist One')"
listing artist '{"uid":"three","type":"file","name":{"ok":true,"value":"jump.kra"}}'
run_check
check "check names file without revision by path" says \
  "stopped: Artist One/jump.kra has no readable revision. Remove or re-upload it on Proton Drive"
check "check sends no notification beside file without revision" silent
check "check keeps seen list beside file without revision" [ "$(seen)" = "$before" ]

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
