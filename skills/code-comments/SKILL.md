---
name: code-comments
description: How to write a code comment in any language. One short, plain sentence that stops at the comma. Read before writing or editing any source file, and again before finishing one with new comments in it.
---

# Code comments

Say less. A comment holds only what the code and its names cannot.

1. **Fix the name first.** If a better name would say it, rename and write nothing.
2. **One short sentence, as I would say it out loud.** If it sounds stiff, I read the code again and write a new one.
3. **Stop at the comma.** What follows stays only when it gives a unit, a limit, a return value, the reason itself, or what null or an odd value means.
4. **`##` says what the thing is, in the code's own names.** Every class header, `@export` and public function has one. It leaves out how the thing works, who uses it and what does not happen. A tuning detail goes beside the code it tunes, not in the class header.
5. **`#` says why.** It goes only where the code would look wrong or surprising to someone careful, such as an engine quirk. It may also say what shape some maths draws, since a reader cannot see it. Private code and tests get nothing else.

| Wrote | Better | Why |
|---|---|---|
| The size Sam is drawn at, in pixels on court. | Sam's drawn size in pixels. | Said plainly, the unit needs no clause. |
| Keeps the save in memory, leaving the player's save file untouched. | Keeps the save in memory. | The rest is what does not happen. |
| The machine's panel, seen through the inset. | The machine's panel. | The scene shows where it sits. |
| Settles the purchase and empties this item's slot, keeping its place in the row. | Settles the purchase and empties this item's slot. | The clause explains nothing. |
| The link among the item's direct children, or null when the item needs nothing from the venue. | Unchanged. | The clause says what null means. |

`.ci/check_comments.py` enforces the format: full stops, line length, BBCode in `##`, issue references and todos. Its message says what to fix.

**Before I finish a file, I reread each comment I added or moved and cut every word that can go.** Josh, 2026-12-31: "a lot do comma then unnecessarily addition that does not add any explanation".
