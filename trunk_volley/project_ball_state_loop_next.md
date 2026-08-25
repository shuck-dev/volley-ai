---
name: project_ball_state_loop_next
description: "Next after the drop-target PR: clarify the Ball play_state loop so callers set a state and the Ball derives its own side effects, retiring the enter_* door-per-state API."
metadata:
  node_type: memory
  parent: trunk_volley
  type: project
---

Queued for the PR after the drop-target/ControlDropTarget work (2026-08-25). Josh: "clarify the
ball state loop, so that we dont need stuff like enter_stored."

**The shape today** (`scripts/entities/ball/ball.gd`): `set_play_state` (line 206) is already the
single funnel for `play_state` writes, idempotent, emitting `play_state_changed` and re-deriving
`_apply_grab_area_pickable`. But four public doors sit in front of it, each bundling its own side
effects before funnelling: `enter_stored` (228), `enter_play` (237), `enter_out_rest` (251),
`enter_out_held` (262). Each applies a physics config (`STORED_CONFIG`, `PLAY_ACTIVE_CONFIG`,
`OUT_REST_CONFIG`), zeroes or preserves velocity, and sets `_suppress_miss_detection`.

**Why it bites:** the caller has to know which door matches the state it wants, and the side
effects live at the call site's mercy rather than with the state. `enter_stored` and
`enter_out_held` apply the *same* `STORED_CONFIG` and differ only in `_suppress_miss_detection`,
so two doors describe one physical configuration. The drag controller is the main caller and
reaches for these by hand across the grab and release paths.

**The direction:** callers set a state; the Ball derives the rest. Fold each door's side-effect
bundle into a per-state table (config, velocity handling, miss-detection suppression) that
`set_play_state` applies on transition, so `set_play_state(STORED)` is the whole API and the
`enter_*` methods retire. The funnel already exists; this moves the bundles behind it.

**Watch for:** `enter_play` (237) branches on `global_position.y < bound_y` to pick PLAY_ARC vs
PLAY_NORMAL, so entry-time derivation is real and has to survive the move.
`_release_live_ball_to_court` in the drag controller depends on `enter_play` unfreezing the body
before velocity is applied, so transition ordering is load-bearing.

Related: [[project_godot_engine_patterns]], and the drag-controller work under GitHub #1146.
