#!/usr/bin/env bash
# pull-source-art adds and updates files under Source, saves old versions and deletes nothing local.
# A stub proton-drive copies a made-up folder, so no network or account is touched.
set -uo pipefail

script="$(cd "$(dirname "$0")/.." && pwd)/pull-source-art.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
passed=0
failed=0
today="$(date +%F)"

cat >"$work/proton-drive" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$CALLS"

if [ -n "${STUB_ERROR:-}" ]; then
  echo "$STUB_ERROR" >&2
  exit 1
fi

mkdir -p "$4/$(basename "$3")"
cp -r "$REMOTE/." "$4/$(basename "$3")"
echo "{\"transferredItems\":1,\"skippedItems\":0,\"failedItems\":${FAILED_ITEMS:-0},\"failures\":[]}"
exit "${STUB_STATUS:-0}"
STUB
chmod +x "$work/proton-drive"

start() {
  case_folder="$(mktemp -d "$work/case-XXXXXX")"
  remote="$case_folder/remote"
  root="$case_folder/local root"
  mkdir -p "$remote" "$root"
}

pull() {
  output="$(CALLS="$case_folder/calls" REMOTE="$remote" PATH="$work:$PATH" \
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
check "pull asks only for download with JSON report" \
  grep -qx "filesystem download /shared-with-me/Source $root/.staging-....../download --json" "$case_folder/calls"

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
exec 8>"$root/.pull.lock"
flock -n 8
pull
exec 8>&-
check "pull fails when another run holds lock" says "another pull is already running"
check "pull downloads nothing when another run holds lock" [ ! -e "$case_folder/calls" ]

start
rmdir "$root"
pull
check "pull fails when local root is missing" says "stopped: the local root $root is not a folder"
check "pull makes nothing when local root is missing" [ ! -e "$root" ]

echo "passed=$passed failed=$failed"
[ "$failed" = 0 ]
