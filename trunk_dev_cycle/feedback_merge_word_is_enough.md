---
name: feedback_merge_word_is_enough
description: "When Josh says he is merging, or says we continue, treat the PR as merged and move on. Do not wait for the merge, and do not check its state with gh. When I report a PR approved or ready, I state its state and stop, with no 'for you to merge': Josh merges when he is ready, and he knows that. FIRES when I am about to say 'once #N merges', poll a PR's state, hold the next step behind a merge, or report a PR approved or ready."
metadata:
  parent: feedback_branch_hygiene
  node_type: memory
  type: feedback
---

Josh's word is the merge signal. "I'm merging", "merging", or "we continue" means the PR is as good as in: build on it, plan from it, start the next issue. No `gh pr view` to confirm, no "once #N merges" in my reply.

When I report a PR approved or ready, I state its state and stop: "#1689 is approved." The merge is Josh's, made when he is ready, and he knows that. So the report carries no "for you to merge", "ready for you to merge" or "merge when you're happy". Josh, 2026-12-19: "you dont need to say that i merge when ready". Corrects: repeated "approved for you to merge" lines in that session's reports on #1689 and #1691.

**Why:** 2026-11-29, Josh said "merging lets go back to upgrades"; I checked both PRs' state and kept writing "once #1280 merges, SH-599 can close". Josh: "you dont need to wait for prs to merge if i say we continue or that im merging, you also dont need to check that."

**How to apply:** on the word, move to the next step straight away. If later work truly needs the merged code on a branch, merge `origin/main` in at that point; do not gate the conversation on it. Relates to [[feedback_only_surface_blocking_issues]] (drive what is mine) and [[feedback_collaborate_with_confidence]] (no invented gating checks).
