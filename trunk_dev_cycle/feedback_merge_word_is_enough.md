---
name: feedback_merge_word_is_enough
description: "When Josh says he is merging, or says we continue, treat the PR as merged and move on. Do not wait for the merge, and do not check its state with gh. FIRES when I am about to say 'once #N merges', poll a PR's state, or hold the next step behind a merge."
metadata:
  parent: feedback_branches_and_prs
  node_type: memory
  type: feedback
---

Josh's word is the merge signal. "I'm merging", "merging", or "we continue" means the PR is as good as in: build on it, plan from it, start the next ticket. No `gh pr view` to confirm, no "once #N merges" in my reply.

**Why:** 2026-11-29, Josh said "merging lets go back to upgrades"; I checked both PRs' state and kept writing "once #1280 merges, SH-599 can close". Josh: "you dont need to wait for prs to merge if i say we continue or that im merging, you also dont need to check that."

**How to apply:** on the word, move to the next step straight away. If later work truly needs the merged code on a branch, merge `origin/main` in at that point; do not gate the conversation on it. Relates to [[feedback_only_surface_blocking_issues]] (drive what is mine) and [[feedback_collaborate_with_confidence]] (no invented gating checks).
