---
name: feedback_sweeps_get_their_own_pr
description: "A sweep (a change applied across existing files: removing a workaround, renaming a pattern, a project-wide cleanup) goes in its own PR off main, never folded into the feature PR that surfaced it. Sweeps take no issue and no issue number. Dev tooling built beside a feature or tune (a dev overlay, a dev panel) gets its own chore PR too. FIRES when a feature's work reveals something to change in files the feature does not otherwise touch, or when I build a dev tool to judge it."
metadata:
  parent: feedback_pr_shape
  node_type: memory
  type: feedback
---

When feature work turns up a cross-cutting change, cut a separate branch off `main` for it and open its own PR. The feature PR keeps only what the feature needs. Set the feature's uncommitted work aside first (a tagged stash applied back by SHA), do the sweep, then return.

**Why:** 2026-11-29, during SH-620 (player upgrades) I found the godot#75582 preload workaround no longer reproduced on 4.6.3. Josh: "make a different pr for a sweep", then "make sure that is in ai". The sweep landed as #1281, separate from the upgrades work; the new feature file just never added the workaround.

**No issue for a sweep.** A sweep needs no Linear issue and no GitHub issue: cut `chore/<slug>` off main with a plain descriptive name (e.g. `chore/one-sentence-docstrings`), no number, since the branch guard requires a GitHub number on any `feature/` branch, and open the PR unlinked. Josh, 2026-11-30, rejecting an issue I was opening for a file-doc sweep: "ok for sweeps let not create new tickets." The decision across every kind of work is [[feedback_when_work_earns_an_issue]].

**Dev tooling gets its own chore PR too.** A dev overlay or panel I build to judge a feature or a tune goes on a `chore/<slug>` branch off main, not in the PR it helps with. Josh, 2026-12-28: "where is debug chore pr?", after I put the size ghost dev overlay into #1825 (tune: draw Sam and Martha larger). It became #1826 (chore: add a size ghost to the dev overlay). Making that a rule for all dev tooling is my reading, not his words.

**How to apply:** the feature branch drops the pattern only in its own new code. Existing files get the sweep PR, with its own note in the relevant doc. Pairs with [[feedback_feature_pr_decomposition]] (each feature PR is a visible slice) and [[feedback_main_stream_work_on_the_main_tree]] (a second thread gets its own branch).

A sweep PR is off-main work: it gets its one path-matched reviewer like every off-stream PR ([[feedback_battle_every_pr_autonomously]]), and the minion that cut it also lands any review fix on it ([[feedback_stay_in_the_dispatcher_seat]]). Josh, 2026-12-05: "and off main prs should be fixed by minions".
