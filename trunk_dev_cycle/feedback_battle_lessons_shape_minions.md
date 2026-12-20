---
name: feedback_battle_lessons_shape_minions
description: "After a battle's findings resolve, I sort them into lessons (author miss, reviewer over-reach, reviewer miss) and send them to memory-keeper, which works each into the minion's definition. A lesson becomes a line when the mistake is costly, or the same mistake a second time; a first cheap one waits here as a note. FIRES WHEN the last finding of a battle resolves."
metadata:
  node_type: memory
  parent: feedback_synthesize_from_inline_threads
  type: feedback
---

A battle's findings teach the minions that wrote and reviewed the work. Once every finding is
resolved, I sort each one by what it says about a minion:

- **Author miss.** A real finding the authoring minion should have caught. The lesson goes to
  the author's definition.
- **Reviewer over-reach.** A finding I declined because the reviewer was over-zealous. The
  lesson goes to that reviewer's definition.
- **Reviewer miss.** A defect that CI, Josh or another reviewer caught inside a lane whose
  reviewer passed it. The lesson goes to that lane's reviewer.

I send the lessons to `memory-keeper`, which edits the definitions under volley-ai `agents/`,
all three copies, by the `reconcile` skill. It works each lesson into the section that already
governs the behaviour, as a general rule in the definition's own voice, and rewords or merges
with a line that already covers it. A definition states the practice, never the incident.

`memory-keeper` reports every lesson back to me. For each changed line it names the definition,
the section, and the line before and after. It also lists each lesson it noted instead of landing.
I review those edits and show them to Josh, who catches drift early. Josh, 2026-12-14: "memory
keeper should report back so we can keep it on track".

A lesson becomes a line only when the mistake is costly, or the same mistake a second time.
That keeps the definitions lean. A first, cheap mistake waits as a note under Noted once below. Its second
occurrence promotes it into the definition, and the note goes.

Josh, 2026-12-14: "when you get reviews back the minion get edited to be better next time on
missed cases or being over under zealous etc".

## Noted once

Each note names the minion, the kind and the lesson in one line.

- Gru, author miss: a `const Array[PackedVector2Array]` from nested literals read back garbage in volley #1638, caught by a test. The quirk sits in [[project_gdscript_idioms]].
- Gru, author miss: every new `@export` carries a `##` docstring, its inspector tooltip. Volley PR #1663 shipped texture and scale exports without one, which gdscript-conventions caught (2026-12-18). `CODE_STYLE.md` (Comments) holds the rule.
- Gru, author miss: the scene root wires a runtime reference once. Volley PR #1663's handler copied the court's soul catcher into the mote field on every burst, which architecture caught (2026-12-18).
- Gru, author miss: a guard on a missing injected reference settles the state it holds, here paying out the motes and stopping, and asserts only the never-wired case. Volley PR #1663's guard returned silently and stranded the motes, which gdscript-conventions and signals-lifecycle caught (2026-12-18).
- Gru, author miss: a child node draws through its own `draw` signal and `queue_redraw`, so the engine owns the clear. Volley PR #1663 drew onto the glow layer's canvas item from the parent and cleared it by hand, which architecture caught (2026-12-18).
- Gru, process: I profile before I optimise. On volley PR #1663 a bounds pre-check before the shape query went in on a guess, measured no gain and was reverted, and a benchmark then found the real cost (2026-12-18). It is the tidy explanation not traced to source in [[feedback_self_judgment_is_coherence_not_accuracy]], pointed at performance. The rule sits in [[feedback_state_performance_cost]].
- godot-scene and architecture, reviewer miss: a scripted node with its own subtree and sub-resources, built inline in a host scene, is its own instanced scene. Two review rounds on volley PR #1663 passed the soul mote field inline in `court.tscn`, and Josh caught it (2026-12-18). Its first occurrence landed at his ask, as godot-scene's "Subsystem inlined in a host scene" and a line in architecture's "File and class shape". The rule sits in [[feedback_subsystems_get_their_own_scene]].
- Gru, author miss: I ask the node that owns a clock rather than keep a second one. Volley PR #1668 kept a landing countdown on the shop flight beside the mote field's, which architecture caught (2026-12-18). The fix has the field hand out flight handles with `has_landed` and `redirect`.
- Gru, author miss: deleting a script sweeps the CI baselines for its path. Volley PR #1668 left the deleted script's line in `.ci/method_order_baseline.txt`, which three reviewers caught (2026-12-18).
- Gru, author miss: an export's `##` says what the value is for, never where its node sits. Volley PR #1668's export docstrings said "above the shop", against the `code-comments` skill's ban on naming the scene arrangement (2026-12-18).
- code-quality, reviewer over-reach: a node driving autoloads gets no test unless Josh asks. On volley PR #1668 it asked for a node test of `SoulFlight`, which `test_buying` already reaches by refunding mid-flight and checking the exact balance (2026-12-18). The rule sits in the `test` skill and test-coverage's "Pure logic in game code only".
- signals-lifecycle, reviewer over-reach: a reviewer traces callers, not test names, before claiming no coverage. On volley PR #1668 it reported "no tests reach SoulFlight" from a grep of test names, and the integration test reaches it through the shop (2026-12-18).
- infra-implementer, author miss: a message that states a shared setting's value reads it from that setting. The issue-rule gate's deny text hard-coded "within the last hour" (volley-ai 31f1910, fixed a3da2de). It falls under the definition's "One source of truth for a value" line, which a second occurrence sharpens.
- infra-implementer, author miss: a hook that reminds of a rule names the rule's file and leaves its text there. A copied summary drifts, and a test pinning the copy guards the drift (31f1910, fixed 3d4e8fc). Also under "One source of truth for a value".
- infra-implementer, author miss: a second gate moves the scaffolding it shares with the first (stamp keys, the freshness check) into the shared helper. The issue-rule gate copied it beside the helper it had just created (31f1910, fixed 2615934 and 998d08f). Also under "One source of truth for a value".
- infra-implementer, author miss: a gate's tests pin the discriminating cases, here a stamp inside the window but not fresh and a stamp from a second session id (31f1910, fixed 103dab1).
- gdscript-implementer, author miss: a sweep scoped "every X under Y" reports each file in scope with its count (evaluated, changed, kept), so its full-coverage claim checks against the tree. Volley PR #1651 reported "every comment evaluated" across `scripts/` after touching 6 files, with 152 `#` lines left and `scripts/dev/` skipped, and the reviewer caught it (2026-12-17). A second occurrence lands it under "Report back to Gru".
- gdscript-implementer, author miss: code that calculates or predicts is named for the calculation, and its tests say what they predict. Volley PR #1649 named a prediction `BallFlight` with tests `test_flight_arrives_...`, which Josh caught (2026-12-17). The rule sits in the `code-style` skill. A second occurrence lands it in the implementer's definition and the code-quality Naming line.
- gdscript-implementer, author miss: a rename is checked against every override. Volley PR #1653 renamed a "base" paddle speed that one override contradicts, which the code-quality reviewer caught (2026-12-17). The same sweep's comment judgment landed in the definition's comment-policy line on its second occurrence: a kept comment states only what the code cannot, and a rewrite or cut keeps every WHY (`knob.gd` in #1648, `burst_soul_mote.gd` in #1653).
- code-quality, reviewer over-reach: a comment that describes the geometry the code builds holds what the arithmetic cannot show. Volley PR #1653's reviewer labelled two such comments restating, in `dial_inset.gd` and `segment_display.gd`, and Josh had both restored (2026-12-17). The rule sits in the `code-comments` skill. A second occurrence lands it in the code-quality comment-policy line.
- Gru, author miss: a slider saved on `drag_ended` also saves a held drag when it hides, since the engine drops the grab without the signal. Volley PR #1728's volume slider lost the value that way, which signals-lifecycle caught (2026-12-20). The quirk sits in [[project_gdscript_idioms]].
- Gru, author miss: a handler parameter takes a name no inherited member holds. Volley PR #1728 named a `drag_ended` parameter `value_changed`, shadowing the inherited `Range` signal, which code-quality caught (2026-12-20). No surface states the rule yet.
- code-quality, reviewer over-reach: a reviewer opens the file before flagging a suspicion outside its lane, most of all one about an index. On volley PR #1728 it flagged `default_bus_layout.tres`'s `bus/3/send = SFX` as a likely SFX self-send, and bus 3 is Ambience (2026-12-20).
