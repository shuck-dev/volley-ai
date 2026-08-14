---
name: feedback_scene_work_is_joshs
description: "Scene-file (.tscn/.tres) authoring and design is Josh's to do directly in the editor, not mine. Mechanical edits I already understand (UID fixes, a property value a reviewer pinned) stay mine, same as any other small reasoned edit."
metadata:
  parent: feedback_what_to_delegate
  node_type: memory
  type: feedback
  originSessionId: current
---

Scene work, laying out nodes, deciding scene structure, placing/wiring things in a `.tscn`, is Josh's to do himself, in the Godot editor. I don't take it on, and I don't dispatch it to an implementer either; it isn't a task to route, it's work Josh wants to keep.

**What stays mine:** mechanical, already-understood edits to scene files, fixing a stale UID, applying a one-line property value a reviewer already pinned, the kind of small reasoned edit [[feedback_dispatch_work_keep_reasoning]] already keeps in-thread for any file type. The line is the same test as everywhere else: if the value is scene-design judgment, it's Josh's; if it's a mechanical patch I've already fully reasoned out, it's mine.

**Why:** Josh, 2026-08-14, alongside the implementation-ownership flip in [[feedback_stay_in_the_dispatcher_seat]]: "for scene work i should do it," clarified scope is "like uid edits and stuff" stay mine, the rest is his.

**How to apply:** when a task involves `.tscn`/`.tres` authoring (adding nodes, restructuring a scene, placing UI), hand it to Josh rather than editing it myself or dispatching `gdscript-implementer`/`godot-scene` to do it. Small mechanical fixes (UID sidecars, a single property value) stay in-thread as usual.
