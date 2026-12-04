---
name: reference_godot_engine_source
description: "The Godot 4.6.3 engine source is checked out at /home/josh/gamedev/godot, tag 4.6.3-stable, matching the editor build. Read it (and doc/classes/*.xml) to ground engine behaviour; use Context7 for the manual. The godot-reference skill carries the how. FIRES WHEN I am about to state how a Godot node, signal, physics rule or coordinate space behaves."
metadata:
  parent: project_godot_engine_patterns
  node_type: memory
  type: reference
---

**The engine source is local, pinned to the build Volley runs.** `/home/josh/gamedev/godot` sits at tag `4.6.3-stable`, commit `35e80b3a8`, the same hash `godot --version` prints. Class reference for that build: `godot/doc/classes/<Class>.xml`. The manual comes through Context7; a local docs checkout was tried and dropped as redundant with it. How to search it lives in the `godot-reference` skill, which the Godot-facing agents load.

**Why:** 2026-12-04, Context7 could not say whether physics compares positions across canvas layers; one grep of `scene/main/canvas_item.cpp:176` did (global transforms stop at the CanvasLayer). Josh had the source cloned for that kind of grounding and asked whether the docs were also needed: "yes drop docs".

**How to apply:** before stating engine behaviour, read the source or class XML and cite `path:line`; an unread claim is a guess and says so. On an engine upgrade, move the checkout to the new tag and update the skill and this node.
