---
name: feedback_godot_fold_needs_reimport
description: "After bringing Godot work from another worktree onto a branch (merging a minion's child branch back, a cherry-pick), I run `godot --headless --import` before I trust the test suite. The class_name and UID caches live in the gitignored `.godot/` and do not travel with the commit. When the editor saves a scene's ext_resources without `uid=`, its filesystem cache is stale: I quit the editor, delete the cache, import headless and reopen (`tools/rebuild_godot_cache.sh`), never touch and resave. A hand-written `.png.import` needs an import before its `.ctex` exists, and a `.tmp.svg.import` with importer skip lands before its SVG."
metadata:
  node_type: memory
  type: feedback
  parent: project_toolchain
  verified: 2026-12-10
---

When Godot commits authored in another worktree land on a branch, by merging a minion's child branch back or by cherry-pick, I run `godot --headless --import` on the integrated tree before I run GUT. Until I do, the suite result is meaningless.

**Why:** Godot keeps the `class_name` registry (`global_script_class_cache.cfg`) and the UID-to-path map (`uid_cache.bin`) in the project data folder, `.godot/` (engine 4.7.2, `core/config/project_settings.cpp:1470`, `core/io/resource_uid.cpp:48`), and Volley gitignores `.godot/`. The worktree that authored a unit built its cache locally, and that cache does not travel with the commit. `./.ci/gut.sh` runs GUT with no import step. On the integrated branch the cache is stale, so a new `class_name` (e.g. `SpeedTier`) is "Could not find type ... in the current scope", every `.tres` referencing it warns "invalid UID ... using text path instead", and every script depending on it fails to compile. The failure cascades: one unresolved class_name failed about 285 of 700 tests as "Unexpected Errors" while each unit had been green alone (SH-437, 2026-05-30).

**The tell:** a cascade of "Unexpected Errors", not assertion mismatches, right after a fold means a stale cache, not a code conflict.

**Fix:** `godot --headless --path . --import` rebuilds the cache (watch for `update_scripts_classes` lines), then I re-run GUT. After the import I check `git status` for any `.uid` a unit's commit missed and commit it, so CI's fresh import matches. I reimport first and debug test by test only after.

**A stale editor filesystem cache drops `uid=` on every save. I quit the editor, delete the cache and reimport.** The editor keeps a header line per file in `.godot/editor/filesystem_cache10`, such as `bar_tag.tscn::PackedScene::-1::<mtime>`. On save, the saver asks `EditorFileSystem::_resource_saver_get_resource_id_for_path` (`editor/file_system/editor_file_system.cpp:3672`) for each ext_resource's id. A stale entry answers `INVALID_ID`, so the saved file's ext_resources lose `uid=`. The loader then warns "ext_resource, invalid UID" (`scene/resources/resource_format_text.cpp:501`), and `test_scene_wiring` fails. The editor re-reads a header only when the file's mtime changes. Touching the file, reloading it and Project > Reload Current Project all left the entry stale on 2026-12-10. What fixed it: quit the editor, delete the filesystem cache, run `godot --headless --import`, reopen. `tools/rebuild_godot_cache.sh` (PR #1486) does exactly this. It dry-runs by default, rebuilds with `--apply`, and lists stale entries with `--check`. I recover with the rebuild. "Touch and resave" made the test pass only by stripping the uid, and that save also reverted `daylight_theme.tres`.

**I clear a stale `.godot/` cache with a script.** `/home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh <tree>` removes the import, shader, UID, class and scene-group caches and keeps `.godot/editor/`, then `godot --headless --path <tree> --import` rebuilds them. `clear-pycache.sh <tree>` beside it does the same for Python caches. Called by full path, both pass the rm -rf hook with no prompt, and the `test` skill's `running.md` (Stale caches) has the detail. Josh, 2026-12-13: "can we have scripts for clear cache on godot and pycache? so minions stop asking".

**I put local dev helpers in `tools/`.** Josh, 2026-12-10: local dev helpers live in `tools/`, since `.ci/` reads as CI. PR #1488 moved `rebuild_godot_cache.sh` and the post-checkout reimport `import_on_checkout.sh` there from `.ci/`.

**A hand-written import file waits on an import.** A `.png.import` I write by hand names a `.ctex` that only an import creates. Tests fail with "Unable to open file ... .ctex" until the editor imports it on focus or I run `godot --headless --import`. For temporary art I write the `.tmp.svg.import` with `importer="skip"` before the SVG lands, so an open editor never imports the source ([[project_temporary_art]]).
