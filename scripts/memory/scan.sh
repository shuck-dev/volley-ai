#!/usr/bin/env bash
# Scan the memory forest for an existing rule before writing a new one.
# The stamp lets the memory-scan-gate hook allow a new node.

set -uo pipefail

LINE_WIDTH=140

if [ "$#" -eq 0 ]; then
  echo "usage: scan.sh KEYWORD [KEYWORD...]" >&2

  exit 2
fi

root="$(cd "$(dirname "$0")/../.." && pwd)"
stamp="${XDG_RUNTIME_DIR:-/tmp}/volley-memory-scan.stamp"

# Stamp first: a reader that cuts the output short (| head) would kill the script.
# The stamp would not land, and the gate would block a real scan.
touch "$stamp"

# shellcheck source=usage-lib.sh
. "$(dirname "$0")/usage-lib.sh" 2>/dev/null
declare -A surfaced=()

for keyword in "$@"; do
  echo "== $keyword"
  files="$(grep -rIil --include='*.md' -e "$keyword" "$root" \
    | grep -v -e '/letters/' -e '/.git/')"

  # Logged before printing, so a reader that cuts the output short still leaves the trace.
  while read -r file; do
    [ -n "$file" ] || continue
    node="$(usage_node_name "$file" 2>/dev/null)" || continue
    [ -z "${surfaced[$node]:-}" ] || continue
    surfaced[$node]=1
    usage_append surfaced "$node" "" "" "" "" "$(usage_rel_path "$file")" 2>/dev/null
  done <<<"$files"

  while read -r file; do
    [ -n "$file" ] || continue
    name="${file#"$root"/}"
    line="$(grep -Iim1 -e "$keyword" "$file" | cut -c1-"$LINE_WIDTH")"
    echo "$name: $line"
  done <<<"$files"
done
