---
name: feedback_read_autoloads_directly
description: "New code reads autoloads (UpgradeManager, BallManager, SaveManager) by their global name. No `var _x: Manager` field with an `if _x == null: _x = Manager` fallback in _ready, no lazy getter: that test seam is legacy, to be removed when met. The authority is tests/TESTING.md, 'New code reads autoloads directly'. FIRES WHEN writing a node that uses an autoload, or judging such a seam in review."
metadata:
  parent: project_godot_engine_patterns
  node_type: memory
  type: feedback
---

**New code reads autoloads directly.** `UpgradeManager.get_level(key)`, not a cached `_upgrade_manager` field filled from the autoload when nothing injected one. The project doc is the authority: `tests/TESTING.md`, "New code reads autoloads directly". Older nodes carry the seam; it comes out when the file is touched ([[feedback_refactor_as_you_go]]).

The seam has no user: unit tests are pure logic with no `Node` ([[feedback_test_logic_not_scenes]]), so nothing ever injects into a node, a manager autoload included. A test that instances a node clears the autoload's state in `before_each` instead.

**Why:** 2026-11-30, #1283 shipped the seam in six upgrade scripts and I then advised keeping it in `UpgradeManager` "for tests". Josh: "did we not have docs on this?" The doc said otherwise; I had not read it. Removed in `5dd1bfe`.
