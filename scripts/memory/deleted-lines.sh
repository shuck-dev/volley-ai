#!/usr/bin/env bash
# Prints every line each commit deleted, as path:old-line-number: text.
# Usage: deleted-lines.sh <repo> <commit>...
set -uo pipefail

if [ "$#" -lt 2 ]; then
  echo "usage: deleted-lines.sh <repo> <commit>..." >&2

  exit 2
fi

# A hook's inherited git variables would override -C.
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_PREFIX

repository="$1"
shift
status=0

# A removed line can itself start with "--", so file headers only count outside a hunk.
print_deletions() {
  awk '
    /^diff --git / { in_hunk = 0; next }
    !in_hunk && /^--- / { path = substr($0, 7); sub(/\t$/, "", path); next }
    /^@@ / { in_hunk = 1; split($2, old_range, ","); old_line = substr(old_range[1], 2); next }
    in_hunk && /^-/ { print path ":" old_line ": " substr($0, 2); old_line++; count++ }
    END { if (!count) print "(no deleted lines)" }
  '
}

for commit in "$@"; do
  if ! hash="$(git -C "$repository" rev-parse --verify --quiet --end-of-options "${commit}^{commit}")"; then
    echo "deleted-lines: no commit $commit in $repository" >&2
    status=1
    continue
  fi

  git -C "$repository" log -1 --format="== $repository %h %s" "$hash"
  git -C "$repository" -c core.quotepath=off show --format= --unified=0 --no-color --no-ext-diff \
    --no-textconv --src-prefix=a/ --dst-prefix=b/ --diff-merges=first-parent "$hash" |
    print_deletions || status=1
done

exit "$status"
