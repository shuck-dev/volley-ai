---
name: voice-technical
description: Write technical prose for Volley (design docs, specs, READMEs, CONTRIBUTING, code-adjacent docs, PR and issue-adjacent prose). Read before drafting or revising any technical document. This file holds the rules for every sentence. docs.md, beside it, adds the rules for whole documents, spikes and wiki pages, and health.md the rules for Linear health updates. Essays are voice-essay, first-person writing is voice-personal, in-game copy is voice-copy.
---

# Technical writing

A technical text makes a reader act correctly. State only what is verified, in as few words as carry the meaning.

**What to open.** For a PR body, an issue, a commit or a comment, this file holds the prose rules. Their shape comes from the `pr`, `issues`, `commits` and `code-comments` skills. For a document (a design doc, spec, spike, wiki page, README, CONTRIBUTING, process doc, code doc or Linear document), read [docs.md](docs.md) too. For a Linear health update, read [health.md](health.md) too. [history.md](history.md) holds where each rule came from, with its sources and more examples. I open it to change a rule or to settle a doubtful case.

`voice-personal` and `voice-copy` take these rules from here: verified claims, no em dashes, exclamation marks only in `Volley!`, positive framing, full words, British spelling, saying what a thing literally does (15), no neat opposed pair set for its sound (18), the points to stress test in 29 without its word limits, and How information flows and sounds without the six-sentence limit. They link here and do not restate them. `voice-essay` names the rules it takes.

## Facts

1. **Write from the thing.** Look at the code, the game or the config, find out what is true, then write that. When a sentence reads badly, put it away and write a new one. Do not swap its words.
2. **Check every claim at its source:** paths, names, signatures, defaults, order of events. "Presumably" marks a guess. Get the fact, or name it as open.
3. **Show what exists and what is planned.** Both take the present tense. A spike's date marks its whole text as a proposal. In a mixed doc a verb of change marks the plan: "the controller becomes an autoload".
4. **Link or cite what grounds a claim.**
5. **Name code exactly as the code does, in backticks.** Examples run, or are marked as sketches.
6. **Name the result, not the writing.** "Selling returns half the ball's price", not "This explores selling".
7. **The why is the problem, not the feeling.** "Closing the game should not cost progress", not "Coming back should bring good news".

## Words

8. **Cut words that carry nothing:** preamble, "it is worth noting", "in order to", decorative hedges ("fairly", "usually"), a heading said again. If there is an exception, name it.
9. **Full words.** Only `id`, `url`, `ui` and `ms` are short.
10. **British spelling with -ise.** Godot API names keep the engine's spelling.
11. **One name per thing, every time.** Name it after something the system has, and define a new term in a short sentence just before its first use. A term the reader knows, or one that links to its page, needs no definition. Avoid a word with another common meaning ("offline" reads as network). Put the meaning in the verb, not behind "the stretch" or "the part where". Define a span by its start and end events: "Post-session time runs from a session's last save to the next launch." Where an event could be more than one thing ("the close"), write it as a clause: "when the game closes".
12. **Exact verbs and named things.** "Handles", "manages" and "processes" hide the effect, so state the effect. "Some", "various" and "things" become the count or the names. A group word such as "automation" becomes its members (Sam playing alone, the feeder and the dog) where they matter to the claim. It can stay in a heading, a table label or a topic sentence whose paragraph names them.
13. **Plain verbs over phrasal verbs,** unless the single verb is stiffer: "turns on" beats "activates".
14. **Noun clusters of up to three words.** "The shop shelf slot refill timer" becomes "the timer that refills a shelf slot".
15. **Say what a thing literally does.** An inanimate or abstract thing can be the subject of what it really does ("the arrow pointed up", "the check flags a missing blank line"), and never takes a human's verb. A manual does not say, a test does not catch, a review does not find, a change does not reveal, and code does not want or know. Make the person who acts the subject, or quote directly. "Taught the check to want a blank line" becomes "Added a rule to the check for a blank line". A sound is played: "each mote pops" becomes "a pop is played when each mote lands".
16. **No "own" after a possessive.** "Sam's own misses" becomes "Sam's misses". For contrast, say "separate".
17. **Say what is there.** "No longer holds a list" becomes what it does now. "If the player does not own the dog" becomes "Without the dog". Name a retired approach once, as "replacing X".
18. **No metaphor, no selling and no closing punch.** Say what happens, not a neat opposed pair set for its sound ("kept the words and lost the typing"). By Gru's reading, this covers any line written to sound clever. No em dashes. No exclamation marks except in `Volley!`. No other punctuation follows its `!`, apart from `Volley!'s` and a quoted trademark.

## Behaviour

19. **Fill every slot the behaviour has:** trigger, actor, effect, amount, limit. "On a timer, the feeder serves loaded balls up to its set number in play." No actor is needed when the sentence is about the thing acted on: "When the player buys a ball, the slot on the shelf is emptied."
20. **Condition first, by its keyword.** When: an event. While: a state that lasts. If ... then: an edge case or failure, straight after its rule. Where: an owned upgrade or option. With two conditions, the second may follow the effect: "While Sam plays alone, the rally ends when the ball passes Sam."
21. **The subject is whoever acts.** Places and modes do not act or own: "the court plays rallies" becomes "Sam runs rallies on the court". The game acts only as software, such as saving or loading. The player earns, not the game. "With both, play continues" hides the actors, so name them.
22. **Present tense, active voice.** Use the passive when the sentence is about the thing acted on, after a noun (31), and in a health update.
23. **Say what a part is for, then what follows from it,** in separate sentences. "The feeder and the dog complete the loop. Together, they keep Sam rallying."
24. **Give every quantity an exact number, a unit and a limit,** and name what is counted. Give an unsettled number its starting value, marked as tuning. If a number is arbitrary, say so. A game doc states the relation instead of a tuning value (docs.md). "Up to" states a maximum. Put the unit inside the phrase: "the most hits in one rally", not "the longest rally, in hits". Name only a unit the claim has: "the hours the game is closed" is false for ten minutes.
25. **Use "after", "once" and "when" only where the first thing must come first.**
26. **A linking word has one clear meaning.** "As" and "since" can mean time or cause, and "while", "with" and "by" have several senses too. Where a reader could take either meaning, use "because", "during", "whereas" or "if", or restate.
27. **Verbs keep their objects, and a giving verb keeps its receiver.** "The rally pays" becomes "the player earns soul from the rally". "Limits how much the pool holds" becomes "sets the pool's maximum soul".
28. **In a summary, state what gets what, and how it is worked out.** "These endings give every rally a chance" is empty. Write "Chained hit by hit, the miss chances give the probability that a rally ends at each length".

## Sentences

29. **One fact, with its cause.** Up to 25 words, 40 with a cause, 20 for an instruction. Two short facts about one thing can share an "and". A semicolon may join two tightly bound facts. Split anything else, including a trailing "each reaching ...". Within those limits, a sentence is too long when it has more points to stress than places to stress them. The place is the end of the sentence, and a semicolon adds one.
30. **One comma at most outside a list, and none before a "because" that gives the reason.** After a negative, add the comma only where it decides the meaning: "Sam didn't miss, because the ball was slow." Without it, Sam may have missed for another reason.
31. **Put the action after the noun, then who did it.** "An upgrade the player buys" becomes "an upgrade bought by the player". Keep the order for a pronoun ("the card you tapped") and a verb with no passive ("types that JSON doesn't have"). If the change would drop a "can" or "used to", write a different sentence.
32. **Do not stack "the X that Y with the Z".** Use a possessive or a short participle. Hang no participle after a list: "serve, rally and fetch, repeated" becomes "the cycle of serve, rally and fetch that runs without input".
33. **A pronoun has one possible meaning,** or the noun is repeated. Any pronoun is right for Sam. Where another person is near, name Sam.
34. **Keep two forms of one word apart.** "Plays rallies ... play continues" becomes "runs rallies ... rallies continue". Do not repeat a preposition across a pair either: "starts at X and ends at Y" becomes "from X to Y".

## How information flows and sounds

35. **Open on what the reader knows and end on what is new,** unless the sentence is about the new thing. "A notification of the total opens each session" becomes "Each session opens with a notification of the pool's total." When a sentence is clunky or ends weakly, try it in reverse before writing a new one (1).
36. **Keep the subject beside its verb, and long parts at the end.**
37. **The one who acts is the subject, and the action is the verb.** "The release of control hands over the rally" becomes "When the player lets go, Sam rallies alone".
38. **Link each sentence to the last** by order, by keeping its subject, by repeating the name ("that pool"), with a word that continues ("keeps", "still"), or with "then", "therefore", "meanwhile" or "instead" at the start. "This" or "it" alone links only where it can mean one thing. "Its contents" opens on nothing the reader can picture, so name the thing. Do not add "therefore" where the order shows it.
39. **A paragraph has one topic, up to six sentences and a first sentence that names where it goes.** Every sentence moves along that line. At most one semicolon.
40. **Read it aloud.** Fix clusters that trip the tongue and runs of s. End on a stressed word: "Tap to collect the pool", not "collect it".

## Check before done

Read from the top: the whole text, then each paragraph, then each sentence. For a document, run the checks in docs.md first, since text may move.

- **Claims:** I read the source for each one.
- **Each paragraph:** I can name its one line, and no sentence leaves it.
- **Each behaviour:** I point to each slot it has (19), or mark the gap as open.
- **Each subject, verb and possessive:** it is who acts, what happens and who owns it, literally.
- **Each term:** it has one name, and is known, linked or defined before use.
- **Each sentence:** I count its facts, commas and words.
- **Last pass:** I read it aloud and cut every word that can go. A first draft often loses a quarter.

On a draft, review structure and claims. Leave the wording until it is about to ship.
