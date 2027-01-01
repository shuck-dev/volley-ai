---
name: code-style
description: Pre-push checklist for implementer and reviewer agents. CODE_STYLE.md and BEST_PRACTICES.md (in the volley repo) are the source of truth for the core conventions in volley and volley-ai alike; this skill adds the rules that live outside them. Skim before declaring done.
---

# Code style

Read `CODE_STYLE.md` and `BEST_PRACTICES.md` at the root of the volley repo
first. They are the source of truth, each with an "All code" section that holds
in every language and a "GDScript" one. `CODE_STYLE.md` covers how code reads:
blank line before every `if`, full-word names, descriptive variable names,
one-line WHY-only comments, method order. `BEST_PRACTICES.md` covers how code is
built: `@export` over `@onready` for child nodes, tunables-live-in-data
(`Resource` subclass once a cluster forms), no singleton groups. Do not
duplicate those rules here, with one deliberate exception: full words, restated
below because it is the one agents break most. If this skill and either file
ever disagree, the file wins and this skill needs fixing.

The same two files govern the code in volley-ai: its scripts, hooks and plugins.
volley-ai keeps its own copies of volley's checkers in `scripts/lint/`:
`check_full_words.py`, `check_comments.py` and `check_gd_spacing.py`, with
`dictionary_en_gb.txt`, `codespellrc` and `ruff.toml`. Its lefthook calls them
directly. The copies read JavaScript as well, and I edit them in volley-ai.
Josh, 2026-12-13: "volley ai should have same code style rules", and "they are
different repos so its fine to copy the ci".

This skill covers what those files do not, and reinforces the one rule agents break most.

The `code-style-skill-gate` hook holds every Edit or Write of a `.gd`, `.gdshader`
or `.gdshaderinc` file until this skill and `code-comments` have each loaded in the
last hour. A `.tscn` needs only this one. The dispatcher loads them with the Skill
tool. A subagent stamps the gate by reading each `SKILL.md` with Read. Each agent
loads them for itself, so a dispatcher's load does not open the gate for a minion.

## A tripped limit names a cause

A limit tripping is a signal about a cause. The limits are a gdlint cap
(`max-returns`, `max-file-lines`, `max-public-methods`), a length cap on an
issue or a comment, and a check that fails in CI but passed locally. Before the
minimal fix, I name what caused the trip and whether a greater problem sits
under it. When that problem is in reach, I fix it in the same PR, except a folder
split, which gets its own (A folder splits from 3 files). When it is
out of reach, I point it at an issue for later. Squeezing under the limit is the
symptom fix: a helper added only to drop a return count, a file packed to the
line cap. When a reviewer suggested splitting that code and I declined, I
re-weigh the suggestion first. Josh, 2026-12-17: "make sure when you hit a limit
that you dont just fix it but think about what caused it and whether there is a
greater problem that could be fixed now or later". Corrects: on PR #1649 a
helper got `predict_path_arrival` under `max-returns` when the cause was a
60-line, 9-parameter, two-mode function a reviewer had flagged for a split
([[feedback_a_tripped_limit_names_its_cause]]).

The 400-line file cap covers Python as well as GDScript, tests included, in
volley and volley-ai. I split a file at the cap on a responsibility, so each new
file holds one job. Josh, 2026-12-21: "400 limit should apply to py too".

## A folder splits from 3 files

In volley, 10 direct files is the hard limit on a folder. Below it, I can move files
into a subfolder as soon as 3 cohesive files share a subject. `CODE_STYLE.md` (Folder
layout) holds both numbers. Josh, 2026-12-27: "the rule is soft move can occur on 3
while hard limit is 10". My reading, not Josh's words: between 3 and 10 the move is a
judgement call, made on whether the files share a clear subject, such as mirroring a
`scripts/` folder ([[feedback_folder_splits_from_3_files]]).

When a new file would take a folder over 10, I move the files that share a subject into
a subfolder. Placing a file somewhere else so that the count fits is a sidestep, the
folder form of squeezing under a limit (A tripped limit names a cause). Josh, 2026-12-31:
"yes sub the other is trying to sidestep". The general rule is my reading, not Josh's
words. Corrects: `hud.tscn` proposed for `scenes/` so that `scenes/hud` would land on
exactly 10 files.

The split goes in its own `chore/<slug>` PR off main, with no issue. It merges first, and
then I merge main into the feature branch. A new file that goes into a subfolder that
already exists stays in the feature PR. Josh, 2027-01-01: "next time do a subfolder as a
chore pr instead of in same". The no-issue rule, the merge order and the new-file case are
my reading, not Josh's words. Corrects: icon moves that made up most of the changed files
in #1908 (feat!: let Sam play alone first).

## Assert setup arguments, not exports

`tests/smoke/test_scene_wiring.gd` checks every exported node or resource
reference in each root scene and fails on a null one outside the `Optional` group.
So an `@export` takes no `assert(node != null)`. Asserts belong on `setup()`
arguments, which nothing else checks. `BEST_PRACTICES.md` (No singleton groups,
Every export is a scene wire) is the source.

## An object derives its own state

When an object's fields follow from its inputs, I give it an `_init` that
takes the inputs and derives the rest. I build it whole in one `.new()` call.
Setting fields one by one after `.new()` leaves a reader to cross-check each
assignment by eye. The `code-quality` reviewer flags it (Construction and
derived state). Corrects: `JoinEase` in `court_drop_target.gd` on PR #1641, and
the soul `Mote` on PR #1663 (2026-12-18), each filled field by field after
`.new()`.

## A question about state goes to its owner

I put a check on the object that owns the state it reads, and callers ask that
object. Before I write a helper, I grep the owner for the same check, inline code
included. Josh, 2026-12-23, on PR #1780: "why not get this from a manager?".
Corrects: a stack check on `FetchPlanner`, passed `BallTracker`'s numbers while
`BallTracker` made the same check inline (now `BallTracker.is_on_stack`), and a
second landing countdown beside the mote field's on PR #1668.

## Full words, no abbreviations

Spell every word out, in identifiers and in prose. `paddle_velocity`, not `pdl_vel`;
`current_state`, not `cur_st`; `configuration`, not `config` in a name you are coining;
`button`, not `btn`; `position`, not `pos`; `reference`, not `ref`; `temporary`, not `tmp`.
The extra letters cost nothing to type and save the next reader the guess.

The allowed shortlist is closed: `id`, `url`, `ui`, `ms`. Nothing joins it. When you catch
yourself shortening a word to save space, that is the signal to write it out. This applies to
variable, function, and file names, to comments, and to the prose in design docs and PR bodies.
A reviewer who sees a coined abbreviation flags it.

Single letters are abbreviations. I give every variable in our own code a full-word name, in any
language. That covers loop indexes (`for index in range(count)`), lambda and arrow parameters
(`balls.filter(func(ball): return ball.visible)`) and GUT parameter rows. A parameter row is
`row`, read by column name (`row.time_to_contact`). The shortlist holds no single letter.
Josh, 2026-12-12: "no single letter vars". Corrects: a new unit test that named its GUT parameter
row `p`, as the `test` skill's example taught, and hook code the same day that used `t`, `i`, `c`,
`m`, `p` and `n`.

## A calculation is named for the calculation

I name code that calculates or predicts something for the calculation (prediction, estimate,
plan), not for the thing it models. Its tests say what they predict. A reader never mistakes a
model for the live object. This sharpens `CODE_STYLE.md` (Descriptive variable names) for classes,
functions and tests. Josh, 2026-12-17, on PR #1649: "for the test flight it is not clear these are
calculations not flights". Corrects: `BallFlight` and `test_flight_arrives_...` computed where a
ball would arrive but read as a ball in flight, renamed `FlightPrediction` and
`test_predicts_arrival_...` ([[feedback_full_words_no_abbreviations]]).

Touch screen input is named `touch`, never `finger` ([[project_volley_paddle_racquet]], Volley's vocabulary).

## Maths reads through named parts

In GDScript and shaders alike, I write maths so that a reader sees each part by name. I read
data packed into a container (a transform, a matrix, a colour) through named accessors, such as
`flight_start(flight)` rather than `flight[0].xy`. One place then knows the layout. Each term of
a formula gets a name for what it is, such as `start_weight`, `drift_weight` and `catcher_weight`
for a Bezier's control-point weights, rather than an anonymous product. Where I merged or
simplified terms, a comment states it: "Both middle control points are the drift point, so their
weights 3r²p and 3rp² combine into 3rp."

This sharpens `CODE_STYLE.md` (Descriptive variable names) for the parts of a calculation. Josh,
2026-12-18, on PR #1663: "remember that rule". Corrects: the first `flight_point` in
`assets/shaders/soul_mote_flight.gdshaderinc` returned `rest * rest * rest * flight[0].xy + 3.0 *
rest * progress * flight[1].xy + progress * progress * progress * catcher_position`. It was
correct but left the reader to rediscover the packing, the weights and the merged middle term
([[feedback_full_words_no_abbreviations]]).

## British spelling, with -ise

Our own names and comments use plain British spelling with -ise: `colour`, `centre`,
`behaviour`, `grey`, `analyse`, `catalogue`, `serialise`, `initialise`. Godot API names
keep the engine's spelling, so a line reads `@export var colour := Color.WHITE` and calls
`get_center()`. The full-words check in CI reads `.ci/spelling/dictionary_en_gb.txt`, codespell's
Oxford dictionary with -ize flipped to -ise. See `voice-technical` (Full words, British
spelling with -ise).

## Resource and script UIDs

- Every `.tres` file declares `uid="uid://…"` at the top.
- Every `[ext_resource type="Script" ...]` line in a `.tres` or `.tscn` carries
  `uid=`. Survives renames. Flag a new resource that ships without one; the
  `.gd`-only reviewers never see this.
- A rename that leaves its `.uid` file behind loses the file's `uid://`
  anchor. Flag any `.gd.uid` / `.tscn.uid` change that doesn't correspond to
  an intentional move.
- A hand-written UID uses Godot's 34-character alphabet, `a` to `y` and `0` to
  `8`, and fits a signed 64-bit int: 13 characters at most, no higher than
  `uid://d4n4ub6itg400` (`godot/core/io/resource_uid.cpp:51-53`). I generate one
  by encoding a random 62-bit int in that alphabet
  ([[reference_godot_uid_alphabet]] has the command). Flag a UID holding `z` or
  `9`: Godot falls back to the path and the editor regenerates it.

## Class-name async cache

For a `class_name X` added in the current session: use
`load("res://path/to/x.gd").new()` rather than `X.new()`. The class-name cache
updates async; the load form bypasses it. See CLAUDE.md's "Known quirks."
A cache that stays stale clears with
`/home/josh/gamedev/volley-ai/scripts/dev/clear-godot-cache.sh <tree>` and a
reimport, as the `test` skill's `running.md` sets out (Clear a stale cache with its
script, by full path).

## Tests

- Player-observable assertions over implementation details. Don't assert
  internal flag values when an external behaviour proves the same thing.
- Run `./.ci/run_gut.sh` before declaring done.
- Run the other checks through lefthook (`lefthook run pre-commit`, or
  `--command <name>` for one), never a `.ci/` script with my own file list.
  The `commits` skill (Hooks) holds the rule.
- **I make up every fixture.** I copy a real case's shape: its field names,
  message kinds and the order of its events. Every word, timestamp, session id
  and path in the fixture is invented, because volley and volley-ai are public.
  A fixture copied from a session transcript publishes Josh's own messages.
  Josh, 2026-12-26: "redact the test data as to not commit sensitive". Corrects:
  `hooks/tests/brief-guards.test.sh` and `plugins/tests/brief-guards.test.js`,
  which carry Josh's real messages from a 2026-12-23 session with their times.

## Test output is clean

CI fails on any of these in the GUT output (gate lives in
`.ci/run_gut.sh` and `.github/workflows/test.yml`):

- `WARNING:` / `ERROR:` / `SCRIPT ERROR:` / `USER WARNING:` / `USER ERROR:`
  lines (Godot's `push_warning` / `push_error`, addon noise, `ObjectDB
  instances leaked at exit`).
- Per-test orphan counts > 0 (yellow `N Orphans` lines after each test method).

What that means for the code:

- **Don't `push_warning` for a design-intended silent no-op.** If the contract
  is "refuse and stay quiet," the code must stay quiet. Use a return value or
  state flag the caller / test can assert on.
- **Don't `queue_free` a node you just `remove_child`'d** unless it has live
  consumers (`_process`, `_physics_process`, or pending signals). The
  idle-frame gap leaves it orphaned. Use `free()` when ownership is exclusive.
- **Don't `await get_tree().process_frame` inside `while is_inside_tree():`
  polling loops.** When the host is freed mid-await, the coroutine state
  survives. Use a signal (`get_tree().node_added`, a typed ready-signal on the
  producer) and disconnect in `_exit_tree`.
- **In test files, route every `Node.new()` / `add_child` /
  `PackedScene.instantiate()` through `autofree` / `add_child_autofree`**
  unless GUT already manages the host (doubles are auto-freed).

See `ai/scratchpads/gut-orphans-research.md` (volley repo) for the diagnostic
recipe and Volley-specific suspect list.
