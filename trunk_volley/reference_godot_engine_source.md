---
name: reference_godot_engine_source
description: "The Godot 4.7.2 engine source (/home/josh/gamedev/godot, tag 4.7.2-stable, matching the editor build) and docs (/home/josh/gamedev/godot-docs, branch 4.7) are local, an offline searchable reference for me and minions. Read them to ground engine behaviour; Context7 is the fallback. The godot-reference skill carries the how. An engine bump waits until every committed addon (GUT, gdfxr) supports the new version. FIRES WHEN I am about to state how a Godot node, signal, physics rule or coordinate space behaves, or about to move Volley to a new Godot version."
metadata:
  parent: project_godot_engine_patterns
  node_type: memory
  type: reference
---

**The engine source is local, pinned to the build Volley runs.** `/home/josh/gamedev/godot` sits at tag `4.7.2-stable`, commit `ed1daf0bf`, the hash the 4.7.2 editor build prints in `godot --version`. Class reference for that build: `godot/doc/classes/<Class>.xml`. The manual is at `/home/josh/gamedev/godot-docs` (branch `4.7`), kept as an offline searchable reference for me and every minion, OpenCode ones included; Context7 is the fallback. How to search it lives in the `godot-reference` skill, which the Godot-facing agents load.

**Why:** 2026-12-04, Context7 could not say whether physics compares positions across canvas layers; one grep of `scene/main/canvas_item.cpp:176` did (global transforms stop at the CanvasLayer). Josh had the source cloned for that kind of grounding and kept the docs too: "leave that as an offline searchable ref for you and minions".

**How to apply:** before stating engine behaviour, read the source or class XML and cite `path:line`; an unread claim is a guess and says so. On an engine upgrade, move the source to the new tag and the docs to the matching branch, and update the skill and this node. The Arch `godot` package stays pinned (`IgnorePkg = godot` in `/etc/pacman.conf`); the skill's upgrade path tests a side-by-side binary first and moves the system editor with Josh's one-off `sudo pacman -S godot`. Josh, 2026-12-06, when I nearly suggested dropping the pin during the SH-636 4.7.2 upgrade: "we want to pin the version so system upgrades dont change it".

**An engine bump waits on the addons.** I move Volley to a new Godot version only once every addon committed in `addons/` supports it: GUT and gdfxr today. I check that support first, before the side-by-side test or any version edit. Josh, 2026-12-13: "also for godot to update the addons must support it". That day a version scan found 4.8-stable out. The project, CI (`GODOT_VERSION` in `test.yml`, `publish.yml` and `release.yml`) and the export templates sat on 4.7.2. A monthly scheduled workflow, in progress on the `ci/version-check` branch, reports Godot as ready or blocked by addon support.
