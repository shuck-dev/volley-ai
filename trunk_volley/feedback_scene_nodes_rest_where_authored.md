---
name: feedback_scene_nodes_rest_where_authored
description: "A node authored in a scene has its resting transform (position, and any rotation or scale it rests at) set in the scene, so the editor shows where it lives. Code moves it from that rest, read in _ready. Only a node instanced at runtime takes its whole transform from code. FIRES WHEN adding a node to a .tscn that a script moves, or reviewing one."
metadata:
  node_type: memory
  type: feedback
  parent: project_godot_engine_patterns
  verified: 2026-12-13
---

**I set a scene node's resting transform in the scene.** When I author a node in a `.tscn`, I give it the position it rests at, and any rotation or scale it rests at, in the scene itself. The editor then shows where it lives. Code moves it from that authored transform: it mirrors it with facing, bobs it or tweens it. The script reads the authored value in `_ready` as its rest, as `carried_balls.gd` does with `_cheek_rest = cheeks.position`, and builds each frame's transform from that rest.

**Only a node instanced at runtime takes its whole transform from code.** A node that `instantiate()` creates has no scene placement to show, so code places it.

**Why:** on PR #1583 (SH-711, dog cheek pouches) I added `CarriedBall` and `MouthGrab` under a new `CarriedBalls` node in `fetcher_dog.tscn` with no authored position and placed them only at runtime. In the editor they sat at the dog's feet. Josh, 2026-12-13: "why is mouth grab not by the mouth?", then "rule to say runtime transform only if node is instanced in runtime to avoid this maybe hook too". Corrects: scene-authored nodes left at the origin and positioned only by code.

**How to apply:** when a script sets `position`, `rotation` or `scale` on a node its scene authors, I check that the scene gives the node its rest and that the script derives from it. The `godot-scene` reviewer flags a scene node whose script sets its transform with no authored rest.
