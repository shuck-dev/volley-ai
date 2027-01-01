#!/usr/bin/env bash
# Copy a Proton Drive folder into <local root>/Source.
# It deletes nothing but its own staging folder.
# A replaced file is kept under <local root>/Versions.
# The download lands in a staging folder that stays on disk after a failure.

set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: pull-source-art.sh REMOTE_PATH LOCAL_ROOT" >&2

  exit 2
fi

stop() {
  echo "stopped: $1" >&2

  exit 1
}

# A mistyped root would otherwise start a second copy somewhere else.
if [ ! -d "$2" ]; then
  stop "the local root $2 is not a folder"
fi

remote="$1"
mkdir -p -- "$2/Source" "$2/Versions"
root="$(CDPATH='' cd -- "$2" && pwd)"
source_folder="$root/Source"
added=()
changed=()

# Proton's tool fails when two copies of it run at once.
exec 9>"$root/.pull.lock"

if ! flock -n 9; then
  stop "a source art pull or an Inbox check is already running"
fi

source_disk="$(stat -Lc %d -- "$source_folder")"

# Across two disks rsync would copy the old file, and an interruption could cut that copy short.
if [ "$source_disk" != "$(stat -Lc %d -- "$root/Versions")" ]; then
  stop "Source and Versions are on different disks"
fi

# The tool's cache can hold decrypted keys, so it is removed however the run ends.
cache="$(mktemp -d)"
staging=""
trap 'rm -rf -- "$cache"; if [ -d "$staging" ]; then echo "staging kept at $staging" >&2; fi' EXIT
staging="$(mktemp -d "$root/.staging-XXXXXX")"

status=0
# A kept cache can serve a changed file's old revision, so each download starts with an empty one.
# The tool gets no lock to hold and no input to wait on.
XDG_CACHE_HOME="$cache" proton-drive filesystem download "$remote" "$staging/download" --json \
  >"$staging/report.json" 2>"$staging/errors.txt" 9>&- </dev/null || status=$?
cat "$staging/errors.txt" >&2

if grep -q "You need to login first" "$staging/errors.txt" "$staging/report.json"; then
  stop "Proton Drive is signed out. Sign in again: proton-drive auth login"
fi

if [ "$status" -ne 0 ]; then
  cat "$staging/report.json" >&2
  stop "the download exited with code $status"
fi

if ! jq -e '.failedItems == 0 and .failures == []' "$staging/report.json" >/dev/null; then
  cat "$staging/report.json" >&2
  stop "the download report lists a failed item or cannot be read"
fi

# The tool makes a folder named after the remote one inside the folder it is given.
download="$staging/download/$(basename -- "$remote")"

if [ ! -d "$download" ] || [ -z "$(find "$download" -type f -print -quit)" ]; then
  stop "the download holds no files in $download"
fi

# The tool can report success for a file it left empty, github.com/ProtonDriveApps/sdk/issues/95.
empty_files="$(find "$download" -type f -empty -printf '  %P\n')"

if [ -n "$empty_files" ]; then
  printf 'empty files:\n%s\n' "$empty_files" >&2
  stop "the download holds the empty files above. Re-upload or remove each one on Proton Drive"
fi

# rsync would remove a local file or link that is in the way of a folder, so any mismatch stops here.
while IFS= read -r -d '' path; do
  local_path="$source_folder/$path"

  if [ -L "$local_path" ]; then
    stop "Source/$path is a link on disk"
  elif [ -e "$local_path" ] && { { [ -d "$local_path" ] && [ ! -d "$download/$path" ]; } ||
    { [ ! -d "$local_path" ] && [ -d "$download/$path" ]; }; }; then
    stop "Source/$path is a file on one side and a folder on the other"
  elif [ -d "$local_path" ] && [ "$(stat -c %d -- "$local_path")" != "$source_disk" ]; then
    stop "Source/$path is on a different disk from Source"
  fi
done < <(find "$download" -mindepth 1 -printf '%P\0')

# Each run that replaces a file gets its own folder, <date> and then <date>-2 and so on.
today="$(date +%F)"
versions="Versions/$today"
count=1

while [ -e "$root/$versions" ]; do
  count=$((count + 1))
  versions="Versions/$today-$count"
done

# rsync moves each file it replaces into that folder, so a save made during this run is kept too.
status=0
rsync -rc -8 --backup --backup-dir="$root/$versions" --out-format='%i %n' -- \
  "$download/" "$source_folder/" >"$staging/merge.txt" || status=$?

# rsync escapes a newline in a name, so each file stays on one line.
while IFS= read -r line; do
  change="${line%% *}"
  path="${line#* }"

  case "$change" in
    ">f+++++++++") added+=("$path") ;;
    ">f"*) changed+=("$path (old version in $versions/$path)") ;;
  esac
done <"$staging/merge.txt"

# rsync lists a file before it finishes it, so a failed merge can list one that never changed.
if [ "$status" -ne 0 ]; then
  echo "the merge stopped early, so some of the files listed may not have been added or replaced" >&2
fi

# These print after a failed merge too, since the next run will not list these files again.
for path in "${added[@]}"; do
  echo "added: $path"
done

for line in "${changed[@]}"; do
  echo "changed: $line"
done

if [ "$status" -ne 0 ]; then
  if [ -d "$root/$versions" ]; then
    echo "replaced files are saved in $versions" >&2
  fi

  stop "the merge into Source failed with code $status"
fi

skipped="$(jq -r '.skippedItems' "$staging/report.json")"
rm -rf -- "$staging"

echo "done: ${#added[@]} added, ${#changed[@]} changed, $skipped skipped by Proton Drive"
