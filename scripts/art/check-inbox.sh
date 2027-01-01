#!/usr/bin/env bash
# Show a desktop notification about files that are new in a Proton Drive folder since the last run.
# It downloads nothing and changes nothing on Proton Drive.
# The files already announced are listed in <local root>/.inbox-seen.

set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: check-inbox.sh REMOTE_PATH LOCAL_ROOT" >&2

  exit 2
fi

stop() {
  echo "stopped: $1" >&2

  exit 1
}

if [ ! -d "$2" ]; then
  stop "the local root $2 is not a folder"
fi

remote="${1%/}"
root="$(CDPATH='' cd -- "$2" && pwd)"
seen_file="$root/.inbox-seen"
shown_names=5
separator=$'\x1f'

# Anyone with the upload link picks these names, so they are cleaned and capped here.
# A hidden character shows as a question mark, so a lookalike name does not read as the real one.
# A slash or its lookalike would read as a folder, so it turns into an underscore.
# A long folder path is cut at its end, which keeps the first folder and the file name in view.
# shellcheck disable=SC2016
clean_entries='
  def clean: gsub("[\\p{C}\\p{Default_Ignorable_Code_Point}\u2800]"; "?") | gsub("\\p{Z}+"; " ")
    | gsub("[/\u2044\u2215\u29f8\uff0f]"; "_")
    | if length > 60 then .[:60] + "..." else . end;
  def within($room): if length > $room then .[:$room - 4] + ".../" else . end;
  .[]
  | ((if .name.ok then .name.value | clean else "" end) | if . == "" then "(unreadable name)" else . end)
    as $name
  | [.type, .uid, .activeRevision.uid // "",
     if .type == "folder" then $path + $name + "/"
     else ($path | within(100 - ($name | length))) + $name end]
  | join("\u001f")'

# The tool fails when two copies of it run at once, so this waits for a pull to finish.
exec 9>"$root/.pull.lock"

if ! flock -w 600 9; then
  stop "a source art pull or another Inbox check has held the lock for 10 minutes"
fi

# The tool's cache can hold decrypted keys, and a kept one can serve old entries.
work="$(mktemp -d)"
unsaved=""
trap 'rm -rf -- "$work"; if [ -n "$unsaved" ]; then rm -f -- "$unsaved"; fi' EXIT
mkdir -m 700 "$work/cache"

list_folder() {
  local status=0

  XDG_CACHE_HOME="$work/cache" proton-drive filesystem list "$1" --json \
    >"$work/listing.json" 2>"$work/errors.txt" 9>&- </dev/null || status=$?
  tr -d '\000-\010\013-\037\177' <"$work/errors.txt" >&2

  if [ "$status" -ne 0 ]; then
    if grep -q "You need to login first" "$work/errors.txt"; then
      stop "Proton Drive is signed out. Sign in again: proton-drive auth login"
    fi

    stop "the listing exited with code $status"
  fi

  jq -e 'type == "array" and all(.[]; (.uid | type) == "string" and (.type | type) == "string")' \
    "$work/listing.json" >/dev/null || stop "the listing cannot be read"
  # Without a revision, a later replacement of the file would go unnoticed.
  jq -e 'all(.[] | select(.type == "file"); .activeRevision.uid | type == "string" and . != "")' \
    "$work/listing.json" >/dev/null || stop "a file in the listing has no readable revision"
  jq -r --arg path "$2" "$clean_entries" "$work/listing.json" >"$work/entries.txt" ||
    stop "the listing cannot be read"
}

current=()
new_names=()
folders=("$remote")
# Each folder's names below the Inbox, as shown to the reader.
paths=("")

# The list of folders grows while this walks it.
for ((index = 0; index < ${#folders[@]}; index++)); do
  list_folder "${folders[index]}" "${paths[index]}"

  while IFS="$separator" read -r type uid revision label; do
    # The tool takes a uid in place of a name, which spares escaping slashes in names.
    if [ "$type" = folder ]; then
      folders+=("$remote/$uid")
      paths+=("$label")

      continue
    fi

    current+=("$uid $revision")

    if ! grep -qxF -- "$uid $revision" "$seen_file" 2>/dev/null; then
      new_names+=("$label")
    fi
  done <"$work/entries.txt"
done

count="${#new_names[@]}"

if [ "$count" -eq 0 ]; then
  echo "no new files"

  exit 0
fi

title="$count new files in the Inbox"

if [ "$count" -eq 1 ]; then
  title="1 new file in the Inbox"
fi

message="$(printf '%s\n' "${new_names[@]:0:shown_names}")"

if [ "$count" -gt "$shown_names" ]; then
  message+=$'\n'"and $((count - shown_names)) more"
fi

# notify-send reads backslash escapes in the body, and the notification reads markup.
escaped="$(printf '%s' "$message" |
  jq -Rrs 'gsub("\\\\"; "\\\\") | gsub("&"; "&amp;") | gsub("<"; "&lt;") | gsub(">"; "&gt;")')"

# A critical notification stays on screen until it is dismissed.
notify-send --urgency=critical --expire-time=0 -- "$title" "$escaped" 9>&- ||
  stop "the notification was not sent, so the next run reports these files again"

printf '%s\n%s\n' "$title" "$message"

unsaved="$(mktemp "$root/.inbox-seen-XXXXXX")"
printf '%s\n' "${current[@]}" >"$unsaved"
mv -f -- "$unsaved" "$seen_file"
unsaved=""
