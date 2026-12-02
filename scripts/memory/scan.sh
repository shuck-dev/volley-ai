#!/usr/bin/env bash
# Scan the memory forest for an existing rule before writing a new one.
# Greps node names, descriptions and bodies for each keyword, then stamps the
# scan so the memory-scan-gate hook lets a new node be created.
#
# Usage: scan.sh KEYWORD [KEYWORD...]

set -uo pipefail

if [ "$#" -eq 0 ]; then
  echo "usage: scan.sh KEYWORD [KEYWORD...]" >&2
  exit 2
fi

root="$(cd "$(dirname "$0")/../.." && pwd)"
stamp="${XDG_RUNTIME_DIR:-/tmp}/volley-memory-scan.stamp"

# Stamp first: a reader that cuts the output short (| head) would otherwise kill
# the script before the stamp lands, and the gate would block a real scan.
touch "$stamp"

for keyword in "$@"; do
  echo "== $keyword"
  grep -rIil --include='*.md' -e "$keyword" "$root" \
    | grep -v -e '/archive/' -e '/letters/' -e '/.git/' \
    | while read -r file; do
        name="${file#"$root"/}"
        line="$(grep -Iim1 -e "$keyword" "$file" | cut -c1-140)"
        echo "$name: $line"
      done
done
