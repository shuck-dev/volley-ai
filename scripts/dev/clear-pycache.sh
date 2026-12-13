#!/usr/bin/env bash
# Remove every __pycache__, .pytest_cache and .ruff_cache directory under TREE, skipping .git.

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: clear-pycache.sh TREE" >&2

  exit 2
fi

script_directory="$(dirname "$(realpath -- "${BASH_SOURCE[0]}")")"

# shellcheck source=resolve-volley-tree.sh
source "$script_directory/resolve-volley-tree.sh"

tree_path="$(resolve_volley_tree "$1")" || exit 2

removed_count=0

# Pruning each match stops find descending into a directory that is about to go.
while IFS= read -r -d '' cache_path; do
  rm -rf -- "$cache_path"
  removed_count=$((removed_count + 1))
done < <(find "$tree_path" -name .git -prune -o -type d \
  \( -name __pycache__ -o -name .pytest_cache -o -name .ruff_cache \) -prune -print0)

echo "removed $removed_count cache directories under $tree_path"
