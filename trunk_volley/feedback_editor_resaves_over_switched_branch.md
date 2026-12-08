---
name: feedback_editor_resaves_over_switched_branch
description: "Godot's editor writes two kinds of change into a tracked scene or resource, and I sort each before acting on it. A stale save carries another branch's content into the checked-out branch (a dropped node, a reset value, an old UID), and I restore the branch's version. A normalisation is the editor rewriting the current file its own way (dropping a property at its default, stamping a unique_id, reordering), and I commit it in its own editor re-save PR, because the editor writes it again on the next save. FIRES WHEN git status shows an editor-written .tscn, .tres or project.godot change, and when Josh playtests a branch, or reports a bug from a playtest, after a branch switch in the main tree."
metadata:
  parent: project_godot_engine_patterns
  node_type: memory
  type: feedback
---

**Godot's editor writes two kinds of change, and I handle each its own way.** When `git status` shows an editor-written `.tscn`, `.tres` or `project.godot` change, I diff it against the branch and sort it into one of the two before I act.

**A stale save carries another branch's content into the checked-out branch. I restore the branch's version.** When a branch is checked out under Josh's open Godot editor, the editor still holds the previous branch's scenes and resources in memory. A save writes that stale copy over the branch's file: a dropped node, a reset value, an old UID. I restore the file with `git checkout -- <path>`. Before trusting a playtest on a branch, I run this check in the main tree. The same sweep after an implementer dispatch is [[feedback_check_main_worktree_after_implementer_dispatch]].

**A normalisation is the editor rewriting the current file its own way. I commit it, in its own editor re-save PR.** The editor drops a property at its default, stamps a `unique_id`, or reorders keys. It writes the same change again on its next save, so discarding it only brings the diff back. The re-save PR is off-main work, a minion's from branch to PR ([[feedback_stay_in_the_dispatcher_seat]]). PR #1411 is the shape: it committed the editor's re-save of `project.godot`, which moved `common/physics_interpolation` with no change in value.

**Why:** 2026-12-08, Josh playtested #1451 with stale `court.tscn` and `shop_config.tres` saved over the branch. The stale save dropped `CatalogItemSpawn`, which crashed on purchase with a null instance, and reset `display_slots` to 5. The same day I called the editor dropping `grow_horizontal = 1` from `scenes/venue.tscn` "editor noise" to discard. Josh: "no editor noise is saved otherwise it will be reapplied should be a memory for this".
