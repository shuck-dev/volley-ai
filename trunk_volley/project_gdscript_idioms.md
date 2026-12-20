---
name: project_gdscript_idioms
description: "Branch: the GDScript idioms Volley writes engine code with. The effect system for interface contracts, autoloads read directly, clustered exports, asserts on setup() arguments with exports left to the scene wiring test, a typed constant array of packed arrays that reads back garbage, and a Slider that ends a drag on hide without drag_ended."
metadata:
  node_type: memory
  type: project
  parent: project_godot_engine_patterns
---

The GDScript idioms Volley writes its engine code with, and the language quirks they route around. Descend here when structuring a script. Its leaves and rules:

- [[project_godot_interface_via_effect_pattern]]: Volley's interface-contract idiom uses the effect system's `assert(false, "must override")` base-method pattern.
- [[feedback_read_autoloads_directly]]: new code reads autoloads by global name, no injection seam (tests/TESTING.md).
- Clustered `@export` tunables follow volley's `BEST_PRACTICES.md`: `@export_group` for values one node owns, a `Resource` with a `.tres` when they are shared, swapped as a set or saved.
- Every `@export` is a scene wire, and `tests/smoke/test_scene_wiring.gd` checks each one, per volley's `BEST_PRACTICES.md` (No singleton groups). I put `assert` on `setup()` arguments, which nothing else checks, and leave exports to the test. Source: the 2026-12-10 docs change, after an export assert in #1485's tests.
- A `const Array[PackedVector2Array]` built from nested array literals reads back garbage in Godot 4.7.2. I keep such a constant as a plain `Array` of arrays and build each `PackedVector2Array` from it at the read. A test caught it in volley #1638.
- A `Slider` drops its grab on `NOTIFICATION_VISIBILITY_CHANGED` and `NOTIFICATION_EXIT_TREE` without emitting `drag_ended` (`godot/scene/gui/slider.cpp:267-271`, 4.7.2). When I save a slider's value on `drag_ended`, I also save a held drag in `_notification` on those two notifications, so a panel that hides mid-drag keeps the value. Volley PR #1728's volume slider lost it until signals-lifecycle caught it (fix 35c2702).
