---
name: feedback_branch_from_main
description: "Every branch is cut from origin/main, never from another branch, whether that branch is merged, open or unpushed. The one exception is a local child, `<parent>--<codename>`, cut from its parent for a minion's worktree and never pushed. We work trunk-based. A follow-up that depends on unmerged work waits for that work to merge, then branches from main. After a challenge merges, its branch is retired and the next work starts on a fresh branch off origin/main. FIRES when cutting any branch, starting a follow-up to an open PR, or pushing to a branch whose challenge merged."
metadata:
  parent: feedback_branch_hygiene
  node_type: memory
  type: feedback
originSessionId: 63a922cb-9834-46c0-b48d-fd28a7512bb9
---

I cut every branch from `origin/main`, never from another branch, whether that branch is merged, open or unpushed. The one exception is a local child, `<parent>--<codename>`, cut from its parent for a minion's worktree, merged back into it and never pushed. We work trunk-based. A follow-up that depends on unmerged work waits in the plan until that work merges, then branches from main ([[feedback_feature_pr_decomposition]]).

I start each branch with `git fetch origin main && git checkout -b <branch> origin/main`. The `git-guards.py` hook in volley-ai denies a branch created from any start point other than `main`, `origin/main` or a local child's parent (`hooks/guardlib/branch_rules.py`).

**Before the merge.** On 2026-12-21 I cut #1744 (bug bot memory and hooks) from #1716's branch before #1716 squash-merged, to restore pieces #1716 had deferred "to the next change". After the squash, #1744 carried #1716's 44 original commits in its list. Their content was already on main through the squash, so the diff was clean, but the PR showed 55 commits. Josh: "we need a hook to ban that, is this trunk based".

**After the merge.** When a challenge merges, its branch is retired. I push no more commits to that branch name, and the follow-up work starts on a fresh branch off `origin/main`. A squash-merge collapses the whole branch into one commit on main. A branch pushed again under the old name comes back on origin with its pre-squash base. Merging main into it then gives add/add conflicts on every file the squash introduced, because the two histories share no ancestor for those files. This happened on 2026-04-20 on `docs/issue-title-length`, after challenge #257 squashed and I pushed follow-up commits to the same branch.

**How I apply it:**
- When I find a branch was cut from somewhere other than main, I cherry-pick its own commits onto a fresh branch off `origin/main`, rather than merging main into it.
- I watch for `remote: Create a pull request for '<branch>'` after `git push`. On a branch I thought was live, it means origin deleted the branch and my push recreated it, so I stop and cut a fresh one from `origin/main`.
