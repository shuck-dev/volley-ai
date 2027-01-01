#!/usr/bin/env bash
# Copy a Proton Drive folder into <local root>/Source, only ever adding to what is on disk.
# A file that changed is first saved under <local root>/Versions/<date>.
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
  stop "another pull is already running"
fi

staging="$(mktemp -d "$root/.staging-XXXXXX")"
trap 'if [ -d "$staging" ]; then echo "staging kept at $staging" >&2; fi' EXIT

status=0
# The tool gets no lock to hold and no input to wait on.
proton-drive filesystem download "$remote" "$staging/download" --json \
  >"$staging/report.json" 2>"$staging/errors.txt" 9>&- </dev/null || status=$?
cat "$staging/errors.txt" >&2

if grep -q "You need to login first" "$staging/errors.txt" "$staging/report.json"; then
  stop "Proton Drive is signed out. Josh has to sign in again: proton-drive auth login"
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
  fi
done < <(find "$download" -mindepth 1 -printf '%P\0')

# A later change on the same day goes to <date>-2, <date>-3 and so on.
save_old_version() {
  local path="$1" today folder count=1
  today="$(date +%F)"
  folder="Versions/$today"

  while [ -e "$root/$folder/$path" ]; do
    count=$((count + 1))
    folder="Versions/$today-$count"
  done

  mkdir -p -- "$(dirname -- "$root/$folder/$path")"
  cp -p -- "$source_folder/$path" "$root/$folder/$path"
  changed+=("$path (old version in $folder/$path)")
}

while IFS= read -r -d '' path; do
  if [ ! -e "$source_folder/$path" ]; then
    added+=("$path")
  elif ! cmp -s -- "$download/$path" "$source_folder/$path"; then
    save_old_version "$path"
  fi
done < <(find "$download" -type f -printf '%P\0')

rsync -rc -- "$download/" "$source_folder/" || stop "the merge into Source failed"

skipped="$(jq -r '.skippedItems' "$staging/report.json")"
rm -rf -- "$staging"

for path in "${added[@]}"; do
  echo "added: $path"
done

for line in "${changed[@]}"; do
  echo "changed: $line"
done

echo "done: ${#added[@]} added, ${#changed[@]} changed, $skipped skipped by Proton Drive"
