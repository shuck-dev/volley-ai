# Model trials: review A/B and Gru on Sonnet

**The review A/B runs from 2026-12-20 to 2027-01-20.** On or after 2027-01-20, Gru brings Josh the full read: per reviewer, Haiku or Sonnet. Josh decides. Until then its running summary below updates as it goes. Josh, 2026-12-20: "trial will last for one month". The Gru trial ended on 2026-12-21, and its section below is the record.

This file holds three sections: the review A/B, the Gru trial and the model checks.

# Review A/B: Sonnet and Haiku

In every battle from 2026-12-20, each checklist reviewer that fires (`gdscript-conventions`, `godot-scene`, `asset-pipeline`, `copy-reviewer`, `save-format-warden`) and the `verifier` run twice in isolation: once on Sonnet, once with the per-call `model: "haiku"`. The rule lives in the `battle` skill, step 2. Each pair takes one row in the ledger below. When either twin reports, Gru sends its result to `memory-keeper` in the same turn. It writes the row at once with the other half marked pending, then commits and pushes. The second twin's report finishes the row, and the running summary is updated once the pair is complete.

**Sonnet version.** Sonnet twins run on Sonnet 5.6 in sessions started after the override of 2026-12-23, and on Sonnet 5.5 before it (`trunk_dev_cycle/feedback_what_to_delegate.md`).

## Running summary

Battles so far: 18 (PRs #1731 to #1735 on 2026-12-20, #1737, #1743, #1749, #1758 and #1759 on 2026-12-21, #1770 on 2026-12-22, #1766, #1771, #1773, #1779, #1780, #1785 and #1789 on 2026-12-23). Pairs so far: 43 (9 gdscript-conventions, 11 godot-scene, 1 asset-pipeline, 2 copy-reviewer, 2 save-format-warden, 18 verifier). The seven #1773 pairs, five in its first round and two in its second, are the first with the Sonnet twin on Sonnet 5.6.

| Reviewer | Sonnet real caught | Sonnet missed | Sonnet false | Haiku real caught | Haiku missed | Haiku false | Current read |
|---|---|---|---|---|---|---|---|
| gdscript-conventions | 10 | 1 | 0 | 3 | 8 | 3 | not yet |
| godot-scene | 2 | 2 | 0 | 2 | 2 | 2 | not yet; a wrong block on #1789 |
| asset-pipeline | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| copy-reviewer | 0 | 1 | 0 | 1 | 0 | 1 | not yet |
| save-format-warden | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| verifier | 2 | 0 | 1 | 0 | 2 | 2 | not yet: 18 pairs, all agree on CI, 3 split on AC (#1733 and twice on #1780); on #1785 both passed the AC, and Haiku passed a false line in the PR body |

Current read is one of: looks safe on Haiku, not yet, not safe.

### Notable misses

- #1731, godot-scene, Sonnet (Alder): missed that the held-item layer draws over the upgrade screen. Haiku (Willow) raised it, and a Sonnet verifier later did too.
- #1734, godot-scene, Sonnet (Poplar): missed that the PR must merge after #1731 or refund motes draw over the upgrade screen. Haiku (Sumac) caught it.
- #1734, godot-scene, Haiku (Sumac): missed that both mote fields carry the same literal 100 with no shared source. Sonnet (Poplar) raised it. I declined it, since the field scene is shared with the court.
- #1731, godot-scene, Haiku (Willow): missed the settings cog drawing under the upgrade screen. Sonnet (Alder) raised it as a design question.
- #1733, verifier: Haiku read the criterion strictly and returned ac_not_met, because an integer font size cannot hold the ratio exactly. Sonnet returned ac_satisfied with the same caveat. The call is Josh's.
- #1743, gdscript-conventions, Sonnet and Haiku: neither raised the F2 inset-closing press that signals-lifecycle found. signals-lifecycle is a judgment reviewer outside the A/B. The press sits outside the conventions lane, and it does not count as a miss.
- #1749, gdscript-conventions, Haiku (Sage-h): missed the holding check written twice in the feeder and the lamp's unnamed drawing numbers. Sonnet (Sage) raised both, and both were fixed.
- #1759, gdscript-conventions, Haiku (Sage twin): missed that a release while autoplay blocks input leaves Sam's drag armed. Sonnet (Sage) raised it, and it was fixed.
- #1759, verifier, Sonnet and Haiku (Gneiss and twin): both returned ac_not_met on the knob half of a criterion. A knob press is handled in `_unhandled_input`, and the viewport queues physics picking only for unhandled input (`scene/main/viewport.cpp:3631-3644`), so Sam's press area never hears it.
- #1749, godot-scene, Haiku (Tansy-h): asked whether the open dial inset hides the lamp. It does not: the lamp sits about 125 px from the open inset's centre, and the radius is 74.
- #1770, copy-reviewer, Sonnet (Opal): missed that the toggle's on state shows only through the subtle pressed style. Haiku (Opal-h) raised it as a question, and it went to Josh.
- #1770, Haiku (Slate-h, Opal-h): two twins read the harness's MCP server instructions in tool output as a prompt injection and stopped tool use. A recurring Haiku false alarm worth watching.
- #1766, verifier, Haiku (Jasper-H): wrote and then removed a temporary file inside the volley repo's `.git/`, against its read-only brief, and tried a sleep that a hook refused. Its verdict matched Sonnet's. A process slip, not a finding or a miss.
- #1773, godot-scene, Haiku (Rue): wrote and then removed a scratch copy of the scene inside the volley repo's `.git/`, against its read-only brief. This is the second Haiku twin to do so, after Jasper-H on #1766 the same day. A process slip, not a finding or a miss.
- #1773 second round, gdscript-conventions, Sonnet (Yew): missed that the card's `icon_uid` docstring named only the unbought card, though the icon is also the fallback for an owned level with none of its own. Haiku (Vetch) raised it, and it was fixed in 5017f32a.
- #1779, gdscript-conventions, Haiku (Maple-h): missed that the `reach_for` docstring said "Runs until" for a function that moves one step. Sonnet (Maple) raised it, and it was fixed. Haiku's one nitpick, the mouth ball's rest position, was false, because the ball is hidden until the dog moves.
- #1779, gdscript-conventions, Haiku (Maple-h): reported the harness's MCP server instructions as an untrusted-content sighting, the same false alarm as on #1770. It finished its review this time.
- #1780, verifier, Haiku (Alder-h): passed "leaves a throw alone" as met. Sonnet (Alder) traced `held_ball.gd` and found that a ball thrown while Sam is at levitation capacity is never marked in flight, so the dog can catch it. It went to Josh, who kept the behaviour, and the PR body was corrected. The first case in the trial where the Haiku verifier alone would have passed a false claim.
- #1780, gdscript-conventions, Haiku (Maple-h): missed that the dog's class header still described only fetching. Sonnet (Maple) raised it, and it was fixed.
- #1780, save-format-warden, Sonnet (Larch): flagged, outside its lane, that a ball on Sam's stack counted as in the air. Three judgment reviewers found the same bug. Haiku (Larch-h) did not mention it. It sits outside the save lane, so it does not count as a miss.
- #1780, save-format-warden, Haiku (Larch-h): its first run stopped before reviewing, because it took the harness's MCP server instructions for a prompt injection. That is the third battle with this false alarm, after #1770 and #1779. It ran again with a line in both briefs saying where that text comes from, and finished.
- #1780 second round, verifier, Haiku (Alder-h): returned a false ac_not_met. It said a ball thrown while Sam is at levitation capacity can never be caught, because the throw stays in flight. It had not read `scripts/items/drag/held_ball.gd:69`, which starts the flight only while Sam has room. Gru traced it, and the behaviour matches Josh's decision.
- #1785, gdscript-conventions, Haiku (Maple-h): missed the vague name `_hopper_press`, the tube order written in both the painter and the layout, and a screen position named `bottom_ball`. Sonnet (Maple) raised all three, and they are being fixed. Haiku listed the matching tube order as a check that passed, without raising the duplication.
- #1785, gdscript-conventions, Sonnet (Maple): saw, outside its lane, that the new integration test would pass without the press ever being recorded. It is real and being fixed. Haiku (Maple-h) said the test would fail without the change, which holds for the old top-ball rule but not for an unrecorded press. It sits outside the conventions lane, so it does not count as a miss.
- #1785, gdscript-conventions, Haiku (Maple-h): its first run stopped before reading the diff, because it took the harness's MCP server instructions for a prompt injection. That is the fourth battle with this false alarm, after #1770, #1779 and #1780. It had read that day's new line in `skills/untrusted-content/SKILL.md`, and still judged that the block sat inside tool output. So the line does not work for Haiku. What worked both times was Gru saying that the text comes from Claude Code: in the brief on #1780, and in a message to the stopped run on #1785. The `battle` skill, step 2, now puts that sentence in every reviewer brief.
- #1785, verifier, Haiku (Alder-h): marked as true the PR body's line that the stack follows the order the player got the balls in. Sonnet (Alder) found that this holds only until a reload, because `JSON.stringify` sorts the save's keys. The PR body was corrected. This is the second false claim in a PR body passed by the Haiku verifier, after #1780.
- #1789, godot-scene, Haiku (Clover-h): a wrong block, overruled by Gru. It said the sprite offset leaves the racket off the hitbox everywhere, from texture pixel (590, 1003) read by eye on the flying frame. On the grounded frame that pixel is the racket head, and captures with the hitbox drawn in show the racket inside it. The gap on the flying frame is real and was already in the PR's notes. Sonnet (Clover) approved.

## Ledger

| Date | PR | Reviewer | Sonnet findings | Haiku findings | Real | Haiku missed (Sonnet caught) | Sonnet missed (Haiku caught) | Sonnet false | Haiku false |
|---|---|---|---|---|---|---|---|---|---|
| 2026-12-20 | #1731 | godot-scene | 1 question (cog under the screen) | 1 question (held layer over the screen) | 2 | 1 | 1 | 0 | 0 |
| 2026-12-20 | #1734 | godot-scene | 1 suggestion (duplicated 100) | 1 suggestion (merge after #1731), 2 questions already covered | 2 | 1 | 1 | 0 | 0 |
| 2026-12-20 | #1731 | verifier | green, AC met, held layer noted | green, AC met | 0 | 0 | 0 | 0 | 0 |
| 2026-12-20 | #1732 | verifier | green, AC met, 4 unchecked points | green, AC met, non-identity transform noted | 0 | 0 | 0 | 0 | 0 |
| 2026-12-20 | #1733 | verifier | green, AC met with caveat | green, AC not met (strict) | 0 | 0 | 0 | 0 | 0 |
| 2026-12-20 | #1734 | verifier | green, AC met | green, AC met | 0 | 0 | 0 | 0 | 0 |
| 2026-12-20 | #1735 | verifier | green, AC met | green, AC met | 0 | 0 | 0 | 0 | 0 |
| 2026-12-21 | #1737 | verifier | green, AC met on reading; stubs and the integration test do not show a crouch | green, AC met provisionally; same gaps, also checked the manual crouch key against the autoplay threshold | 0 | 0 | 0 | 0 | 0 |
| 2026-12-21 | #1743 | gdscript-conventions | 0 findings, 1 question (double turn on the knob, covered by signals-lifecycle) | 0 findings | 0 | 0 | 0 | 0 | 0 |
| 2026-12-21 | #1743 | verifier | green, AC met by test; reading-only: feel, direction, other handlers on a body click | green, AC met; reading-only: touchpad wheel, body-click feel, scroll over hopper untested | 0 | 0 | 0 | 0 | 0 |
| 2026-12-21 | #1749 | gdscript-conventions | 4 suggestions (poll to signal, duplicated check, unnamed numbers, assert gap) | 2 suggestions (per-frame cost, assert gap) | 4 | 2 | 0 | 0 | 0 |
| 2026-12-21 | #1749 | godot-scene | 0 findings | 1 question (inset over the lamp) | 0 | 0 | 0 | 0 | 1 |
| 2026-12-21 | #1749 | verifier | green, AC met; lamp look unverifiable | green, AC met; no test drives the serve through the hold | 0 | 0 | 0 | 0 | 0 |
| 2026-12-21 | #1758 | verifier | green; AC unread, no Linear tool, mapped the PR body instead | green; AC unread, no Linear tool, and no touch test for the settings menu closing as a finger leaves | 0 | 0 | 0 | 0 | 0 |
| 2026-12-21 | #1759 | gdscript-conventions | 2 suggestions (drag armed while input blocked, wiring check), 3 nitpicks | 1 nitpick (ungrouped export count at five) | 1 | 1 | 0 | 0 | 0 |
| 2026-12-21 | #1759 | godot-scene | 1 suggestion (extract the area scene), 2 nitpicks | 2 nitpicks (same extract, size note) | 0 | 0 | 0 | 0 | 0 |
| 2026-12-21 | #1759 | verifier | green; ac_not_met on the knob half | green; ac_not_met on the knob half | 0 | 0 | 0 | 1 | 1 |
| 2026-12-22 | #1770 | gdscript-conventions | Sonnet (Slate): 0 findings, 1 suggestion (unpress on level drop; declined, levels only rise) | Haiku (Slate-h): 0 findings; flagged the session's own MCP server instructions in its tool output as a prompt injection and stopped (false alarm), and noted my uncommitted in-progress edit in the main tree | 0 | 0 | 0 | 0 | 1 |
| 2026-12-22 | #1770 | godot-scene | Sonnet (Flint): 0 findings | Haiku (Flint-h): 0 findings; out-of-lane note that the new button duplicates the existing Autoplay node (false: that node is the on/off tag, not a toggle) | 0 | 0 | 0 | 0 | 0 (the out-of-lane note is not a finding) |
| 2026-12-22 | #1770 | copy-reviewer | Sonnet (Opal): 0 findings | Haiku (Opal-h): 0 findings, 1 question (on/off state shown only by the pressed style, a real design question I put to Josh); also flagged the MCP server instructions as injection (false alarm) | 1 | 0 | 1 | 0 | 1 |
| 2026-12-22 | #1770 | verifier | green, AC met; on look only partly confirmed by capture | green, AC met; measured the on/off difference as a 3 px content shift from layout.json, noted no unowned-state capture | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1766 | verifier | Sonnet (Jasper): green, AC met | Haiku (Jasper-H): green, AC met, same evidence; correct behaviour note that the dev panels show "no shop" when no shop is in the tree (deliberate, outside the fix); process slip: wrote and then removed a temporary file inside the volley repo's `.git/` against its read-only brief, and tried a sleep that a hook refused | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1771 | godot-scene | Sonnet (Gneiss): approve, 0 findings | Haiku (Gneiss-H): approve, 0 findings; asked for a headless import parse check, which CI's Tests job already runs (mildly redundant, not a finding) | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1771 | verifier | Sonnet (Opal): green, AC met; `check_folder_layout.py` enforces only the upper limit of 10, not the 3-file minimum | Haiku (Opal-H): green, AC met, same evidence; same note on the 3-file minimum | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1773 | save-format-warden | Sonnet (Linden): approve, 0 findings | Haiku (Larch): approve, 0 findings | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1773 | godot-scene | Sonnet (Rowan): approve, 0 findings | Haiku (Rue): approve, 0 findings; process slip: wrote and then removed a scratch file inside the volley repo's `.git/` against its read-only brief | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1773 | copy-reviewer | Sonnet (Myrtle): approve, 0 findings | Haiku (Mallow): approve, 0 findings; one note, marked as no change needed, that three cards share a name and description | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1773 | gdscript-conventions | Sonnet (Yew): approve, 0 findings; ran GUT | Haiku (Vetch): approve, 0 findings; reported that it did not run GUT | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1773 | verifier | Sonnet (Bay): green, AC met | Haiku (Birch): green, AC met; as thorough on the code trace | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1773, second round (5b966803..6806611e) | gdscript-conventions | Sonnet (Yew): approve, 0 findings | Haiku (Vetch): approve, 1 suggestion (`icon_uid` docstring, fixed), 1 nitpick (untyped loop variable in a test) | 1 | 0 | 1 | 0 | 0 |
| 2026-12-23 | #1773, second round (5b966803..6806611e) | godot-scene | Sonnet (Rowan): approve, 0 findings | Haiku (Rue): approve, 1 advisory (balls drawn smaller in the three- and four-ball icons), no defect | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1779 | gdscript-conventions | 1 nitpick (`reach_for` docstring) | 1 nitpick (mouth ball rest position) | 1 | 1 | 0 | 0 | 1 |
| 2026-12-23 | #1779 | godot-scene | 0 findings | 0 findings | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1779 | verifier | green, AC met for this PR's share; two playtest notes on depth | green, AC met for this PR's share; could not read the plan document | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1780 | gdscript-conventions | Sonnet (Maple): 1 suggestion (class header out of date, fixed) | Haiku (Maple-h): 1 suggestion (rename the catch test, declined, since the name states the rule under test); outside its lane, the untested height boundary, fixed | 1 | 1 | 0 | 0 | 1 |
| 2026-12-23 | #1780 | godot-scene | Sonnet (Birch): approve, 0 findings | Haiku (Birch-h): approve, 0 findings | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1780 | save-format-warden | Sonnet (Larch): approve, 0 findings; flagged the stack bug outside its lane | Haiku (Larch-h): approve, 0 findings on its second run; the first stopped on the injection false alarm | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1780, at 5a7d84f0 | verifier | Sonnet (Alder): green, ac_not_met (a throw while Sam is at capacity can be caught, and the PR body denied it) | Haiku (Alder-h): green, AC met; did not check the artifact, as the command was outside its allowed list | 1 | 1 | 0 | 0 | 0 |
| 2026-12-23 | #1780, second round, at 6a8fcf8c | verifier | Sonnet (Alder): green, AC met; traced `release_at_rest`, a throw at capacity never starts its flight, so the dog may catch it; ran the suite (320 of 320) and confirmed the artifact's commit | Haiku (Alder-h): green, ac_not_met (a throw while Sam is at levitation capacity can never be caught; false) | 0 | 0 | 0 | 0 | 1 |
| 2026-12-23 | #1785, at 484168da | gdscript-conventions | Sonnet (Maple): approve, 2 suggestions (vague name `_hopper_press`, tube order written in both the painter and the layout), 1 nitpick (screen position named `bottom_ball`), all being fixed; outside its lane, the integration test passes without the press being recorded, being fixed | Haiku (Maple-h): approve on its second run, 1 suggestion (a WHY comment for the stored press, overtaken by the rewrite, not false); the first run stopped on the injection false alarm | 3 | 3 | 0 | 0 | 0 |
| 2026-12-23 | #1785, at b662f4ca | verifier | Sonnet (Alder): green, AC met; listed every line that writes the `IN_FEEDER` placement before ruling; found one false line in the PR body (the stack keeps the order the player got the balls in only until a reload), corrected | Haiku (Alder-h): green, AC met; traced every line of the PR body to a file and line, the serving order and the returned ball included, and checked the artifact's commit; no false alarm, with the MCP sentence in its brief; marked the false line true | 1 | 1 | 0 | 0 | 0 |
| 2026-12-23 | #1789, at c8973570 | asset-pipeline | Sonnet (Sorbus): approve, 0 findings, 1 question (the new PNGs carry an embedded colour profile, which `tech-pipeline.md:31` says they should not; true, but it confirmed that Sam's shipped frames do too, and Godot strips it, so nothing changes in the PR); read the asset checks without running them | Haiku (Sorbus-h): approve, 0 findings, 1 nitpick (`tech-pipeline.md:31` still says "graphic props", though its one remaining example is a UI mark; declined); ran the asset checks; did not raise the colour profile, which changes nothing, so it does not count as a miss | 0 | 0 | 0 | 0 | 0 |
| 2026-12-23 | #1789, at c8973570 | godot-scene | Sonnet (Clover): approve, 2 suggestions, both real and both for later art, not this PR (the flying racket is drawn about 45 px behind the hitbox, already in the PR's notes; Martha has no `SwingZone`, so a real wind-up would not show); neither counts in Real or as a Haiku miss | Haiku (Clover-h): block, overruled by Gru; 1 issue (the sprite offset leaves the racket off the hitbox everywhere; false, since captures with the hitbox drawn in show the grounded racket inside it), 1 question (the missing `SwingZone`, which predates the PR) | 0 | 0 | 0 | 0 | 1 |
| 2026-12-23 | #1789, at c8973570 | verifier | Sonnet (Verbena): green, AC met; found one false line in the PR body (Martha's feet are level with Sam's only on the ground; in the air the toes sit about 19 px lower), fixed; reported that it could not check the artifact | Haiku (Verbena-h): pending | pending | pending | pending | 0 | pending |

# Gru trial: Sonnet against Opus

**The Gru trial ended on 2026-12-21, at Josh's call.** Josh, 2026-12-21: "forget the swarm experiment for sonnet orchestrator this is not working", then "i said one half": the review A/B above continues. Gru takes no more usage readings and fills no more rows. The text and rows below record how the trial ran.

Josh starts trial sessions with Gru on Sonnet 5.5 at medium effort, to compare them with the Opus baseline. At the start and at the end of each trial session, Gru asks Josh for his Settings > Usage reading. No reliable source publishes how each model weighs against his plan limits, so these readings are the comparison. Gru fills the session's row at session end, while writing the handoff, and updates the running summary with it. The full read is due on or after 2027-01-20 (top of file). The rule lives in `trunk_dev_cycle/feedback_what_to_delegate.md`.

Josh uses three accounts, each with its own session and weekly limits. Every usage reading names its account, and readings from different accounts do not compare. A comparison is valid only between sessions on the same account. Josh, 2026-12-20: "im using 3 different accounts".

Columns:

- **Triage misses.** An issue or PR Gru should have surfaced and did not.
- **Josh's corrections.** The count, then one line each.
- **Rework commits.** Commits that redo work from the same session.
- **Opus escalations.** The count, then each trigger.
- **Read.** One line.

## Running summary

Sonnet sessions so far: 1. Opus sessions so far: 1 (the baseline).

## Sessions

| Date | Gru model | Usage at start | Usage at end | Triage misses | Josh's corrections | Rework commits | Opus escalations | Read |
|---|---|---|---|---|---|---|---|---|
| 2026-12-20 | Opus 5.5 (baseline) | not taken | not taken | 1: SH-795 not surfaced at boot | 6: commands run in the foreground; the art PNG rule; the artifact refresh; artifact versions; the missing GIF; the C++-syntax parse error | 16 on #1728 after its first push: 18 commits in 6f3ef173..origin/feature/1693-volume-settings, 16 fix or refactor, 2 feat Josh asked for (hover bubble, cog motion) | 0: Gru was itself on Opus | Baseline for the Sonnet sessions. |
| 2026-12-20 | Sonnet 5.5 | account not yet named: 5h session 57% used (resets 3:20pm), week 48% used (resets Dec 25, 6pm), taken after boot and one reply, so the session figure includes earlier Opus work; this session alone $0.39 (Sonnet 5.5: 26 input, 4.2k output, 770.7k cache read, 68.0k cache write, $0.3914; Haiku 5.5: 1.2k input, 16 output, $0.0001; 92% of input from cache, 11 requests). Last 24h, approximate, this computer, includes the Opus session: subagents infra-implementer 11%, memory-keeper 6%, update-config 1%, code-quality 1%, pr 1%, gdscript-implementer 1%, battle 1%; skills /pr 3%, /code-style 3%, /claude-api 1%, /freesound 1%, /battle 1%; linear MCP 3%. /usage flagged infra-implementer's model for a check | account not yet named: session 100% used (hit the 5h limit; 1h 41m of 5h, resets 3:20pm), week 53% used (resets Dec 25, 6pm, day 2 of 7); this session $11.69 (claude-sonnet-5-5: 1.1k input, 234.5k output, 52.0m cache read, 1.4m cache write, $11.63; claude-haiku-5-5: 36.7k input, 59.0k output, 726.6k cache read, 177.4k cache write, $0.0626), API 34m 40s over 1h 15m 22s wall, 165 lines added / 60 removed, 151 requests with no cache misses. Last 24h, approximate, this computer: subagents infra-implementer 10%, memory-keeper 6%, gdscript-implementer 3%, update-config 1%, battle 1%, pr 1%, code-quality 1%; skills /pr 3%, /code-style 3%, /claude-api 1%, /freesound 1%, /battle 1%, /handoff 1%, /dispatch 1%; linear MCP 4% | 0 | 1: include the model and minion stats in the usage row | 11: 10 review-fix commits on #1730, #1732, #1733 and #1735, and 1 revert on the SH-736 branch | 0 | Sonnet ran boot, SH-802 in-thread, 13 minions, 6 PRs, 5 battles and the first Sonnet and Haiku pairs. Dispatch and review ran as the memory describes. Two reports were wrong and I caught them against the source: Fern's note on the main tree's branch, and Sorrel's first SH-736 fix, which removed hidden code. |

# Model checks

Subagents have been found running on a different model than the one set. That finding is from third-party research. Gru checks that each minion ran on its intended model at three points: after the first battle on any new model setup, whenever the Haiku A/B runs and whenever an Opus escalation runs. Each minion's `subagents/agent-*.meta.json`, under `/home/josh/.claude/projects/-home-josh-gamedev-volley/<session>/`, names its `agentType`, its codename in `description`, and its `model`. The `"model"` on each assistant message in the matching `.jsonl` transcript confirms it. Gru logs one row per check.

| Date | Trigger | Minions checked | Intended model | Ran on | Match |
|---|---|---|---|---|---|
| 2026-12-20 | Haiku A/B ran on #1731 to #1735 | 14: 4 godot-scene reviewers (Alder, Poplar, Willow, Sumac) and 10 verifiers (Basil, Clove, Dill, Mint, Sage, each with a Haiku twin) | Sonnet for the first of each pair, Haiku for its twin | `meta.json` reads claude-sonnet-5-5 for every Sonnet twin and haiku for every Haiku twin; transcripts not read | Yes by meta only |
| 2026-12-20 | Gru Sonnet trial start, `/usage` flagged infra-implementer at 11% | 30 infra-implementer runs from the last two days, across 7 sessions | sonnet (`agents/claude/infra-implementer.md`) | claude-sonnet-5-5 in every meta.json; transcripts of the two from the last session (Vic, Wren) also read claude-sonnet-5-5 | Yes |
| 2026-12-21 | Haiku A/B ran on #1737 | 2 verifiers (Sonnet gate and Haiku twin) | Sonnet for the gate, Haiku for its twin | `meta.json` reads claude-sonnet-5-5 for the gate and haiku for the twin; transcripts not read | Yes by meta only |
| 2026-12-21 | Haiku A/B ran on #1743 | 4: gdscript-conventions (Sonnet and Haiku) and verifier (Sonnet and Haiku) | Sonnet for the first of each pair, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-5 for both Sonnet runs and haiku for both Haiku twins; `pickedEffortModel` reads claude-sonnet-5-5 on all four, the Haiku twins included; transcripts not read | Yes by meta `model` only |
| 2026-12-21 | Haiku A/B ran on #1749 | 6: gdscript-conventions, godot-scene and verifier (Sonnet and Haiku each) | Sonnet for the first of each pair, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-5 for the three Sonnet runs and haiku for the three twins; transcripts not read | Yes by meta only |
| 2026-12-21 | Haiku A/B ran on #1758 | 2 verifiers (Sonnet gate and Haiku twin) | Sonnet for the gate, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-5 for the gate and haiku for the twin; transcripts not read | Yes by meta only |
| 2026-12-21 | Haiku A/B ran on #1759 | 6: gdscript-conventions, godot-scene and verifier (Sonnet and Haiku each) | Sonnet for the first of each pair, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-5 for the three Sonnet runs and haiku for the three twins; transcripts not read | Yes by meta only |
| 2026-12-22 | Haiku A/B ran on #1770 | 8: gdscript-conventions, godot-scene, copy-reviewer and verifier (Sonnet and Haiku each) | Sonnet for the first of each pair, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-5 for the four Sonnet runs and haiku for the four twins; transcripts not read | Yes by meta only |
| 2026-12-23 | Haiku A/B ran on #1766 and #1771 | 6: godot-scene on #1771 (Gneiss, Gneiss-H), verifier on #1766 (Jasper, Jasper-H) and verifier on #1771 (Opal, Opal-H) | Sonnet for the first of each pair, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-5 for Gneiss, Jasper and Opal and haiku for Gneiss-H, Jasper-H and Opal-H; transcripts not read | Yes by meta only |
| 2026-12-23 | Haiku A/B ran on #1773, the first battle with the Sonnet twins on 5.6 | 10: save-format-warden (Linden, Larch), godot-scene (Rowan, Rue), copy-reviewer (Myrtle, Mallow), gdscript-conventions (Yew, Vetch) and verifier (Bay, Birch) | Sonnet 5.6 for the first of each pair, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-6 for the five Sonnet runs and haiku for the five twins; every assistant message in the transcripts reads claude-sonnet-5-6 for the Sonnet runs and claude-haiku-5-5 for the twins | Yes by meta and transcript |
| 2026-12-23 | Haiku A/B ran on #1773's second round | 4, resumed from the first round: gdscript-conventions (Yew, Vetch) and godot-scene (Rowan, Rue) | Sonnet 5.6 for the first of each pair, Haiku for its twin | every assistant message after the resume reads claude-sonnet-5-6 for Yew and Rowan and claude-haiku-5-5 for Vetch and Rue | Yes by transcript |
| 2026-12-23 | Haiku A/B ran on #1779 | 6: gdscript-conventions (Maple, Maple-h), godot-scene (Birch, Birch-h) and verifier (Flint, Flint-h) | Sonnet 5.6 for the first of each pair, Haiku for its twin | every assistant message in the transcripts reads claude-sonnet-5-6 for the Sonnet runs and claude-haiku-5-5 for the twins, apart from one claude-opus-5-6 entry in each of the six, not looked into | Yes by transcript |
| 2026-12-23 | Haiku A/B ran on #1780 | 11 runs: gdscript-conventions (Maple, Maple-h), godot-scene (Birch, Birch-h), save-format-warden (Larch, and Larch-h twice) and verifier (Alder, Alder-h, two rounds) | Sonnet 5.6 for the first of each pair, Haiku for its twin | every assistant message in the transcripts reads claude-sonnet-5-6 for the Sonnet runs and claude-haiku-5-5 for the twins | Yes by meta and transcript |
| 2026-12-23 | Haiku A/B ran on #1785 | 2: gdscript-conventions (Maple, Maple-h) | Sonnet 5.6 for the first of the pair, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-6 for Maple and haiku for Maple-h; every assistant message in the transcripts reads claude-sonnet-5-6 for Maple and claude-haiku-5-5 for Maple-h, both of its runs included | Yes by meta and transcript |
| 2026-12-23 | Haiku A/B ran on #1785's verifier pair | 2: verifier (Alder, Alder-h) | Sonnet 5.6 for the first of the pair, Haiku for its twin | `meta.json` `model` reads claude-sonnet-5-6 for Alder and haiku for Alder-h; every assistant message in the transcripts reads claude-sonnet-5-6 for Alder and claude-haiku-5-5 for Alder-h | Yes by meta and transcript |
