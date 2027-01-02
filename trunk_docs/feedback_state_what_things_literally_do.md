---
name: feedback_state_what_things_literally_do
description: "FIRES WHEN writing a PR body, commit, doc, essay or issue with an inanimate thing as the subject. I state what the author did or what the thing literally does, and give an inanimate thing no human's verb. No inanimate or abstract thing takes a human attribute as a figure of speech: it is never taught, given a voice, or left wanting or keeping its own time, and a sound is played rather than told as its source acting."
metadata:
  parent: trunk_docs
  node_type: memory
  type: feedback
---

In technical prose I state what the author did or what the code or sound does, literally. An inanimate thing can be the subject of what it really does ("the function returns X"), and never takes a human's verb: a manual does not say, a draft does not settle, a shape does not tell. I make the person who acts the subject, or quote directly, and the passive is my second choice. An inanimate or abstract thing gets no human attribute as a figure of speech either. Code is not taught and does not learn, want or know. Soul does not get a voice. A mechanic does not keep its own time. A sound is something I played, so I name the playing: "Played a bubbling build over a consolidating ball's one-second shake", not "the shake swells with a bubbling build". "Each mote pops" reads as the mote acting in place of the sound I added. A literal physical motion stays as written ("the ball bounces").

Before, PR #1715's body: "Gave soul a voice: a bubbling build..." After: "Added sounds for soul: a bubbling build..." Before, PR #1668's body: "Taught `SoulMoteField` to launch motes to fixed ends." After: "`SoulMoteField` launches motes to fixed ends as well as to the catcher."

**Why:** Josh, 2026-12-19, on PR #1715: "same inanimate voicing issue Gave soul a voice:". "Same" because he had corrected "Taught `SoulMoteField` to" on PR #1668 the day before ("voicing note saying you taught a system something is an ai tic"). The `voice-technical` rule then covered only code and tools, so it did not fire for soul or a sound. Josh, 2027-01-02, on the game cursor essay (PR #1918), after I read his "says the manual doesn't speak" as a rule about manuals: "the rule is using active for inanimate". The wording is from volley's old `ai/STYLE.md`, "Inanimate things doing human work".

**How to apply:** the rule fires from the `voice-technical` skill (Say what a thing literally does, and Check before done) and the `pr` skill (Past tense, active voice, what the author did). In-game copy takes the same rule from `voice-copy` (Personifying every object), and essays from `voice-essay` (What carries over).
