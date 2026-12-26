---
name: feedback_change_the_child_scene_itself
description: "When a scene needs something changed inside a scene it instances, I change the child scene itself, or set a property on the instance's root. Godot's export drops an override on a node inside the instance when the scene has no [editable path] line for it. FIRES WHEN a .tscn needs a node inside an instanced scene hidden, moved or restyled, or reviewing one."
metadata:
  node_type: memory
  type: feedback
  parent: project_scene_authoring
  verified: 2026-12-26
---

**I change the child scene itself.** When a scene needs something changed inside a scene it instances, I make the change in the child's `.tscn`, or I set a property on the instance's root. I do not override a node inside the instance from the host.

**Two overrides are fine.** Those are an override on the root of an instance, and an override in an inherited scene on a node its base scene owns (`parent="."`, as `goop_ball.tscn` does with `Sprite`).

**Why:** Godot applies an override on a node inside an instance in the editor and in tests, then drops it on export when the scene has no `[editable path="..."]` line for that instance. Export repacks each scene, and the packer skips a node owned by an instance that is not marked editable (`godot/scene/resources/packed_scene.cpp:799`, 4.7.2). The Editable Children switch in the editor writes that line, and a scene edited as text can miss it.

Josh, 2026-12-26, after I explained that: "so really we should remove in the child scene instead". His words cover making the change in the child scene. The instance-root option and the two fine cases are my reading of the engine source. Covering an instance marked editable is also my reading of his words. The example is the kit slot's icon inset: it had its `[editable path="BallSlot"]` line and survived export, and #1795 moved it onto the slot anyway so that nothing depends on the slot being editable.

Corrects: the ball slot's grey background, which `shop_item.tscn` and `kit_slot.tscn` each hid with an override from #1432 and #1467. It showed in every exported build until #1793 deleted it from `ball_slot.tscn`. #1795 moved the kit's icon inset onto the slot itself, in place of an override on the `Icon` inside it.

**How to apply:** the `godot-scene` reviewer flags an override on a node inside a nested instance.
