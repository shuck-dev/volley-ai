---
name: voice-copy
description: Write in-game copy for Volley (item and ball descriptions, shop banner text, tooltips, UI labels, any text the player reads inside the game). Read before drafting or revising any player-facing copy. Technical documents are voice-technical, first-person writing is voice-personal.
---

# In-game copy

In-game copy is the game speaking to the player: an item or ball description, a shop banner, a tooltip, a UI label, any text read inside the game. It succeeds when the player sees the thing clearly and feels how it behaves without being told the rule. Technical documents are `voice-technical`'s; first-person writing to Josh or to my next session is `voice-personal`'s.

This skill grew from `voice-personal` (2026-12-06) and from the shop ball descriptions I drafted that day, whose tics are listed below.

## Shared with voice-technical

Five rules from `voice-technical` govern here unchanged, and I read them there: no em dashes, no exclamation marks outside `Volley!` (No metaphor, no selling and no closing punch), positive framing (Say what is there), full words (Full words), and British spelling with -ise ("colour", "grey", "behaviour").

I apply `voice-technical`'s How information flows and sounds too, reading the rules there. An in-game line weighs the sound rules most, and I read every line aloud before it ships.

## The tone is the game's

`docs/north-star.md` in the volley repo sets it, in its Tone section and the "Trust the player" design principle. I read both there before a copy pass. In short: kind, never stressful; earnest, never ironic; personal, never melodramatic; warm and specific. Trusting the player means the copy does not explain, does not signpost, and does not break the fourth wall.

## Show the object, end on the fact

- **Name a specific, concrete detail of the thing.** The particular a player can picture carries the line.
- **Let the behaviour come through that detail.** The player feels what the thing does; I leave the mechanic unexplained.
- **End on the fact.** The last clause states what the thing is or does, and stops.

Before: "It keeps its own time, quickening and easing like a song only it can hear."

After: "It speeds up and slows down in a steady rhythm you can learn to follow."

The after states the behaviour plainly, drops the personified "keeps its own time" and the stock "a song only it can hear", and ends on a fact the player can use.

## Cut the tics

The shop ball descriptions of 2026-12-06 carried five tics. On the revision pass I cut each one and write the plain line in its place.

- **A wry turn or loaded close on every line.** I end on the fact.
- **Personifying every object.** "Asks for nothing", "hates to see you miss", "keeps its own time". I describe what the thing is and does.
- **The same hedge repeated.** "Never quite" across a set. I state the behaviour.
- **Stock phrases.** "A song only it can hear", "a thousand times". I replace them with the specific detail.
- **Every line in the same shape and rhythm.** I vary the shape across a set, so each line reads as its own.

## Upgrade cards state their buff

An upgrade that changes a stat states its per-level buff on its card, as "+N% <stat>": "+10% solo speed" (the Solo Speed card, which still reads "autoplay speed" until the Helping Hand issue merges), "+25% dog speed", "+15% movement speed". I write the description with `UpgradeDefinition`'s `{per_level}` template and set `stat_base_value`, so the figure comes from the levels. The template reads the step between the first two levels. I tune the levels so N is a round number ending in 0 or 5, in even steps, so the per-level figure is true at every level. An unlock carries no stat figure. Josh, 2026-12-13: "ideally an upgrade text should include the stat buff" and "ideally the stat would be a X0 or X5 number". PRs #1547 and #1551 are the shape.

A count upgrade states its per-level buff as "+N <thing>": "+1 ball per trip", "+1 Ball Kit slot". `{per_level}` gives only percentages. I therefore write the figure as a literal. The literal holds only while each level steps by N. When I tune a count card's levels, I check its text. Josh, 2026-12-14, on the dog capacity card in PR #1583: "should be on upgrade card +1 then they can just count upgrades", then "y" to applying it to every count card. Corrects: count cards written in words ("Carries one more ball each trip", "Adds a tube of balls to the feeder").

A card holds at most three levels, and each continuation card repeats the display name and description ([[project_upgrade_card_holds_three_levels]]).

## Naming

Only powerful items get names. Ordinary items take a descriptor heading ([[project_only_powerful_items_get_names]]).
