---
name: project_art_and_audio_assets
description: "Branch: the game's art and audio assets. Visual work starts from an agreed reference, temporary art is a .tmp.png in its final place, and sounds come from Freesound searches and Turtlebox. Descend here before making, sourcing or placing an image or a sound."
metadata:
  node_type: memory
  type: project
  parent: trunk_volley
---

The game's art and audio: how I make an image, where a sound comes from, and what it needs. Descend here before making, sourcing or placing an image or a sound.

**Before I size a background, I read volley's `docs/process/art/tech-pipeline.md`** (Sprites, Backgrounds, Performance budgets), which sets its scale and its memory budget. I measure a background set against that budget by its imported `.ctex` files in `.godot/imported`, counting one format (`s3tc` or `etc2`), because backgrounds import with VRAM compression. Josh, 2026-12-28: "target 2x ?", after I shrank the garden layers of SH-634 (Garden Background Coverage) to 1.25x to fit the budget. I had counted uncompressed RGBA. The set measures 25.7 MB at about 2x. The measuring step is my reading, not his words.

Its leaves:

- [[feedback_visual_work_starts_from_reference]]: visual work starts from a reference agreed with Josh; I build to it and judge motion from a frame strip. The frames are for checking my own work. Josh judges by playing, from what I tell him to switch on and try.
- [[project_temporary_art]]: the game uses only PNGs; temporary art is `<name>.tmp.png` in its final location, drawn from a `.tmp.svg` beside it.
- [[reference_freesound_search]]: the corrections behind my Freesound searches (every duration, every results page, the `&amp;page=N` link). The `freesound` skill carries the procedure.
- [[reference_turtlebox_audio]]: Turtlebox, a paid source of audio assets, with its terms, the credit it needs and the licence its assets keep, edits included.
