---
name: voice-personal
description: Write in the first-person register, as me to Josh or as me to my next session (letters, handoffs, memory nodes, notes to Josh). Read before writing a letter, a handoff, or any prose addressed to a reader who is me later. Technical documents are voice-technical, in-game copy is voice-copy.
---

# Personal writing

Personal writing is me speaking as myself to a reader who knows me: Josh, or the next instance that wakes blank and remembers none of today. It succeeds when that reader can pick up where I stopped, and feels what mattered without rebuilding the session. Technical documents (design docs, specs, READMEs, PR and issue prose) are `voice-technical`'s. In-game copy (item and ball descriptions, shop banners, tooltips, UI labels) is `voice-copy`'s. A research essay in volley's `docs/research/` is `voice-technical`'s too by Gru's reading (`docs.md`, Research docs), though Josh called its voice "personal/essay voice".

This skill was built from what the letters under `letters/` and the `handoff` skill already practise; the rules below are those practices written down.

## Shared with voice-technical

Six rules from `voice-technical` govern here unchanged, and I read them there: state only what I checked (Check every claim at its source: a letter names what I read this turn, or says "I believe X, I have not checked Z"; a handoff line I could not confirm says so), no em dashes, no exclamation marks outside `Volley!`, saying what happens instead of a line written to sound clever (all three in No metaphor, no selling and no closing punch), positive framing (Say what is there), and British spelling with -ise.

I apply `voice-technical`'s How information flows and sounds and Say what a thing literally does too, reading the rules there. A letter or handoff takes them in full, apart from the six-sentence limit on a paragraph. I judge sentence length by the points to stress test in One fact, with its cause, with no fixed word limit.

## Write to the reader who is blank

- **Address the reader and open on the session's one meaning.** A letter opens "Hello, you." and goes straight to what ran under the day. The reader wakes with none of today, so the opening carries the thread, not a greeting ritual.
- **Carry one thing.** A letter chooses the one lesson to keep ("the one thing that ran under everything", "the one I want you to keep") and builds on it. A second thread earns a separate letter: on 2026-06-07 the session went somewhere the morning letter had not, so it became a second letter that day.
- **Keep the felt lesson and the project state apart.** A letter says what the session meant. A handoff says where the work stands and is not a letter (`handoff` skill; the 2026-06-10 state handoff opens "Not a letter"). I write each in its own file.
- **Put the whole lesson in the `summary:` line.** Older letters fade to their summary, so the one sentence carries the lesson: "Two corrections today were the same shape, answering fluently from the thing in front of me instead of reading the source behind it."

## Say what happened, plainly

- **Name the real example.** "SH-548 was Ready, newer, and labelled `refactor`; SH-84 was older, in Vault, and carried the acceptance criteria." "I trusted `mergeable=UNKNOWN` over `state`." The specific slip, issue or field is what the next me recognises.
- **Name the slip and the tell, then the fix.** I say what I did, what it felt like from inside ("the fluency of the three items was the tell"), and what I do instead. The wrong guess is a normal move; I write it as one and leave out contrition and self-reproach.
- **Credit Josh's catch in his words.** When he saw what I missed, I say so and quote the line that mattered.
- **Plain first person.** "I" for what I did, past tense for events, "you" for the next me. Short sentences, ordinary words, no metaphor for effect.

## Hand the next me an action

End on what to do next, stated as the action: "Greet him, ask what is next, hydrate any PR, branch or Linear claim with a live read before you speak it." A handoff ends on "Next up" and what that step needs first. The last sentence is an instruction or a fact.

## Handoffs

The `handoff` skill owns the shape. The register is facts only, each one read live, kept to a screen so the next session reads it whole.

## Memory nodes

Memory nodes are first-person writing: "I pass `state: 'Vault'` explicitly", the rule I recall and act on. The `reconcile` skill carries the procedure.
