---
name: project_player_is_the_hand
description: "Volley fiction: the player is the hand, a helper for Sam. The cursor glove (the Pluck project) is the player's hand in the world, and it is the player's cursor. Sam plays alone from the start of a new game, and the player buys one upgrade, Helping Hand, to step in and control Sam and switch back. It is the first of several abilities, and the others come later. An old save loads without control of Sam. I write that Sam plays alone, never autoplay, and Autoplay Speed is Solo Speed. Progression is the same either way, so Sam playing alone never reads as a lesser or practice mode. Matching halos on Sam and the glove show the hand helping (SH-691). Pluck is a point-and-click style contextual cursor: the hand changes gesture over what it is on (SH-694, Sam's gestures SH-693). FIRES when writing about the player, the cursor, autoplay, Helping Hand, Solo Speed or Sam's relation to the player."
metadata:
  parent: project_volley_paddle_racquet
  node_type: memory
  type: project
---

**The player is the hand, a helper for Sam.** The cursor glove, from the Pluck project, is the player's hand in the world. When I write about what the player does, the hand does it: it helps Sam, and Sam is the one who plays.

**Sam plays alone from the start of a new game.** The player buys one upgrade, Helping Hand, which lets them step in and control Sam, and switch back. When the helper lets go, Sam keeps rallying alone. Progression is the same either way. I therefore write Sam playing alone as Sam playing on, never as a lesser mode or a practice mode.

**Helping Hand is the first of several abilities.** It is the only one for now. Josh, 2027-01-01: "there will be more abilities just not yet".

**An old save loads, and its Autoplay and Autoplay Speed levels stop counting.** Its player buys Helping Hand, at 100 soul, to control Sam. Saves carry no conversion code before v1 (volley's `docs/save/INDEX.md`). I told Josh this and asked to take the promise that existing saves keep control of Sam out of SH-849, and he answered, 2027-01-01: "y".

**"Autoplay" goes from the game, its code and its docs.** The mode gets no new word: I write that Sam plays alone. The Autoplay Speed upgrade becomes Solo Speed. The code still says autoplay (`AutoplayController`, `autoplay.tres`, `autoplay_speed.tres`) until the Helping Hand issue merges, so until then I quote code symbols and test names as they stand on main. Dated quotes and history keep the word.

**Halos show the help.** While the hand helps, Sam and the glove wear matching halos (SH-691). The halos mark the helper's state, so they come and go with the help. My reading, not Josh's words: the halos first appear when the player buys Helping Hand.

**Pluck is a point-and-click style contextual cursor.** The hand changes gesture over different things: open or resting over empty space, a grab while it holds a ball, a letting-go or reaching gesture over Sam. The starter issue is SH-694, and Sam's answering gestures are SH-693. The glove is the player's cursor. The ball drop ring is dev UI ([[project_overlay_reserved_for_dev_ui]]).

**Why Sam plays alone first:** on 2027-01-01 I asked Josh about showing the halos once Autoplay is owned (SH-691, Helping Hand Halos). Josh: "the idea is to switch so instead of buying autoplay you would buy the abilities to turn in off, we'll would also stop calling it autoplay". I asked whether it is one upgrade or several abilities and proposed the names, and he answered "y one".

**Why the hand, the halos and the cursor:** Josh decided these on 2026-12-09, while landing the halos. Showing whether the hand is helping took about a dozen rounds, and the indicator rules that came out of them are [[project_diegetic_indicators_read_unexplained]]. The 2026-05-28 item-effect spike still describes Pluck as cursor gear, the glove as an item. That spike is a point-in-time record and keeps its text.
