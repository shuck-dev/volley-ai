---
name: voice-technical
description: Write technical prose for Volley (design docs, specs, READMEs, CONTRIBUTING, prompts, PR notes, issues). Read before drafting or revising any of them. Comments are code-comments, PR bullets are pr, first-person writing is voice-personal, in-game copy is voice-copy.
---

# Technical writing

## Write from the thing, not from the old sentence

Look at the code, the game or the config first and find out what is true. Then write that. If a sentence reads badly, do not swap its words. Put it away, check what the thing does, and write a new one.

> Before: The longest price the shop can show is 220000.
> After: Shop items are as wide as their price tag, so a long price like 220000 does not overlap the next item.

The after came from reading the code for the shop item. Rewording the before gave "the price label has to fit 220000", which is false because the label has no limit.

## Start with the thing, say what is true of it, then give the cause

Join the cause on with "because", "so" or "due to". The sentence can be long if the cause needs the room.

> Before: Godot turns only the first touch into mouse events. A second touch still presses a button, but never hovers it.
> After: A second touch could buy an upgrade with no card showing, because the card shows on hover and Godot only sends hover for the first touch.

> Before: The diagnosis reads a bug report that it treats as untrusted text, so the check first confirms what that agent cannot read.
> After: The bug report is untrusted text and could tell the agent to read secrets, so this check runs before the diagnosis to make sure files with secrets are blocked.

Give one cause per sentence. A second "so", or a phrase hung on the end after another comma, starts a new sentence.

> Before: Closing the game should not cost progress, so the player's automation plays rallies between sessions, each reaching a share of the player's personal best.
> After: Closing the game should not cost progress. Between sessions, soul keeps accumulating at a rate predicted from how often Sam misses under autoplay.

## Put the action after the noun, then who did it

Do not follow a noun with a new subject and verb.

| Before | After |
|---|---|
| an upgrade the player buys | an upgrade bought by the player |
| a decoy process that this check started itself | a decoy process started by the read preflight |
| the text the Grep call searches for | the value searched for by Grep |
| the controller the user is using | the user's controller |
| the speed the ball arrives at | the ball's arrival speed |

Keep the first order for a pronoun ("the card you tapped"), and for a verb with no passive ("data types that JSON doesn't have"). If the change drops a word like "can" or "used to", write a different sentence.

The passive is also right when the sentence is about the thing acted on: "The fake value is set in the environment."

## Name the thing and keep the name

Use the real name the first time and every time after. Do not change it to "it", "that value", "this check" or another noun. Repeating a name is fine.

> Before: Its environment holds only a fake value, and that fake value is the text the Grep call searches for.
> After: Only a fake value, `BUG_BOT_CANARY`, is set in the environment. Grep searches for `BUG_BOT_CANARY`.

- Pick one word for each thing, named after something in the game: "post-session time" and not "time away".
- Say what a term means in a short sentence before it is first used. A long doc also lists its terms in a table at the end.
- Link a term defined on another page the first time it matters in each section.
- Do not use a word in two forms side by side: "the player's automation plays rallies".
- Name the members of a group where they matter: "autoplay, the feeder and the dog" and not "their automation".
- Any pronoun is right for Sam. If a sentence has Sam and someone else in it, use the name.

## Say who does it and what happens

- A place does not act or own: "Sam rallies on the court" and not "the court plays rallies".
- The game saves, loads and launches, and the player or Sam does everything else: "the player earns nothing" and not "the game earns nothing".
- Autoplay is a mode, so Sam acts under it: "Sam misses under autoplay" and not "autoplay's misses".
- Code, sounds and soul have no mind or voice: "Added sounds for soul" and not "Gave soul a voice".
- Say what the code does and not that it "handles" or "manages" something.
- Say what is paid, given or held, and to whom: "the soul goes into the pool" and not "the rally pays".
- Leave out "itself" and "own" unless they change the meaning.

## Give the number

Write a maximum as a number, like "up to 5 balls in play", because "fewer balls than its setting allows" does not say how many. Give the count and not "some" or "several". Give the unit, and give a span its start and end: "from a session's last save to the next launch".

A number set by playtesting stays in the code, because a wiki page with that number is wrong after the next change. A spike can give a starting number if it is marked as tuning.

## Say what happens and when

Write how the game behaves in the present tense and put the condition first: "When a rally ends in a miss, the feeder serves the next ball." Put an edge case straight after the rule: "If the player has less soul than the price, the shop refuses the sale."

Use "after" and "once" only if the first thing has to happen first. Do not use "as" for a cause in a sentence that already has an "as", because the reader cannot tell which "as" gives the reason.

## Headings and rules have to make sense alone

A short line that only sounds like advice does not say anything.

> Before: State a limit as the limit.
> After: Write a maximum as a number.

A heading says what is in the section and has no links in it.

## Only write what has been checked

- Read the source for every name, path, number and order of events. If something is not known, write that it is not known.
- Say what exists and what is planned. A spike's date marks the whole spike as a proposal.
- Link the source for a claim.
- Name code exactly as the code does and put it in backticks. A game doc leaves out code names, because a refactor would make the doc wrong.
- An example is real, or marked as a sketch.
- No metaphors and no selling. If a choice has a cost, write the cost.

## Positive framing

Say what the thing is and does. A wiki page describes the game as it is now, and a planned feature goes in a spike or an issue. For a condition, write "without autoplay" and not "if the player does not own autoplay".

## Order a document from least to most detail

- Open with what changes and what goes wrong for the player without it. "This document describes" is not needed.
- Explain a thing before it is used by something else.
- Each paragraph is about one thing, and its first sentence says what. The rest follow in order, like adding autoplay, then the feeder, then the dog.
- Say each rule once, in one place.
- Use a table to compare things, and a list only for things of the same kind. Reasons go in sentences.
- Use a diagram for a state machine, a sequence or a node tree.
- Split work by feature and asset and not by team, because everyone owns a feature and an asset belongs to its maker.

A spike is named `YYYY-MM-DD-name.md`, with the date its content was started, and uses the sections in `docs/process/design-docs.md`. A spike keeps its text after it lands. Only its links change, to point at the wiki page once the page exists.

## Read it aloud

If a sentence is hard to say, change it. "Its contents appear in a notification" is hard to say because of the run of consonants in "contents appear", and "the pool's total" is not. End on a word that matters: "Tap to collect the pool" and not "Tap to collect it".

## House style

- No em dashes. No exclamation marks, except in `Volley!`.
- One semicolon in a paragraph at most, because a lot of them is a sign of AI writing.
- British spelling with -ise. Godot names keep Godot's spelling.
- Full words. Only `id`, `url`, `ui` and `ms` are shortened.

## Check before done

For a first draft, only check that the facts are right and the order makes sense, because the sentences are going to change.

1. Is every fact read from the source, and not from the old sentence?
2. Does each sentence start with the thing and say what is true of it? If there is a cause, is it in the same sentence?
3. Does a noun have a new subject and verb after it that could be turned round?
4. Is each thing called the same name all the way through?
5. Does each heading make sense with nothing around it?
6. Would any sentence be missed if it was cut?
7. Read it aloud.
