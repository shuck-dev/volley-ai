---
name: project_temporary_art
description: "Temporary art: I draw it as SVG and export it to a @2x PNG (rsvg-convert), committing only the PNG. Same format and import path as final art, so the drawn version is a file swap. Recorded in docs/process/art/tech-pipeline.md. FIRES when a feature needs art that does not exist."
metadata:
  parent: trunk_volley
  node_type: memory
  type: project
---

When a feature needs art that does not exist yet, I make temporary art: a simple, flat SVG, exported to PNG at @2x the logical size with `rsvg-convert -w W -h H in.svg -o out.png`. Only the PNG is committed (the pipeline doc: source files are not committed). It lives where the final asset will and is named for what it is, so the drawn PNG replaces it file for file with the same import settings. The project-facing rule is in `docs/process/art/tech-pipeline.md`, Sprites, Temporary art.

**Why:** 2026-11-29, building upgrade icons for SH-620. Josh: "write somewhere all temp art is svg to png which you can add." I first read that as "SVG or PNG" and committed SVGs, then asked about runtime `DPITexture` for 4K; Josh: "we should be using png then right?" PNG keeps temporary art on the same path as final art, so the @2x rule answers resolution the same way.

**How to apply:** author the SVG in the scratchpad, export at @2x (a 96 px node ships a 192 px PNG), run `godot --headless --import`, reference the PNG by its UID, and say in the PR that it is temporary art. The bible's "no placeholder ships" still holds for release.
