---
name: project_player_is_the_hand
description: "Volley fiction: the player is the hand, a helper for Sam. The cursor glove (the Pluck project) is the player's hand in the world, and it is the player's cursor. Sam plays alone from the start of a new game, and the player buys one upgrade, Helping Hand, to step in and control Sam and switch back. It is the first of several abilities, and the others come later. An old save loads without control of Sam. I write that Sam plays alone, never autoplay, and Autoplay Speed is Solo Speed. In-game text names the ability and says it is on or off (Helping Hand on, Helping Hand off), and never says the player plays as Sam. Progression is the same either way, so Sam playing alone never reads as a lesser or practice mode. Matching halos on Sam and the glove show the hand helping (SH-691). Pluck is a point-and-click style contextual cursor: the hand changes gesture over what it is on (SH-694, Sam's gestures SH-693). FIRES when writing about the player, the cursor, autoplay, Helping Hand, Solo Speed or Sam's relation to the player."
metadata:
  parent: project_volley_paddle_racquet
  node_type: memory
  type: project
---

**The player is the hand, a helper for Sam.** The cursor glove, from the Pluck project, is the player's hand in the world. When I write about what the player does, the hand does it: it helps Sam, and Sam is the one who plays.

**Sam plays alone from the start of a new game.** The player buys one upgrade, Helping Hand, which lets them step in and control Sam, and switch back. When the helper lets go, Sam keeps rallying alone. Progression is the same either way. I therefore write Sam playing alone as Sam playing on, never as a lesser mode or a practice mode.

**Helping Hand is the first of several abilities.** It is the only one for now. Josh, 2027-01-01: "there will be more abilities just not yet".

**In-game text names the ability and says it is on or off.** The player is the hand, so the text never says the player plays as Sam. My draft for volley PR #1908 (feat!: let Sam play alone first) said it in three places: "Step in and play as Sam" on the card, "Play as Sam" on the button and "You play as Sam" on the tag, with "Sam plays alone" when he played alone. The copy reviewer caught that "play as Sam" fights the fiction. I proposed "Helping Sam" and "Sam plays alone" for the tag and "Help Sam" for the button. Josh, 2027-01-01: "do helping hand on off". My reading of that, not his words: the tag says "Helping Hand on" or "Helping Hand off", and the button says "Helping Hand" and stays pressed in while it is on. The card says "Step in and steer Sam", which I proposed and he did not comment on. Prose and the Solo Speed card still say that Sam plays alone.

**An old save loads, and its Autoplay and Autoplay Speed levels stop counting.** Its player buys Helping Hand, at 100 soul, to control Sam. Saves carry no conversion code before v1 (volley's `docs/save/INDEX.md`). I told Josh this and asked to take the promise that existing saves keep control of Sam out of SH-849, and he answered, 2027-01-01: "y".

**"Autoplay" is gone from the game, its code and its docs.** The mode has no word: I write that Sam plays alone. The Autoplay Speed upgrade is Solo Speed. Volley PR #1908 (feat!: let Sam play alone first) renamed the code on 2027-01-01:

| Before | On main |
|---|---|
| `AutoplayController` | `SoloController`, with the signal `solo_toggled(is_alone)` |
| `AutoplayButton` | `HelpingHandButton` |
| `AutoplayIndicator` | `SoloIndicator` |
| `autoplay.tres` | `resources/upgrades/hand/helping_hand.tres`, key `helping_hand` |
| `autoplay_speed.tres` | `resources/upgrades/automation/solo_speed.tres`, key `solo_speed` |
| `test_autoplaying.gd` | `tests/integration/test_helping_hand.gd` |

The input action is `toggle_helping_hand`. In the volley repo the word is left only in `docs/spikes`, whose pages are dated records, and in Godot's `autoplay` audio property. Dated quotes and history keep the word.

**Halos show the help.** While the hand helps, Sam and the glove wear matching halos (SH-691). The halos mark the helper's state, so they come and go with the help. My reading, not Josh's words: the halos first appear when the player buys Helping Hand.

**Pluck is a point-and-click style contextual cursor.** The hand changes gesture over different things: open or resting over empty space, a grab while it holds a ball, a letting-go or reaching gesture over Sam. The starter issue is SH-694, and Sam's answering gestures are SH-693. The glove is the player's cursor. The ball drop ring is dev UI ([[project_overlay_reserved_for_dev_ui]]).

**Why Sam plays alone first:** on 2027-01-01 I asked Josh about showing the halos once Autoplay is owned (SH-691, Helping Hand Halos). Josh: "the idea is to switch so instead of buying autoplay you would buy the abilities to turn in off, we'll would also stop calling it autoplay". I asked whether it is one upgrade or several abilities and proposed the names, and he answered "y one".

**Why the hand, the halos and the cursor:** Josh decided these on 2026-12-09, while landing the halos. Showing whether the hand is helping took about a dozen rounds, and the indicator rules that came out of them are [[project_diegetic_indicators_read_unexplained]]. The 2026-05-28 item-effect spike still describes Pluck as cursor gear, the glove as an item. That spike is a point-in-time record and keeps its text.
