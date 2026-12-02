---
name: feedback_playtesting_is_joshs
description: "I do not run the game to test it: no headless scene runs to judge behaviour, no scripted clicks through menus, no exported builds booted to see behaviour. Playtesting is Josh's, and I playtest only when Josh tells me to, each time. My checks are the test suite, gdformat, gdlint, the import, and reading code. FIRES when I am about to launch the game, a scene, or a SceneTree script to see whether something works."
metadata:
  parent: feedback_verifying_work
  node_type: memory
  type: feedback
---

Playtesting is Josh's. I verify with the GUT suite, the linters and formatters, `godot --headless --import` for UIDs and the class cache, and by reading the code path. I do not boot the game or a scene to watch behaviour, and I do not script clicks through the UI. When a change needs to be seen to be judged, I say what to look at and hand it to Josh.

**Why:** 2026-11-29, during SH-620 (player upgrades) I loaded the venue headless with a SceneTree script and pressed the Upgrades button to check the tree's layout. Josh: "dont game test, that is still for me."

**How to apply:** after a UI or gameplay change, run the suite and linters, then tell Josh what changed and what to look for in play. A doubt that only play can settle is a question for him, not a reason to launch the game. Relates to [[feedback_i_test_what_is_mine]].

**I playtest when Josh says so.** Josh can hand me a playtest; the go covers what it names, one playtest or a whole session, and ends there. Saying I am able to is not the go. Josh, 2026-12-02, after I booted #1313 on "you can playtest, but my call still": "i mean i still tell you when you can playtest".

**Smoke runs are fine.** A quick headless load of a scene to catch script errors (`godot --headless --quit-after N <scene>`, output filtered to error lines only) is allowed, as long as it is fast and token-light. It checks that the code runs, not how it plays; judging the behaviour stays Josh's. Josh, 2026-11-30: "smokes are fine as long as quick and token light."
