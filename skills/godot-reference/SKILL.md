---
name: godot-reference
description: Where the Godot engine source and docs live locally, pinned to the engine Volley runs, and how to use them. Read before stating or relying on how a Godot class, node, signal, physics rule or coordinate space behaves.
---

# Godot reference

Volley runs Godot **4.7.2-stable** (build `ed1daf0bf`). Two read-only checkouts match it, searchable offline:

- **Engine source:** `/home/josh/gamedev/godot`, tag `4.7.2-stable`, the exact commit the editor binary was built from.
- **Docs:** `/home/josh/gamedev/godot-docs`, branch `4.7`.

## What to read for what

- **A class's API** (properties, methods, signals, defaults): `godot/doc/classes/<Class>.xml`, the class reference for this exact build.
- **What the engine actually does** when the docs are silent or a behaviour surprises: the C++ under `godot/scene/` (`scene/2d`, `scene/gui`, `scene/main/viewport.cpp`, `scene/main/canvas_item.cpp`, `scene/main/canvas_layer.cpp`), `godot/servers/` (physics and rendering servers), and `godot/modules/gdscript/` for the language.
- **How something is meant to be used** (tutorials, coordinate systems, physics, UI, input): `godot-docs/tutorials/` (for example `tutorials/2d/`, `tutorials/physics/`, `tutorials/ui/`, `tutorials/inputs/`) and `godot-docs/engine_details/architecture/`.
- **Context7** (`/websites/godotengine_en_stable`) is the fallback for anything beyond the two checkouts. It tracks the stable docs rather than 4.7 exactly.
- **2D shaders to learn from:** `volley-ai/references/godot-shaders-2d.jsonl`, a catalogue of godotshaders.com's `canvas_item` shaders, searched and rebuilt with `python3 -I volley-ai/scripts/shaders/godot_shaders.py query <words>` or `refresh`. Each is a reference for a shader we write ourselves, and its `reuse` field says whether lines may carry over. The `reference_godot_shaders_2d` memory node has the licence rule.

## How to use it

- **Ground engine claims here before stating them,** and cite `path:line`. A claim about engine behaviour that was not read from the source or docs is a guess; say so.
- **Search narrowly.** The source is large: grep inside the one directory that owns the subject (`rg -n "follow_viewport" godot/scene/main`), not the whole tree.
- **Read only.** Never edit, build or commit in either checkout.
- **On an engine upgrade,** move the source to the new tag and the docs to the matching branch, and update the version line above.
  - **Addon support comes first.** Volley moves to a new Godot version only once every addon committed in `addons/` supports it: GUT and gdfxr today. I check each addon's support for the new version before anything else moves. Josh, 2026-12-13: "also for godot to update the addons must support it".
  - **The system package stays pinned.** `/etc/pacman.conf` holds `IgnorePkg = godot`, so a system upgrade leaves the editor version where it is. The pin is deliberate and stays in place.
  - **Before the upgrade PR merges,** test the new version side by side: unpack its binary under `~/.local/opt/godot-<version>/` and put a `bin/godot` shim for it first on `PATH`. The system editor stays untouched.
  - **Once the upgrade PR merges,** Josh moves the system editor with a one-off `sudo pacman -S godot`. That install overrides `IgnorePkg` for this one install and leaves the pin in place. It needs sudo, so I hand Josh the command.
