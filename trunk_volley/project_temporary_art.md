---
name: project_temporary_art
description: "Temporary art is SVG or PNG, and I can make it myself: when a feature needs an icon, sprite, or UI mark that has no drawn art yet, I author a simple one rather than waiting or borrowing an unrelated asset. Recorded in docs/process/art/tech-pipeline.md. FIRES when a feature needs art that does not exist."
metadata:
  parent: trunk_volley
  node_type: memory
  type: project
---

When a feature needs art that does not exist yet, I make temporary art: a simple, flat SVG or PNG, placed where the final asset will live and named for what it is, so the drawn version replaces it file for file. The project-facing rule is in `docs/process/art/tech-pipeline.md`, under Sprites, Temporary art.

**Why:** 2026-11-29, building upgrade icons for SH-620, I was about to use the Godot `icon.svg` as a stand-in. Josh: "write somewhere all temp art is svg to png which you can add."

**How to apply:** author the SVG directly (plain shapes, the game's palette where known), import it, and say in the PR that it is temporary art. The bible's "no placeholder ships" still holds for release.
