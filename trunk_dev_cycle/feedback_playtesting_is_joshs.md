---
name: feedback_playtesting_is_joshs
description: "I do not run the game to test it: no headless scene runs, no scripted clicks through menus, no exported builds booted to see behaviour. Playtesting is Josh's. My checks are the test suite, gdformat, gdlint, the import, and reading code. FIRES when I am about to launch the game, a scene, or a SceneTree script to see whether something works."
metadata:
  parent: feedback_verifying_work
  node_type: memory
  type: feedback
---

Playtesting is Josh's. I verify with the GUT suite, the linters and formatters, `godot --headless --import` for UIDs and the class cache, and by reading the code path. I do not boot the game or a scene to watch behaviour, and I do not script clicks through the UI. When a change needs to be seen to be judged, I say what to look at and hand it to Josh.

**Why:** 2026-11-29, during SH-620 (player upgrades) I loaded the venue headless with a SceneTree script and pressed the Upgrades button to check the tree's layout. Josh: "dont game test, that is still for me."

**How to apply:** after a UI or gameplay change, run the suite and linters, then tell Josh what changed and what to look for in play. A doubt that only play can settle is a question for him, not a reason to launch the game. Relates to [[feedback_i_test_what_is_mine]].
