---
name: feedback_editor_resaves_over_switched_branch
description: "Godot's open editor writes its in-memory copy of a scene or resource back over a branch's file when the branch was switched under it. Before trusting a playtest on a branch, I check git status for editor resaves and restore the branch's version. FIRES WHEN Josh playtests a branch, or reports a bug from a playtest, after a branch switch in the main tree."
metadata:
  parent: project_godot_engine_patterns
  node_type: memory
  type: feedback
---

**The open editor writes its in-memory copy back over a switched branch's file.** When a branch is checked out under Josh's open Godot editor, the editor still holds the previous branch's scenes and resources in memory. A save writes that stale copy over the branch's file.

**Before trusting a playtest on a branch, I check `git status` for editor resaves and restore the branch's version.** In the main tree I diff each modified `.tscn` and `.tres` against the branch. Where a resave drops or resets what the branch built, I restore the file with `git checkout -- <path>`. The same sweep after an implementer dispatch is [[feedback_check_main_worktree_after_implementer_dispatch]].

**Why:** 2026-12-08, Josh playtested #1451 with stale `court.tscn` and `shop_config.tres` saved over the branch. The resave dropped `CatalogItemSpawn`, which crashed on purchase with a null instance, and reset `display_slots` to 5.
