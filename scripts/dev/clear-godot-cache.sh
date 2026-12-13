#!/usr/bin/env bash
# Remove the regenerable Godot caches under TREE/.godot so the next import rebuilds them.
# Leaves .godot/editor (the editor layout) and export_credentials.cfg alone.

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: clear-godot-cache.sh TREE" >&2

  exit 2
fi

script_directory="$(dirname "$(realpath -- "${BASH_SOURCE[0]}")")"

# shellcheck source=resolve-volley-tree.sh
source "$script_directory/resolve-volley-tree.sh"

tree_path="$(resolve_volley_tree "$1")" || exit 2

if [ ! -f "$tree_path/project.godot" ]; then
  echo "refused: $tree_path holds no project.godot" >&2

  exit 2
fi

cache_names=(
  imported
  shader_cache
  exported
  uid_cache.bin
  global_script_class_cache.cfg
  scene_groups_cache.cfg
)
removed_count=0

for cache_name in "${cache_names[@]}"; do
  cache_path="$tree_path/.godot/$cache_name"

  if [ -e "$cache_path" ]; then
    rm -rf -- "$cache_path"
    echo "removed $cache_path"
    removed_count=$((removed_count + 1))
  fi
done

echo "removed $removed_count cache entries under $tree_path/.godot"
echo "rebuild with: godot --headless --path $tree_path --import"
