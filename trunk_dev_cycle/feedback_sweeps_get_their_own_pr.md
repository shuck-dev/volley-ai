---
name: feedback_sweeps_get_their_own_pr
description: "A sweep (a change applied across existing files: removing a workaround, renaming a pattern, a project-wide cleanup) goes in its own PR off main, never folded into the feature PR that surfaced it. Sweeps take no ticket and no issue number. FIRES when a feature's work reveals something to change in files the feature does not otherwise touch."
metadata:
  parent: feedback_branches_and_prs
  node_type: memory
  type: feedback
---

When feature work turns up a cross-cutting change, cut a separate branch off `main` for it and open its own PR. The feature PR keeps only what the feature needs. Set the feature's uncommitted work aside first (a tagged stash applied back by SHA), do the sweep, then return.

**Why:** 2026-11-29, during SH-620 (player upgrades) I found the godot#75582 preload workaround no longer reproduced on 4.6.3. Josh: "make a different pr for a sweep", then "make sure that is in ai". The sweep landed as #1281, separate from the upgrades work; the new feature file just never added the workaround.

**No ticket for a sweep.** A sweep needs no Linear ticket and no GitHub issue: cut `chore/<slug>` off main with a plain descriptive name (e.g. `chore/one-sentence-docstrings`), no number, since the branch guard requires a GitHub number on any `feature/` branch, and open the PR unlinked. Josh, 2026-11-30, rejecting a ticket I was opening for a file-doc sweep: "ok for sweeps let not create new tickets."

**How to apply:** the feature branch drops the pattern only in its own new code. Existing files get the sweep PR, with its own note in the relevant doc. Pairs with [[feedback_feature_pr_decomposition]] (each feature PR is a visible slice) and [[feedback_main_stream_work_on_the_main_tree]] (a second thread gets its own branch).

A sweep PR is off-main work: it gets its one path-matched reviewer like every off-stream PR ([[feedback_battle_every_pr_autonomously]]), and the minion that cut it also lands any review fix on it ([[feedback_stay_in_the_dispatcher_seat]]). Josh, 2026-12-05: "and off main prs should be fixed by minions".
