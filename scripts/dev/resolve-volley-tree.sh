#!/usr/bin/env bash
# Sourced by the cache-clearing scripts to resolve and vet the tree they are about to clean.

# Prints the resolved path of a git worktree of the volley repo, or says why not and returns 1.
resolve_volley_tree() {
  local requested_path="$1"
  local tree_path
  local toplevel_path
  local origin_url

  # Physical path, so a symlink cannot point a clean at a tree the checks never saw.
  if ! tree_path="$(realpath -e -- "$requested_path" 2>/dev/null)"; then
    echo "refused: $requested_path does not exist" >&2

    return 1
  fi

  toplevel_path="$(git -C "$tree_path" rev-parse --show-toplevel 2>/dev/null || true)"

  if [ "$toplevel_path" != "$tree_path" ]; then
    echo "refused: $tree_path is not the top of a git worktree" >&2

    return 1
  fi

  origin_url="$(git -C "$tree_path" remote get-url origin 2>/dev/null || true)"

  if [[ ! "$origin_url" =~ [:/]shuck-dev/volley(\.git)?$ ]]; then
    echo "refused: $tree_path is not a worktree of the volley repo" >&2

    return 1
  fi

  echo "$tree_path"
}
