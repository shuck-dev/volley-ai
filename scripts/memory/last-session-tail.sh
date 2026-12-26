#!/usr/bin/env bash
# Print the end of the previous Claude Code session's transcript for the boot.
# A session can end with no handoff, so its last turns and background agents show what was promised, cut off or left open.
#
# It takes an optional TRANSCRIPT.jsonl argument.
# With none, the previous session is the newest transcript that ends before this session's first entry.
# This session is $CLAUDE_CODE_SESSION_ID, or the newest transcript when that is unset.

set -uo pipefail

dir="${VOLLEY_TRANSCRIPT_DIR:-/home/josh/.claude/projects/-home-josh-gamedev-volley}"

if [ "$#" -gt 0 ]; then
  file="$1"
else
  current="$dir/${CLAUDE_CODE_SESSION_ID:-}.jsonl"
  # Transcript names are session ids, so plain ls handles them.
  # shellcheck disable=SC2012
  [ -f "$current" ] || current="$(ls -t "$dir"/*.jsonl 2>/dev/null | head -1)"
  started="$(jq -r 'select(.timestamp) | .timestamp' "$current" 2>/dev/null | head -1)"
  start_epoch="$(date -d "$started" +%s 2>/dev/null || date +%s)"
  file=""

  # A transcript's last entry dates its end. Its mtime can trail a /clear by seconds.
  while read -r candidate; do
    [ "$candidate" = "$current" ] && continue
    ended="$(tail -n 200 "$candidate" | jq -r 'select(.timestamp) | .timestamp' 2>/dev/null | tail -1)"
    end_epoch="$(date -d "$ended" +%s 2>/dev/null || stat -c %Y "$candidate")"

    if [ "$end_epoch" -lt "$start_epoch" ]; then
      file="$candidate"
      break
    fi
  done < <(ls -t "$dir"/*.jsonl)
fi

if [ -z "$file" ] || [ ! -f "$file" ]; then
  echo "last-session-tail: no previous transcript found in $dir" >&2

  exit 1
fi

echo "== $file (last write $(date -r "$file" '+%Y-%m-%d %H:%M'))"
echo
echo "== last turns"
# A message Josh sends mid-turn is an attachment stamped when sent, so the turns are sorted by time.
# Reading raw lines keeps a half-written last line from failing the whole read.
jq -nrR '
  def text: if type=="string" then . else [.[]? | select(.type=="text") | .text] | join(" ") end;
  def turn:
    if .type=="attachment" and .attachment.type=="queued_command" and .attachment.origin.kind=="human" then
      {time: (.attachment.timestamp // .timestamp), who: "user (queued)", text: (.attachment.prompt | text)}
    elif (.type=="user" or .type=="assistant") and .isMeta!=true then
      {time: .timestamp, who: .type, text: (.message.content | text)}
    else empty end;
  [inputs | fromjson? | turn | select(.text != "" and (.text | test("task-notification") | not))]
  | sort_by(.time)[]
  | "\(.time[11:19]) \(.who): \(.text[0:900])"' "$file" | tail -30
echo
echo "== background agent endings"
# A session with no background agents has no endings, so no match is not a failure.
{ grep -o '<summary>[^<]*</summary>' "$file" || true; } | tail -6
