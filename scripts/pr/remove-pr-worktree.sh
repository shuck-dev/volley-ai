#!/usr/bin/env bash
# Remove the worktree of a PR's head branch once the PR is approved, one line per action.
# A dirty worktree, the main tree and a branch with no worktree are left alone and said so.
# After a removal it deletes the harness's worktree-agent-* branches that point at the removed worktree's commit.
# Exits 1 only when GitHub or git could not be read.

set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "usage: remove-pr-worktree.sh PR_NUMBER" >&2

  exit 2
fi

pr_number="$1"
repository="${WATCH_REPO:-shuck-dev/volley}"
main_tree="${WATCH_MAIN_TREE:-/home/josh/gamedev/volley}"
# shellcheck source=worktree-helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/worktree-helpers.sh"

# The harness branches share the head branch's commit, so a tip match is what ties them to this PR.
delete_harness_branches() {
  local tip="$1" branch_name branch_tip

  while read -r branch_name branch_tip; do
    if [ "$branch_tip" != "$tip" ]; then
      continue
    fi

    if git -C "$main_tree" branch -D "$branch_name" >/dev/null; then
      echo "branch: deleted $branch_name"
    else
      echo "branch: deleting $branch_name failed, left alone"
    fi
  done < <(git -C "$main_tree" for-each-ref --format='%(refname:short) %(objectname)' 'refs/heads/worktree-agent-*')
}

if ! head_branch="$(gh pr view "$pr_number" -R "$repository" --json headRefName --jq .headRefName)" || [ -z "$head_branch" ]; then
  echo "worktree: could not read the head branch of PR #$pr_number"

  exit 1
fi

worktree_path="$(find_worktree "$head_branch")"

if [ -z "$worktree_path" ]; then
  if [ "$(git -C "$main_tree" branch --show-current)" = "$head_branch" ]; then
    echo "worktree: '$head_branch' is checked out in the main tree, left alone"
  else
    echo "worktree: none for '$head_branch'"
  fi
elif ! restore_import_files "$worktree_path"; then
  echo "worktree: $worktree_path is dirty, left alone"
else
  tip="$(git -C "$worktree_path" rev-parse HEAD)"

  # Two --force flags because the harness locks its worktrees and git refuses to remove a locked one without both.
  # Dirtiness was checked above, so force only lifts the lock.
  if git -C "$main_tree" worktree remove --force --force "$worktree_path"; then
    echo "worktree: removed $worktree_path"
    delete_harness_branches "$tip"
  else
    echo "worktree: removing $worktree_path failed, left alone"
  fi
fi
