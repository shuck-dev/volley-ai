---
name: Every wording comment on a doc updates voice-technical
parent: trunk_docs
description: Every comment Josh makes on a doc's language updates the voice-technical skill in the same turn as the fix, so the skill keeps improving until the writing reads well. On each wording correction I fix the doc and send memory-keeper a rule that says only what he said, before ending the turn.
node_type: memory
type: feedback
originSessionId: current
---
Every comment Josh makes on a doc's language updates the `voice-technical` skill in the same turn as the fix. I fix the doc, turn the comment into a rule that says only what he said (with the before and after from the doc), and send that rule to `memory-keeper` before I end the turn. The skill keeps improving with each comment until the writing reads well without them. This is [[feedback_corrections_always_update_memory]] aimed at the skill that governs doc prose: the rule lands where the next draft reads it.

**Why:** 2026-12-07, PR #1440 (the offline play spike). Josh commented line by line on the spike's wording ("not bring good news lets work on it", "offline may be the wrong word", "and the automation owned sets how many run. ?"), then said: "every comment i make should continually updte the skill until this reads well". That review became three rules in `voice-technical` (State behaviour as rules): the why names the problem, a term is named after a thing the system has, and a count clause names the noun and the number.

**When Josh comments on one sentence, the rule says only what he said.** Corrects: "the player's automation plays rallies double play" (2026-12-07) became a ban on repeating any word, and "and the automation owned sets how many run. ?" became a ban on past participles after a noun. Both pushed later text into the sentences Josh corrected on 2026-12-23: "its like you understand the theory but cannot effectivly put it into practice".

**How to apply:** on each wording correction, I fix the doc, then check `voice-technical` for a paragraph that already covers the case. If one does, I extend it with the new example; if none does, the rule goes in as a short bold-led paragraph in the section it belongs to, and its check merges into "Check before done". The brief to `memory-keeper` goes out in the same turn as the fix.
