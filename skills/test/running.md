# Running the tests

These rules add to [SKILL.md](SKILL.md). [history.md](history.md) holds where they came from.

Run the suite with `./.ci/run_gut.sh` from volley's root. Filter it with `-gdir` and `-gprefix`: `-gdir=res://tests/unit/ball -gprefix=test_ball_apex`.

1. **Runtime checks go through the suite.** Booting the project (`godot --headless --path .`, or a scene) writes Josh's real save. Use a test, or `godot --headless --path . --import` ([[feedback_playtesting_is_joshs]]).
2. **The suite, an import and any headless probe run in the background,** and I act when they finish ([[feedback_background_long_commands]]).
3. **A layout capture is safe to run without asking.** `scripts/dev/capture/capture.sh` uses Xvfb and a throwaway save ([[reference_layout_capture_tool]]).
4. **The suite keeps the save and settings in memory,** through `tests/hooks/pre_run.gd`. Two cases still write the real save: a launch with no readable save or with an owned ball that has no recorded place, and any checkout from before volley PR #1776.

## Missing art

5. **Tests never rely on assets.** CI has no Git LFS, so art there is pointer files. It stays that way, and every scene stays under test.
6. **When a test fails only because art is missing, fix the harness:** `tests/hooks/missing_art_tracker.gd`, and the output gate `.ci/check_gut_output.py`, which both the local runner and CI call.
7. **When game code fails for want of art,** the game code is what changes (SKILL.md, Game code that a test reaches draws without art).

## Stale caches

8. **A fresh worktree needs `git lfs pull` and an import** before its tests mean anything.
9. **Clear a stale cache with its script, by full path,** which runs with no prompt:
   - Godot: `/home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh <tree>`, then `godot --headless --path <tree> --import`. It removes the import, shader, export, UID, class and scene-group caches, and keeps `.godot/editor/` and `export_credentials.cfg`.
   - Python: `/home/josh/gamedev/volley-ai/scripts/dev/clear-pycache.sh <tree>`. It removes `__pycache__`, `.pytest_cache` and `.ruff_cache`.

   Each refuses any path but the root of a volley worktree.
10. **The editor's filesystem cache is separate:** `tools/rebuild_godot_cache.sh` in volley ([[feedback_godot_fold_needs_reimport]]).
