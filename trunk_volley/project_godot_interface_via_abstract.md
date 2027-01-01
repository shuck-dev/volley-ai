---
name: project_godot_interface_via_abstract
description: "Volley writes an interface contract as an `@abstract class_name` whose contract methods are `@abstract func` with no body, and each subclass extends it and implements them. Godot 4.5 added the annotation. PaddleAIController and SoulMoteInstance are the worked examples. FIRES WHEN a design wants an interface, or a subclass override silently shadows base behaviour."
metadata:
  node_type: memory
  type: project
  parent: project_gdscript_idioms
  originSessionId: e473c2e1-e0c5-42cf-be21-266863354c95
---

**I write an interface contract as an `@abstract` class.** The base is an `@abstract class_name`, and each contract method is an `@abstract func` with no body. Each subclass extends the base and implements every abstract method. Godot refuses to instantiate an abstract class, and a class that leaves an abstract method unimplemented must be marked `@abstract` itself. The annotation arrived in Godot 4.5 (`godot-docs/tutorials/scripting/gdscript/gdscript_basics.rst:2182-2185`), and the parser registers it at `godot/modules/gdscript/gdscript_parser.cpp:149`.

Two examples on volley main:

- `PaddleAIController` (`scripts/core/paddle/ai/paddle_ai_controller.gd:1,51,53`) declares `_court_side_sign()` and `_get_paddle_speed()` abstract. `AutoplayController` and `PartnerAIController` implement them. `AutoplayController` keeps that name until the Helping Hand issue merges ([[project_player_is_the_hand]]).
- `SoulMoteInstance` (`scripts/entities/effects/soul_mote_instance.gd:3,23`) declares `arrival_time()`, `position_at()` and the other per-flight methods abstract. `SoulMoteFlight` and `SteeredSoulMoteFlight` implement them.

```gdscript
@abstract class_name PaddleAIController
extends Node

@abstract func _court_side_sign() -> float

@abstract func _get_paddle_speed() -> float
```

`Paddle` is a concrete base class, not an interface; verified 2026-06-10 in code and git history.

Anti-pattern it guards: a base putting real behaviour in a Godot lifecycle method (`_ready`, `_physics_process`) that a subclass override SILENTLY shadows, dropping the base behaviour with no error. The PlayerPaddle FSM bug was this.

**History.** Until 2026-08-02 the contract idiom was the effect system: a base `Resource` such as `Outcome` declared each contract method with `assert(false, "must be overridden")`, and `StatOutcome` and its siblings implemented it. Volley #1196 deleted the effect system and `Stats`, and `@abstract` carries the contract now. Josh, 2026-06-10: "godot does not have actual interfaces, but the effect system is the pattern for that."
