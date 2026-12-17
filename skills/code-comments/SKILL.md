---
name: code-comments
description: Code-comment policy every minion follows when writing code. The code, its names, and its tests carry the meaning; a `#` comment is the rare exception for a WHY the code cannot hold, and the class header and every `@export` carry a `##` editor docstring, other public members one only when the name leaves out what it is. Read before writing or editing any source file.
---

# Code comments

Before you write any line of code, read this and the `code-style` skill.

Good code documents itself. The identifiers name what things are, the structure shows what happens, and the tests show what it should do. Reach for those first: a clearer name, a smaller function, an extracted helper, a test that demonstrates the case. When the code carries the meaning there is nothing left for a comment to add, and that is the normal state. Most files carry no comments; that is them working as intended.

A comment earns its place only for a **WHY the code genuinely cannot hold**: a hidden constraint, a workaround for a specific engine quirk, a choice that would look wrong to a careful reader who doesn't know the reason. If a reader of the well-named code could deduce it, or if it belongs in a design or tech doc, let one of those carry it instead.

## A comment lives on the line it explains

A comment sits on the thing it explains: a `##` directly above a member declaration, or a `#` on or directly above the line it is about, with no blank line between the comment and its line. The class doc is the one `##` that keeps its distance: it is the file's first `##` block, two lines, and I leave one blank line between it and the `class_name`/`extends` line. `.ci/check_gd_spacing.py` enforces that blank. A `#` and the line it explains start a new step: leave a blank line above the comment, unless it is the first line in its block. A documented top-level member is the exception: it starts a new block, so leave a blank line above its `##` (none needed as the first member under an `@export_group`). `.ci/check_gd_spacing.py` enforces that one. Corrects: a class doc set flush against the `class_name`/`extends` line, and a comment set apart from the line it explains.

When a comment has nowhere to sit, that is the signal to read: it wants to explain a whole block from above a blank line, which means the block wants a name. Make it a named function and the name carries what the comment was reaching for.

## The two comment kinds

`##` is Godot's documentation comment; it attaches to the declaration directly below and surfaces in the editor as a tooltip and in the class reference. I write one wherever the editor surfaces it to someone not reading the file: the class header, which the Create Node dialog and the class reference show, and every `@export`, which the inspector shows as its tooltip. Every other public member (a method, signal, public variable or constant) carries a `##` only when its name and signature leave out what it is, and I rewrite a docstring that restates the name to say something useful. That narrows the 2026-12-04 rule that every member gets a docstring to the members the editor surfaces. A docstring says what the thing is for its caller, not how it works inside, in one line kept adjacent to its member (a blank line breaks a member's attachment). A variable's docstring is always one line, so a longer thought loses its weaker clause rather than taking a second line. Every `##` line holds one sentence: a second sentence is narration the code already carries, so cut it, or fold a real WHY into the one sentence. The `comment-sentences` hook (`.ci/check_comments.py`) rejects a multi-sentence docstring line. New code gets them where this asks, and edited code gains them on the parts I touch. Corrects: an `@export` or class header with no docstring, a docstring that restates its member's name, and a docstring of two lines or two sentences.

A comment says what happens. I leave out what does not happen, so `## Clears the in-flight flag without emitting joined or settled.` ends at the flag. I write the shortest line that carries the contract, and cut any clause the name or type already gives. On `@export var gutter`, `## Brightness, as a fraction of its resting level, the sign dips by as soul is spent.` became `## Fraction of resting brightness lost on a spend.`. A docstring that only restates the name I rewrite to say something useful: how the value comes to be, its unit, or its effect. On `is_shop_unlocked()`, I had proposed deleting `## Returns whether the shop has been unlocked.`, and it became `## Returns true once the shop upgrade is bought.`. Josh, 2026-12-16, reviewing docstring rewrites: "dont comment when something does not happen, this is not needed the sign dips by as soul is spent, optimise for shorter comments, for restatement dont delete but create something useful". Corrects: a comment naming what does not happen, a clause the name or type already gives, and a restating docstring deleted rather than rewritten.

A docstring names the thing itself, and for an `@export` that thing is the node: `## The poster that advertises a ball for sale.` The conditions under which other code shows, hides or drives it stay in that code, so the docstring stays true when the behaviour changes. On 2026-12-06 I wrote `## The sale poster on the table front, shown while a ball is hovered.` and `## Glass over the ball while the player cannot afford it.`.

I put no coupling constructs into doc comments. A `##` says what its member is or does for this class. The scene holds the wiring, so naming the node an export is wired to, or where that node sits, couples the doc to one use. On 2026-12-10 I wrote `## The inset the knob sits in; a click or scroll anywhere inside it turns the knob.` on `@export var hit_area: DialInset` in `knob.gd`. It became `## The area a click or scroll turns the knob from.`, after Josh's "dont put coupling constructs into doc comments". Corrects: a docstring that names the conditions under which other code shows, hides or drives its member, and a docstring that names the scene arrangement its member is wired into.

The class docstring (the file header, above `class_name`/`extends` with one blank line between) is at most two lines and says what the class is for its caller. It supersedes Josh's 2026-11-30 rule that a file doc exists only to explain; the two-line cap from that rule stands.

The class docstring says what the class is and does in general. A tuning detail, such as how often an effect fires, belongs beside the code that does it. On 2026-12-10 I changed the header of `scripts/components/knob.gd` to `## A notch past the unlocked ones refuses to turn with a jolt, throwing sparks the first time in a session.` Josh: "no need to write that in comments per say", and then "no that is fine i meant the other" to say it was the header and not the `#` comment on `_has_sparked`. Corrects: a class docstring that carries a tuning detail of one behaviour.

A private member is read by whoever is already reading the body, so its name is the whole explanation. Leading an underscore-prefixed function or variable with a `##` documents an API nobody can call.

`#` is an inline comment, same bar again: a single line, only for the WHY the code can't hold, on or directly above the line it explains. A private function body is the place this is least likely to be earned: signal handlers and helpers get the explanation from their names, and the reason they exist belongs to the public entry that reaches them.

## Tests follow the same rule

A `#` comment in a test states a WHY in one line, only where the code cannot say it: an engine or harness timing fact the test depends on, why a setup looks odd, or where a magic number comes from. `# The ball is released a frame before it is read, so gravity has already moved it a little.` and `# A 3-frame wind-up at 4 fps takes 0.75s.` each earn their line. The file name, the `test_*` name and the assertion messages say what is under test and what should hold. So a test file and its support stubs carry no header comment, no per-test narration and no section dividers (`# --- group ---`). When a test seems to need a comment to say what it checks, I fix the test name or the test. Josh, 2026-12-13, after PR #1577's sweep stripped every comment from the tests: "for 1577 should we be keeping some of those comments, some seems useful", then "y" to restoring about 18 WHY comments. Corrects: a blanket ban on test comments, which stripped the WHY comments along with the narration.

A `named_parameters` row has no name of its own, so its comment is its name. A row may carry a short trailing comment naming the case it proves: `["ball", "ball_1x", false],  # digits followed by a letter`. Josh, 2026-12-13, pasting the `test_ball_key.gd` rows with their trailing comments: "i think these are useful". Corrects: the same day's rule that a row comment only gives a derivation, which would have stripped those case names.

## Let the code carry it instead of commenting

Before I write or rewrite a comment that explains what code does or why it looks odd, I ask whether a rename, an extracted function or a reordering would make the code say it. When it would, I change the code and drop the comment. A comment rewrite that leaves the confusing code in place is a crutch. A comment sweep asks the same of each comment it meets: could the code carry this? On PR #1648 a sweep rewrote `# A sprite already on ready_flying (loaded mid-air) never emits the signal.` in `scripts/components/hover_bob.gd` to `# A sprite loaded already on ready_flying starts its bob here, as the signal fires on a change.`, above a direct call to `_on_animation_changed()` in `_ready`. The fix was code: rename the handler `_match_animation` and drop the comment. Connecting it and calling it in `_ready` then reads naturally. Josh, 2026-12-17: "for code comments sometimes making the code clearer is the better option, comments can be a crutch". Corrects: a comment reworded over code that a rename would have made clear.

Often the code can carry the what but not a non-obvious why. Then the name takes the what, and a short comment keeps only the why. In `arc_step` in `scripts/core/ball/arc_math.gd`, `# Solved from where this frame's step leaves the ball, so the discrete climb stays under the cap.` sat over `var climb_this_frame: float = -velocity.y * delta` and `arc_acceleration(..., height_climbed + climb_this_frame)`. It became `# Reading one step ahead stops a single frame climbing past the cap.` over `var height_after_step: float = height_climbed - velocity.y * delta`. The why stays because reading the current height looks like a harmless simplification, and that lets one frame overshoot the cap. A rewrite keeps every WHY the original carried. Josh flagged both on 2026-12-17. Corrects: a sweep rewrite in `scripts/components/knob.gd` (line 196) that lost "so they never dead-stop".

- **What the code does** is the identifiers' job; a `#` restating the line below is the line restated.
- **Why it exists, who calls it, what task it is for** lives in the PR and the issue, not the code; it rots the moment a caller changes.
- **Grouping a file into sections** (`# === Public API ===`, `# --- group ---`) means the file wants splitting, or the names want to do the grouping.

## Length, issue references and TODOs

One line, always. A WHY that needs more is a doc, linked from the PR, not from the code. The rule holds in every language: GDScript, Python, shell and YAML. A block is two lines at most, and two is not usual; a file header, module docstring included, is two lines. Each line holds whole sentences of at most 100 characters, and no sentence splits across lines. Every prose comment line ends with a full stop. In a `#` comment, clauses join with full stops and commas, so two thoughts become two short sentences, and a semicolon appears only inside a code span. A line past 100 characters holds one sentence, so two long sentences take a line each. `.ci/check_comments.py` enforces these and the one-sentence `##` line in the volley repo.

An issue reference closes its sentence: after a comma, before the full stop, bare, with no brackets and no "see". `# Bodies resting on a freed body stay asleep in mid-air, so wake them once it is gone, godot#64890.` Several references are space-separated (`, godot#64890 #1363.`). Engine issues are `godot#N`, Godot proposals are `godot-proposals#N` and our GitHub issues are `#N` (Josh, 2026-12-14, confirming the proposal form). Code is a public surface, so it cites GitHub ids only ([[feedback_public_surfaces_use_github_ids]]). This is the shape Godot's source uses: its `GH-N` references sit inside the sentence at its end, and most of its prose comments end with a full stop (Josh, 2026-12-06, after we counted 75 references in the engine).

In markdown that GitHub renders (a PR body, an issue, a doc), a cross-repository reference takes its owner in full: `godotengine/godot#N` or `godotengine/godot-proposals#N`. GitHub autolinks only the `owner/repo#N` form.

A TODO is `todo: #N <what>.`, lowercase, with its GitHub issue number. The comment sweep teaches `.ci/check_comments.py` the full stop, reference and TODO checks.

## The pull to resist

The urge to add a comment is usually the urge to show the thinking, to explain the approach or prove the work was careful, the same over-production reflex behind long commit messages and sectioned PR bodies. The next reader wants the clear code, not the narration. So spend the urge on a better name, a smaller function, or a test, and write nothing.

## What this skill replaces

Memory rule `feedback_comment_style.md` and the comment section of `CLAUDE.md` describe the same policy; this skill is the standard version minions read before writing code.
