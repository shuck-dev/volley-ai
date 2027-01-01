---
name: paddle-is-the-character-racquet-is-gear
description: "Volley vocab; in docs and prose the actor on each side is the named character (the player's side is Sam, who is agender, so any pronoun is correct for Sam and none is preferred. I name Sam wherever a pronoun could be ambiguous); `paddle` is the code's name for that character; racquets and other items are gear they hold; player input from a touch screen is a touch, never a finger. FIRES when naming the actor, the gear or touch input in code, comments, test names, commits, PR text or docs"
metadata: 
  parent: project_canon_and_fiction
  node_type: memory
  type: project
  originSessionId: 9066ef19-7b82-42a7-aaa1-b62fb15b6ebb
---

**The named character is the actor in every doc and prose surface.** On each side of the net, I name the character who acts: the player's side is Sam. Design docs, tech specs, skill examples, issues and narrative all take the name: "Sam tracks the ball", "a rate predicted from Sam's misses while playing alone". Josh, 2026-12-07, on PR #1440: "we name paddle the characters now so for player it is sam".

**Sam is agender, so any pronoun is correct for Sam.** I write whichever pronoun the sentence takes. No pronoun is preferred. A pronoun for Sam is never a fault to correct. Josh, 2026-12-14: "on sam agender means any pronouns", and asked whether to keep a they/them default for Sam: "remove it". I had written "his" for Sam in a Linear issue, then changed it to "their" citing the `voice-technical` skill and called "his" a breach. The correction was the error.

**Clarity is the one limit on a pronoun for Sam.** In a doc, a pronoun in a passage that names Sam and another person can read as either. I name Sam, or the other noun, wherever a pronoun could be ambiguous (the `voice-technical` skill, A pronoun has one possible meaning). I wrote "Sam stops rallying and the player earns nothing. They must keep the window open to gain soul." and Josh said "they is ambigous"; the fix named the player. I then wrote the rule as "Sam is agender (they/them)", and Josh corrected it, 2026-12-07: "sam is agender so accepts any pronoun".

**The player is the hand that helps Sam.** The fiction of the player, the cursor glove and Sam playing alone is [[project_player_is_the_hand]].

**Paddle** = the code's name for that character (`paddle.gd`), the component the engine moves and the entity the gear hangs off. It stays in code and identifiers; in prose the character is named.

**Racquet** = a gear item the character holds. Other gear: grip tape, ankle weights, wrist brace, Cadence (audio-coded). Racquets are equipped, not embodied.

**Touch** = player input from a touch screen: "a second touch", "a touch drag", `test_touch_drag_carries_ball_to_court`. I write touch in code, comments, test names, commits and PR text, never finger. Josh, 2026-12-23, on PR #1774: "call it touch not finger". Corrects: #1774's comment and PR body, which said "a second finger's tap", and the older `test_finger_drag_*` names.

**Narrative register is different.** In narrative docs (`designs/narrative/**`, `designs/characters/**`, story prose) the characters are people. Do not call the protagonist a paddle in narrative prose. The protagonist holds a racquet (gear), levitates a ball, lifts off the ground; they are a person doing those things. "Paddle" reads as mechanic-leak in story fiction.

**How to apply:**
- Design / tech / system docs: name the character on each side (the player's side is Sam). Items the character uses (racquets, wraps, weights, charms) are gear. Partners are characters too, and the code calls each one a paddle.
- Narrative / character / story-prose docs: call the character the protagonist (or by name), the partner the partner. Levitation examples use the racquet, the ball, the player, the partner. Never "the paddle".

**Designing item effects / player experience is the people-and-levitation register, not paddle-stats.** When designing what an item does (e.g. the starter items), frame it around the person and their levitation: the mover is a person lifting themselves, the racquet, and the ball on soul, and the rally has verticality from the start. An item makes them levitate, move, or reach differently; it does not "increase paddle move speed." Paddle-stat language (`paddle_size`, `paddle move speed`) is the implementation surface the effect resolves to, never the design lens. Corrected 2026-05-25 on the starter-item design: I proposed "the paddle moves faster"; Josh: "stop paddle talk, these are people now, levitation is the key."

**Why:** corrected 2026-05-15 after a narrative-writer beat used "racquet wrap" as a gear item, treating racquet as the character. The paddle is the character at the mechanic level; that is why the gear set wraps the paddle's body. Sharpened 2026-05-19 after I wrote "a paddle held aloft" as a levitation example in `designs/narrative/soul.md`: in narrative fiction the character is a person, not a paddle. Paddle is system vocab; people is narrative vocab. Widened 2026-12-07: the named character now carries the system register too, and "paddle" lives in code alone. I had written "the paddle" as the agent in the voice-technical examples; Josh: "we name paddle the characters now so for player it is sam".
