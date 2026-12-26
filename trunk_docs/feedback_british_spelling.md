---
name: Volley uses plain British spelling with -ise
parent: trunk_docs
description: I write plain British spelling with -ise (colour, centre, behaviour, grey, analyse, catalogue, serialise, initialise) in player-facing copy, docs, comments and our own identifiers. Godot API names keep the engine's spelling (Color, get_center).
node_type: memory
type: feedback
originSessionId: current
---
I write plain British spelling with -ise, not Oxford -ize: "colour", "centre", "behaviour", "grey", "analyse", "catalogue", "serialise", "initialise". It covers player-facing copy, docs, comments and our own identifiers. Godot API names keep the engine's spelling, so I write `@export var colour := Color.WHITE` and call `get_center()`.

**Why:** 2026-12-08, Josh renamed the catalog to catalogue ("also british spelling"). The sweep in PR #1461 renamed our American identifiers. PR #1462 adds CI enforcement: a generated `.ci/dictionary_en_gb.txt`, from codespell's Oxford dictionary with -ize flipped to -ise, feeds a codespell pass over `.md` and the full-words check.

**How to apply:** the rule lives in `voice-technical` (Plain British spelling, with -ise), which `voice-copy` and `voice-personal` share, and in `code-style` for names. The `copy-reviewer` checks player text for it.
