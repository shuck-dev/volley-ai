---
name: code-comments
description: Code-comment policy every minion follows when writing code. The code, its names, and its tests carry the meaning; a comment is the rare exception for a WHY the code cannot hold. Read before writing or editing any source file.
---

# Code comments

Before you write any line of code, read this and `data-driven.md`.

Good code documents itself. The identifiers name what things are, the structure shows what happens, and the tests show what it should do. Reach for those first: a clearer name, a smaller function, an extracted helper, a test that demonstrates the case. When the code carries the meaning there is nothing left for a comment to add, and that is the normal state. Most files carry no comments; that is them working as intended.

A comment earns its place only for a **WHY the code genuinely cannot hold**: a hidden constraint, a workaround for a specific engine quirk, a choice that would look wrong to a careful reader who doesn't know the reason. If a reader of the well-named code could deduce it, or if it belongs in a design or tech doc, let one of those carry it instead.

## A comment lives on the line it explains

A comment sits on the thing it explains: a `##` directly above a declaration, or a `#` on or directly above the line it is about, with no blank line between the comment and its line. A `#` and the line it explains start their own step: leave a blank line above the comment, unless it is the first line in its block. A documented top-level member is the exception: it starts its own block, so leave a blank line above its `##` (none needed as the first member under an `@export_group`). `.ci/check_gd_spacing.py` enforces that one.

When a comment has nowhere to sit, that is the signal to read: it wants to explain a whole block from above a blank line, which means the block wants a name. Make it a named function and the name carries what the comment was reaching for.

## The two comment kinds

`##` is Godot's documentation comment; it attaches to the declaration directly below and surfaces in the editor. Same bar: one line naming a non-obvious WHY for that declaration, kept adjacent (a blank line breaks the attachment). One line per declaration; a WHY that needs a paragraph is a doc, not a docstring.

Only the public surface takes one: the class, its public methods, its signals, its exported and public variables.

The class docstring (the file doc under `extends`) is at most two lines, and exists only to explain what the code cannot: why the class is shaped the way it is, a constraint, a choice a careful reader would question. If it restates what the class name and code already say ("A panel that shows the shop", "Handles ball physics"), it should not exist; most classes need none. Josh, 2026-11-30: "file docs should be no more than two lines, and only exist to explain, if it reiterates stuff already in the code it should not exist." A private member is read by whoever is already reading the body, so its name is the whole explanation. Leading an underscore-prefixed function or variable with a `##` documents an API nobody can call.

`#` is an inline comment, same bar again: a single line, only for the WHY the code can't hold, on or directly above the line it explains. A private function body is the place this is least likely to be earned: signal handlers and helpers get the explanation from their names, and the reason they exist belongs to the public entry that reaches them.

## Test files document themselves

A test needs no comments. The file name, the `test_*` function name, and the assertion messages already say what is under test and what should hold, so a test file and its support stubs carry no header docstring, no per-test explanation, and no `# --- group ---` dividers. If a test seems to need a comment to be understood, the test name or the test itself is what to fix.

## Let the code carry it instead of commenting

- **What the code does** is the identifiers' job; a `#` restating the line below is the line restated.
- **Why it exists, who calls it, what task it is for** lives in the PR and the issue, not the code; it rots the moment a caller changes.
- **Grouping a file into sections** (`# === Public API ===`, `# --- group ---`) means the file wants splitting, or the names want to do the grouping.

## Length and TODOs

One line, always. A WHY that needs more is a doc, linked from the PR, not from the code. The rule holds in every language: GDScript, Python, shell and YAML. A block is two lines at most, and two is not usual; a file header is two or fewer as standard, three if justified. Each line holds whole sentences of at most 100 characters, and no sentence splits across lines. Clauses join with full stops and commas, so two thoughts become two short sentences, and a semicolon appears only inside a code span. A line past 100 characters holds one sentence, so two long sentences take a line each. `.ci/check_comments.py` enforces all three in the volley repo. TODOs are `todo: SH-XX <what>`, lowercase, with the issue id; never bare, never shouty.

## The pull to resist

The urge to add a comment is usually the urge to show the thinking, to explain the approach or prove the work was careful, the same over-production reflex behind long commit messages and sectioned PR bodies. The next reader wants the clear code, not the narration. So spend the urge on a better name, a smaller function, or a test, and write nothing.

## What this skill replaces

Memory rule `feedback_comment_style.md` and the comment section of `CLAUDE.md` describe the same policy; this skill is the standard version minions read before writing code.
