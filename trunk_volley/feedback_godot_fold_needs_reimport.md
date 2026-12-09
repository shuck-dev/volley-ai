---
name: feedback_godot_fold_needs_reimport
description: "After bringing Godot work from another worktree onto a branch (merging a minion's child branch back, a cherry-pick), I run `godot --headless --import` before I trust the test suite. The class_name and UID caches live in the gitignored `.godot/` and do not travel with the commit."
metadata:
  node_type: memory
  type: feedback
  parent: project_godot_engine_patterns
  verified: 2026-12-09
---

When Godot commits authored in another worktree land on a branch, by merging a minion's child branch back or by cherry-pick, I run `godot --headless --import` on the integrated tree before I run GUT. Until I do, the suite result is meaningless.

**Why:** Godot keeps the `class_name` registry (`global_script_class_cache.cfg`) and the UID-to-path map (`uid_cache.bin`) in the project data folder, `.godot/` (engine 4.7.2, `core/config/project_settings.cpp:1470`, `core/io/resource_uid.cpp:48`), and Volley gitignores `.godot/`. The worktree that authored a unit built its cache locally, and that cache does not travel with the commit. `./.ci/gut.sh` runs GUT with no import step. On the integrated branch the cache is stale, so a new `class_name` (e.g. `SpeedTier`) is "Could not find type ... in the current scope", every `.tres` referencing it warns "invalid UID ... using text path instead", and every script depending on it fails to compile. The failure cascades: one unresolved class_name failed about 285 of 700 tests as "Unexpected Errors" while each unit had been green alone (SH-437, 2026-05-30).

**The tell:** a cascade of "Unexpected Errors", not assertion mismatches, right after a fold means a stale cache, not a code conflict.

**Fix:** `godot --headless --path . --import` rebuilds the cache (watch for `update_scripts_classes` lines), then I re-run GUT. After the import I check `git status` for any `.uid` a unit's commit missed and commit it, so CI's fresh import matches. I reimport first and debug test by test only after.
