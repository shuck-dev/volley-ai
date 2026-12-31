---
name: code-comments
description: How to write a code comment in any language. One short, plain sentence that stops at the comma. Read before writing or editing any source file, and again before finishing one with new comments in it.
---

# Code comments

Say less. A comment holds what the code and its names leave out.

1. **Fix the code first.** A better name or a smaller function often says it all.
2. **One short sentence, as I would say it out loud.** When it sounds stiff, I read the code again and write a new one.
3. **Stop at the comma.** A clause after it earns its place by giving a unit, a limit, a return value, the reason itself, or what null or an odd value means.
4. **`##` says what the thing is or does, in the code's own names.** Every class header, `@export` and public function has one. It describes this member alone, so it stays true when a caller, the scene or another class changes. A file or class header, `//` in a shader, first says what the thing is or what it is for, before how it looks or is laid out. It names that purpose and leaves its callers out. A tuning detail sits beside the code it tunes.
5. **`#` says why,** where the code would look wrong or surprising to someone careful, such as an engine quirk. It also says what shape some maths draws, since a reader sees only the numbers. In private code and tests, these are the only comments, beside the few words that name a test table's row.

Good ones:

- `## Sam's drawn size in pixels.`
- `## Keeps the save in memory.`
- `## The machine's panel.`
- `## Settles the purchase and empties this item's slot.`
- `## True for a ball in [constant Ball.OUT_REST] that is not temporary.`
- `## The link among the item's direct children, or null when the item needs nothing from the venue.`
- `// Makes the soul counter's digits glow.`
- `# Reading one step ahead stops a single frame climbing past the cap.`

`.ci/check_comments.py` enforces the format: full stops, colons, BBCode in `##`, issue references and todos. Its message says what to fix. A line holds up to 100 characters.

**Before I finish a file, I reread each comment I added or moved and cut every word that can go.** What is left still gives its reason and reads whole on its own.

[history.md](history.md) holds where each rule came from. I open it to change a rule.
