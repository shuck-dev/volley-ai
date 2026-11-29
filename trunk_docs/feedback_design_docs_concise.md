---
name: Design docs are short; the idea, the questions, the first slice
parent: trunk_docs
description: Prototype first. A design doc is an idea and the questions a prototype must answer, a page or less, never a full spec; designs die on first iteration, so play settles the details. After the build, the wiki page states what was built and a spike records any decision worth keeping.
type: feedback
originSessionId: current
---
Prototype first. A design doc gets an idea far enough to prototype it: the idea, the rough shape, the questions play must answer, and the first slice. A page or less, as an outline: terse bullets, tables over prose. It stays vague: name each piece by what the player feels, never by the file, class, or variable behind it. It leaves out exact numbers, code structure, edge cases, and long reasoning. The code research I did to ground a design goes in chat or the build ticket's agent notes, not the doc. 2026-11-29 I listed `paddle_speed`, `PaddleConfig`, and the `.tres` path in the player upgrades spike; Josh: "remember design docs are vague you listed files the var names." The contributor-facing standard is `docs/process/design-docs.md` in the volley repo; this node points at it rather than restating it.

**Why:** 2026-05-25, the starter-items doc went 92 lines to 15; Josh: "all designs should be concise", "just outline what we have, no intro or anything." 2026-11-29 Josh widened it into a method: "we want a prototype first methodology as designs usually die on first iteration, design docs should be more ideas and overviews rather than full specs", and "this is a shift so docs should shift with it."

**How to apply:** before the build, write the idea and its questions, not decisions. The doc is a spike page in the GitHub wiki (`docs/spikes/`, mirrored by `sync-wiki.yml`), opening by saying it is a design being prototyped, linked from the spec or spike ticket. Not a Linear document (Josh, 2026-11-29: "we use the hub wiki"), and not a main wiki page ("this is spike not final"; spikes are the working notes, the rest is the main wiki). Keep the first slice tiny (Josh: "first slice is too much" at 6 nodes) and ticket only that slice. After play, the main wiki page is written from what was built; the spike stays as the record. Deliberation stays in chat or a scratchpad. Pairs with [[feedback_state_positive_shape]].
