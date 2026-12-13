#!/usr/bin/env bash
# Worktree helpers sourced by watch-merge.sh and approve.sh.
# The caller sets main_tree to the main working tree's path before it calls find_worktree.
# shellcheck disable=SC2154 # main_tree comes from the sourcing script

# Prints the path of the worktree that has <branch> checked out, wherever it lives.
# That covers the old worktree root and the main tree's .claude/worktrees, and the main tree never matches as the first entry.
find_worktree() {
  local head_branch="$1" line candidate="" first=1 found=""

  while IFS= read -r line; do
    case "$line" in
      "worktree "*)
        candidate="${line#worktree }"

        if [ "$first" -eq 1 ]; then candidate=""; first=0; fi
        ;;
      "branch refs/heads/$head_branch")
        if [ -n "$candidate" ]; then found="$candidate"; fi
        ;;
    esac
  done < <(git -C "$main_tree" worktree list --porcelain)
  printf '%s' "$found"
}

# A headless Godot import rewrites tracked .import files and nothing else.
# Restore those, then succeed only if the worktree has no other change.
restore_import_files() {
  local tree="$1" status_line
  local -a import_files=()

  while IFS= read -r status_line; do
    case "$status_line" in
      "M  "*.import | " M "*.import | "MM "*.import) import_files+=("${status_line:3}") ;;
    esac
  done < <(git -C "$tree" status --porcelain)

  if [ "${#import_files[@]}" -gt 0 ]; then
    git -C "$tree" checkout HEAD -- "${import_files[@]}"
  fi
  [ -z "$(git -C "$tree" status --porcelain)" ]
}
