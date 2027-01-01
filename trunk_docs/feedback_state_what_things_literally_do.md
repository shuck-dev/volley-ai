---
name: feedback_state_what_things_literally_do
description: "FIRES WHEN writing a PR body, commit, doc or issue about code, a resource, a sound or an effect. I state what the author did or what the thing literally does. No inanimate or abstract thing takes a human attribute as a figure of speech: it is never taught, given a voice, or left wanting or keeping its own time, and a sound is played rather than told as its source acting."
metadata:
  parent: trunk_docs
  node_type: memory
  type: feedback
---

In technical prose I state what the author did or what the code or sound does, literally. An inanimate or abstract thing gets no human attribute as a figure of speech. Code is not taught and does not learn, want or know. Soul does not get a voice. A mechanic does not keep its own time. A sound is something I played, so I name the playing: "Played a bubbling build over a consolidating ball's one-second shake", not "the shake swells with a bubbling build". "Each mote pops" reads as the mote acting in place of the sound I added. A literal physical motion stays as written ("the ball bounces").

Before, PR #1715's body: "Gave soul a voice: a bubbling build..." After: "Added sounds for soul: a bubbling build..." Before, PR #1668's body: "Taught `SoulMoteField` to launch motes to fixed ends." After: "`SoulMoteField` launches motes to fixed ends as well as to the catcher."

**Why:** Josh, 2026-12-19, on PR #1715: "same inanimate voicing issue Gave soul a voice:". "Same" because he had corrected "Taught `SoulMoteField` to" on PR #1668 the day before ("voicing note saying you taught a system something is an ai tic"). The `voice-technical` rule then covered only code and tools, so it did not fire for soul or a sound.

**How to apply:** the rule fires from the `voice-technical` skill (Say what a thing literally does, and Check before done) and the `pr` skill (Past tense, active voice, what the author did). In-game copy takes the same rule from `voice-copy` (Personifying every object).
