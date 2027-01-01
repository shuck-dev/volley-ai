#!/usr/bin/env bash
# pull-source-art adds and updates files under Source, saves old versions and deletes nothing local.
# A stub proton-drive copies a made-up folder, so no network or account is touched.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/pull-source-art.sh"
work="$(mktemp -d)"
# /dev/shm stands in for a second disk.
other_disk="$(mktemp -d -p /dev/shm)"
trap 'chmod -R u+w "$work"; rm -rf "$work" "$other_disk"' EXIT
passed=0
failed=0
today="$(date +%F)"

cat >"$work/proton-drive" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$CALLS"

if [[ "$(readlink "/proc/$$/fd/9")" == */.pull.lock ]]; then
  touch "$CALLS.inherited-lock"
fi

if [ -d "$XDG_CACHE_HOME" ] && [ -z "$(ls -A "$XDG_CACHE_HOME")" ]; then
  echo "$(stat -c %a "$XDG_CACHE_HOME") $XDG_CACHE_HOME" >>"$CALLS.caches"
fi

echo made-up >"$XDG_CACHE_HOME/cache-crypto.sqlite"

if [ -n "${STUB_ERROR:-}" ]; then
  echo "$STUB_ERROR" >&2
  exit 1
fi

mkdir -p "$4/$(basename "$3")"
cp -r "$REMOTE/." "$4/$(basename "$3")"
echo "{\"transferredItems\":1,\"skippedItems\":0,\"failedItems\":${FAILED_ITEMS:-0},\"failures\":${FAILURES:-[]}}"
exit "${STUB_STATUS:-0}"
STUB
chmod +x "$work/proton-drive"

# Exported once, so no later line can reach an installed proton-drive.
unset BASH_ENV EXTRA_PATH
export PATH="$work:$PATH"

if [ "$(command -v proton-drive)" != "$work/proton-drive" ]; then
  echo "the stub proton-drive is not first on PATH" >&2

  exit 1
fi

# An rsync that first saves a local file, as an editor would just before the merge.
mkdir "$work/late"
cat >"$work/late/rsync" <<'STUB'
#!/usr/bin/env bash
echo late >"$LATE_FILE"
exec "$REAL_RSYNC" "$@"
STUB
chmod +x "$work/late/rsync"

# An rsync that copies and then reports a partial transfer.
mkdir "$work/partial"
cat >"$work/partial/rsync" <<'STUB'
#!/usr/bin/env bash
"$REAL_RSYNC" "$@"
exit 23
STUB
chmod +x "$work/partial/rsync"

# A stat that puts Source/mounted on another disk, since a test cannot mount one.
mkdir "$work/mount"
cat >"$work/mount/stat" <<'STUB'
#!/usr/bin/env bash
case "${*: -1}" in
  */Source/mounted) echo 0 ;;
  *) exec "$REAL_STAT" "$@" ;;
esac
STUB
chmod +x "$work/mount/stat"
REAL_STAT="$(command -v stat)"
export REAL_STAT
REAL_RSYNC="$(command -v rsync)"
export REAL_RSYNC

start() {
  case_folder="$(mktemp -d "$work/case-XXXXXX")"
  remote="$case_folder/remote"
  root="$case_folder/local root"
  mkdir -p "$remote" "$root"
}

pull() {
  mkdir -p "$case_folder/user-cache"
  output="$(XDG_CACHE_HOME="$case_folder/user-cache" CALLS="$case_folder/calls" REMOTE="$remote" \
    PATH="${EXTRA_PATH:+$EXTRA_PATH:}$PATH" \
    "$script" /shared-with-me/Source "$root" 2>&1)"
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

holds() {
  [ "$(cat "$1" 2>/dev/null)" = "$2" ]
}

gone() {
  [ -n "$1" ] && [ ! -e "$1" ]
}

differ() {
  [ -n "$1" ] && [ -n "$2" ] && [ "$1" != "$2" ]
}

says() {
  [[ "$output" == *"$1"* ]]
}

staging_count() {
  find "$root" -maxdepth 1 -name '.staging-*' | wc -l
}

start
mkdir -p "$remote/Sam poses"
echo first >"$remote/Sam poses/idle (v2) [final].kra"
pull
check "pull succeeds on first run" [ "$code" = 0 ]
check "pull copies file with spaces and brackets" holds "$root/Source/Sam poses/idle (v2) [final].kra" first
check "pull reports added file" says "added: Sam poses/idle (v2) [final].kra"
check "pull removes staging after success" [ "$(staging_count)" = 0 ]
check "pull keeps lock from Proton tool" [ ! -e "$case_folder/calls.inherited-lock" ]
check "pull asks only for download with JSON report" \
  grep -qx "filesystem download /shared-with-me/Source $root/.staging-....../download --json" "$case_folder/calls"

start
echo new >"$remote/art.kra"
pull
pull
STUB_STATUS=1 pull
caches=()
mapfile -t caches <"$case_folder/calls.caches"
first="${caches[0]-}"
second="${caches[1]-}"
failed_run="${caches[2]-}"
check "pull gives each download an empty cache" [ "${#caches[@]}" = 3 ]
check "pull lets only user read download cache" [ "${first%% *}" = 700 ]
check "pull gives two runs different caches" differ "${first#700 }" "${second#700 }"
check "pull removes cache after successful run" gone "${second#700 }"
check "pull removes cache after failed run" gone "${failed_run#700 }"

start
echo one >"$remote/ball [blue].kra"
pull
echo two >"$remote/ball [blue].kra"
pull
check "pull updates changed file" holds "$root/Source/ball [blue].kra" two
check "pull saves old version of changed file" holds "$root/Versions/$today/ball [blue].kra" one
check "pull reports where old version went" says "changed: ball [blue].kra (old version in Versions/$today/ball [blue].kra)"
echo three >"$remote/ball [blue].kra"
pull
check "pull keeps first version after second change on same day" holds "$root/Versions/$today/ball [blue].kra" one
check "pull saves second version beside first" holds "$root/Versions/$today-2/ball [blue].kra" two

start
echo keep >"$remote/gone.kra"
echo stay >"$remote/other.kra"
pull
rm "$remote/gone.kra"
pull
check "pull keeps local file that left remote" holds "$root/Source/gone.kra" keep

start
echo old >"$remote/art.kra"
pull
echo new >"$remote/art.kra"
STUB_STATUS=1 pull
check "pull fails when download exits non-zero" [ "$code" = 1 ]
check "pull leaves Source untouched after failed download" holds "$root/Source/art.kra" old
check "pull keeps staging after failed download" [ "$(staging_count)" = 1 ]
check "pull prints kept staging path" says "staging kept at $root/.staging-"
FAILED_ITEMS=1 pull
check "pull fails when report lists failed item" [ "$code" = 1 ]
check "pull leaves Source untouched when report lists failed item" holds "$root/Source/art.kra" old
FAILURES='[{"name":"art.kra","error":"made up"}]' pull
check "pull fails when report lists failure but counts none" [ "$code" = 1 ]
check "pull leaves Source untouched when report lists failure but counts none" \
  holds "$root/Source/art.kra" old

start
echo old >"$remote/art.kra"
pull
echo new >"$remote/art.kra"
: >"$remote/broken.kra"
pull
check "pull fails when download holds 0-byte file" [ "$code" = 1 ]
check "pull names 0-byte file" says "  broken.kra"
check "pull says to fix 0-byte file on Proton Drive" says "Re-upload or remove each one on Proton Drive"
check "pull leaves Source untouched when download holds 0-byte file" holds "$root/Source/art.kra" old
check "pull adds nothing when download holds 0-byte file" [ ! -e "$root/Source/broken.kra" ]

start
pull
check "pull fails when download holds no files" [ "$code" = 1 ]

start
STUB_ERROR="You need to login first" pull
check "pull fails when signed out" [ "$code" = 1 ]
check "pull says to sign in again when signed out" says "Sign in again: proton-drive auth login"

start
mkdir -p "$remote/poses" "$root/Source"
echo new >"$remote/poses/idle.kra"
echo mine >"$root/Source/poses"
pull
check "pull fails when local file stands where remote has folder" [ "$code" = 1 ]
check "pull keeps local file standing where remote has folder" holds "$root/Source/poses" mine

start
echo new >"$remote/art.kra"
mkdir -p "$root/Source/art.kra"
pull
check "pull fails when local folder stands where remote has file" [ "$code" = 1 ]
check "pull keeps local folder standing where remote has file" [ -d "$root/Source/art.kra" ]

start
mkdir -p "$remote/poses" "$root/Source" "$case_folder/elsewhere"
echo new >"$remote/poses/idle.kra"
ln -s "$case_folder/elsewhere" "$root/Source/poses"
pull
check "pull fails when local folder is link" says "Source/poses is a link on disk"
check "pull keeps linked folder" [ -L "$root/Source/poses" ]
check "pull writes nothing through linked folder" [ -z "$(ls -A "$case_folder/elsewhere")" ]

start
mkdir -p "$root/Source"
echo new >"$remote/art.kra"
echo mine >"$case_folder/elsewhere.kra"
ln -s "$case_folder/elsewhere.kra" "$root/Source/art.kra"
pull
check "pull fails when local file is link" says "Source/art.kra is a link on disk"
check "pull keeps linked file" [ -L "$root/Source/art.kra" ]

start
echo new >"$remote/art.kra"
exec 8>"$root/.pull.lock"
flock -n 8
pull
exec 8>&-
check "pull fails when another run holds lock" says "a source art pull or an Inbox check is already running"
check "pull downloads nothing when another run holds lock" [ ! -e "$case_folder/calls" ]

start
echo old >"$remote/art.kra"
pull
check "pull makes no Versions folder when nothing is replaced" [ -z "$(ls -A "$root/Versions")" ]
inode="$(stat -c %i "$root/Source/art.kra")"
echo new >"$remote/art.kra"
pull
check "pull moves replaced file into Versions without copying it" \
  [ "$(stat -c %i "$root/Versions/$today/art.kra")" = "$inode" ]

start
echo old >"$remote/art.kra"
pull
echo new >"$remote/art.kra"
LATE_FILE="$root/Source/art.kra" EXTRA_PATH="$work/late" pull
check "pull keeps file saved just before merge" holds "$root/Versions/$today/art.kra" late
check "pull still updates file saved just before merge" holds "$root/Source/art.kra" new

start
odd_name=$'-lead [x]\nline.kra'
echo old >"$remote/$odd_name"
pull
echo new >"$remote/$odd_name"
pull
check "pull saves old version of name with newline and leading dash" \
  holds "$root/Versions/$today/$odd_name" old
check "pull reports name with newline on one line" says 'changed: -lead [x]\#012line.kra (old'

start
echo old >"$remote/art.kra"
pull
echo new >"$remote/art.kra"
echo extra >"$remote/extra.kra"
EXTRA_PATH="$work/partial" pull
check "pull fails when merge fails partway" [ "$code" = 1 ]
check "pull lists added file when merge fails partway" says "added: extra.kra"
check "pull lists changed file when merge fails partway" says "changed: art.kra (old version in"
check "pull names Versions folder when merge fails partway" says "replaced files are saved in Versions/$today"
check "pull keeps staging when merge fails partway" [ "$(staging_count)" = 1 ]
check "pull keeps old version when merge fails partway" holds "$root/Versions/$today/art.kra" old

start
echo old >"$remote/art.kra"
pull
echo new >"$remote/art.kra"
chmod a-w "$root/Versions"
pull
chmod u+w "$root/Versions"
check "pull fails when Versions cannot be written" [ "$code" != 0 ]
check "pull warns listed files may be unchanged when merge fails" \
  says "the merge stopped early, so some of the files listed may not have been added or replaced"
check "pull keeps Source file when Versions cannot be written" holds "$root/Source/art.kra" old

start
echo new >"$remote/art.kra"
ln -s "$other_disk" "$root/Versions"
pull
check "pull fails when Versions is on another disk" says "Source and Versions are on different disks"
check "pull downloads nothing when Versions is on another disk" [ ! -e "$case_folder/calls" ]

start
mkdir -p "$remote/mounted" "$root/Source/mounted"
echo new >"$remote/mounted/art.kra"
EXTRA_PATH="$work/mount" pull
check "pull fails when folder inside Source is on another disk" \
  says "Source/mounted is on a different disk from Source"
check "pull writes nothing when folder inside Source is on another disk" \
  [ -z "$(ls -A "$root/Source/mounted")" ]

start
rmdir "$root"
pull
check "pull fails when local root is missing" says "stopped: the local root $root is not a folder"
check "pull makes nothing when local root is missing" [ ! -e "$root" ]

echo "passed=$passed failed=$failed"
[ "$failed" = 0 ]
