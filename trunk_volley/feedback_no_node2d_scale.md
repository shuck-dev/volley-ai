---
name: feedback_no_node2d_scale
description: "To make a subtree or a collision shape fit its space, I resize the real bounds (shape size, rect, container size) and leave the parent Node2D at scale 1. Scale on a parent compounds into every global position, hit rect and physics query below it. Scale on a sprite to size its art is fine."
metadata:
  node_type: memory
  type: feedback
  parent: project_godot_engine_patterns
  verified: 2026-12-09
---

When a subtree has to fit a space, I resize its actual bounds at authoring time: the collision shape's size, the `Rect2`, the container's `size`, the asset's import scale. The parent Node2D stays at scale 1. Scale on a parent compounds into every coordinate-dependent system below it (hit rects, `intersect_shape` probes, `Rect2` bounds, `get_global_mouse_position` maths), and the visuals look right while those mismatch.

**Collision shapes keep scale 1 too.** Godot's docs: "Be careful to never scale your collision shapes in the editor. The "Scale" property in the Inspector should remain `(1, 1)`. ... Scaling a shape can result in unexpected collision behavior." (godot-docs `tutorials/physics/physics_introduction.rst:79-83`). I size a shape with its own size properties.

**Scale for rendering is fine.** A `Sprite2D` or `AnimatedSprite2D` scaled to size its art, with no code doing coordinate maths through it, is a rendering transform (Volley's ball, paddle and background sprites do this). A tween-driven scale on a UI flourish is fine too, since it returns to 1.

**Why:** Josh corrected it on 2026-04-27, after the equip-loop drag regressions on PR #506 traced to a Court node scaled 0.6x in `venue.tscn`. The root-cause write-up recommended converting the cursor to court-local coordinates, which papered over the scale. The real fix removed the scale on Court and resized the underlying bounds (court bounds, venue bounds, container drop targets) to their sizes at scale 1.

**How to apply:** when a parent Node2D has a scale other than `Vector2(1, 1)` and child code does any `global_position`, `Rect2` or `intersect_shape` maths, I remove the scale and resize the bounds instead.
