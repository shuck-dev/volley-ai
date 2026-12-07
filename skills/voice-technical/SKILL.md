---
name: voice-technical
description: Write technical documentation for Volley (design docs, specs, READMEs, CONTRIBUTING, code-adjacent docs, PR and ticket-adjacent prose). Read before drafting or revising any technical document. Governs what a good technical doc states, how it stays factual, and what prose to cut. First-person writing is voice-personal, in-game copy is voice-copy.
---

# Technical documentation

A technical document exists to make a reader act correctly: build the thing, understand the decision, use the interface. It succeeds when the reader finishes with an accurate model and no unanswered question that the doc was responsible for. It fails when it reads well but says something untrue, or when a reader has to guess what the writer meant.

Two rules sit above every pattern below. State only what is verified. Say it in as few words as carry the meaning.

The verified-claims rule, the em dash and exclamation rules, positive framing, full words and the How information flows and sounds rules also govern `voice-personal` and `voice-copy` (in-game copy), which link here and do not restate them. PR bodies and tickets take their shape from the `pr` and `tickets` skills and their prose from this one.

## State only what is true; get the fact when you lack it

A technical doc is load-bearing. A reader builds on it, so a wrong claim propagates into wrong code. The cost of a guess is not a bad sentence, it is the work built on top of it.

- **Never write a claim you have not checked.** File paths, function names, signatures, types, group names, default values, sequence of events: read the source and confirm each before you write it. A claim that "sounds right" is the tell that you are writing from memory, not from the code.
- **When you lack a fact, get it, do not paper over it.** Read the file, run the command, check the config, ask the person who knows. A doc that reasons around a gap ("the controller presumably resolves this at startup") has planted a guess dressed as fact. If a fact is genuinely unknowable at write time, name it as open: "the eviction order is unspecified; confirm before relying on it."
- **Mark what is proposed versus what exists.** A design doc or plan describes something not built yet, in present tense like any behaviour: "the controller is an autoload", not "would be" or "will be". A spike's dated filename marks its whole text as a proposal. In a doc that mixes today and the plan, the verb of change marks the plan: "the controller becomes an autoload". A reader must always know whether a sentence describes today or the plan.
- **Cite the source that grounds a claim.** A path, a line, a linked doc, an issue number. The reader follows the citation to verify; the writer earns trust by making verification cheap.

## Cut prose that does no work

Technical prose carries information. Any word that carries none is noise between the reader and the fact.

- **No preamble.** Open on the subject, with no greeting such as "Welcome.". "This document describes the approach we will take to..." is throat-clearing; start with what the thing is or does.
- **No filler qualifiers.** "It is worth noting that", "in order to", "for the purposes of", "it should be mentioned", "as previously discussed". Cut them whole; the sentence is complete without them.
- **No hedging as decoration.** "Somewhat", "fairly", "generally", "in most cases" belong only where they state a real bound. If the behaviour has an exception, name the exception; do not gesture at it with "usually".
- **No implementation detail.** A doc says what a thing does and why. File paths, class, method and variable names, and call order stay in the code, so a small code change leaves the doc true. Code docs teach with code, so they carry it (see Examples are real).
- **No restating the obvious.** A section titled "Scene changes" does not open "This section covers the scene changes." The heading did that job.
- **One idea per sentence.** A sentence states one fact. The sentence rule (one independent clause, one comma outside a list) and the paragraph rule (one topic, six sentences at most) are in State behaviour as rules.
- **Full words, no coined abbreviations.** Spell it out in prose as in code: "configuration", "reference", "temporary". The closed shortlist (`id`, `url`, `ui`, `ms`) is the only exception. See the `code-style` skill.

## State behaviour as rules

Vague technical prose comes from two faults: a sentence leaves a slot empty (who acts, on what trigger, by how much, up to what limit), and a term drifts between names. Write every behaviour so each slot is filled and every term is fixed. The rules below are stated in grammatical terms so that each check is unambiguous.

**One rule, one sentence, every slot filled.** A mechanic is a trigger, an actor, an effect and an amount: "When the player buys a ball, the shelf empties that slot." Name the actor as the subject. A sentence with no trigger, no actor or no amount is not a rule yet.

**The subject is the agent; the possessive is the owner.** In an active sentence the grammatical subject is the agent, the entity that performs the verb's action, and a possessive (`'s`, `its`, `their`) names the owner. A locative noun (one naming a place or container: the court, the shop, the kit) is never the subject of an action verb ("plays", "earns", "serves") and never takes a possessive of ownership. It appears as an adverbial of place: "the court plays rallies" becomes "the player's automation runs rallies on the court", and "the court's automation" becomes "the player's automation". A mode noun (one naming a mode, setting or state: autoplay, a tier, a session) holds the same place: the agent is the character who acts under the mode, and the mode appears as an adverbial of condition ("under autoplay", "with autoplay alone"). "A rate predicted from autoplay's own misses" becomes "a rate predicted from Sam's misses under autoplay", and "Autoplay alone earns at that rate for one rally" becomes "With autoplay alone, that rate holds for one rally." A software noun (the game, meaning the software as a whole) is the agent only of software actions: saving, recording, loading, launching. An action in the game's world (earning soul, rallying, collecting) belongs to the player or a named character. "Between sessions, the game earns nothing" becomes "Between sessions, the player earns nothing." Corrects: a mode or locative noun used as the subject of an action verb or as a possessive of ownership, and the software named as the agent of an in-world action.

**Name the agents; do not hide them in an introductory prepositional phrase.** An introductory prepositional phrase whose object is a bare quantifier or pronoun ("With both,", "With them,") leaves the agents unnamed and the subject vague. Make the agents the subject, or refer back with a personal pronoun whose antecedent is the previous sentence's subject. Before: "The feeder and the dog complete the loop. With both, play runs continuously between sessions." After: "The feeder and the dog complete the loop. Together, they keep Sam rallying between sessions." Corrects: an introductory prepositional phrase whose object is a bare quantifier, leaving the agent unnamed.

**The predicate states the function, not a by-product.** In a sentence about a part of the system, the predicate (the verb phrase that says what the subject does) states the part's function: its role in the mechanism. A by-product, a consequence that follows from that role, takes its own sentence after it. Before: "The feeder and the dog extend that time." After: "The feeder and the dog complete the loop. Together, they keep Sam rallying between sessions." Corrects: a predicate stating a by-product instead of the subject's function.

**Open with the keyword that names the condition.** Put the condition before the effect, so a reader skips a rule that does not apply.

| Keyword | Condition | Example |
|---|---|---|
| When | An event | When a rally ends in a miss, the feeder serves the next ball. |
| While | A state that holds | While autoplay is on, Sam tracks the ball. |
| If ... then | An edge case or failure | If the pool is full, then rallies played away earn nothing. |
| Where | An owned upgrade or optional feature | Where the player owns the dog, the dog returns balls to the feeder. |

Keywords combine: "While autoplay is on, when the ball passes Sam, the rally ends." Sources: [EARS, Easy Approach to Requirements Syntax](https://alistairmavin.com/ears/) for the keywords; [Google developer style guide](https://developers.google.com/style), [clause order](https://developers.google.com/style/clause-order) for the condition first.

**A temporal adverbial asserts an order.** An introductory adverbial of time ("After X,", "Once X,", "When X,") states that X comes first, so use it only when X is a precondition of the main clause. Two independent events take separate sentences with no temporal link. Before: "After a notification, the player collects it from Sam." After: "The player collects the pool from Sam at any time. A notification reports the pool when a session starts." Corrects: an introductory temporal adverbial implying a precondition that does not exist.

**Put each edge case in its own If sentence, directly after its rule.** "A purchase can fail" leaves the reader guessing; "If the player has less soul than the price, then the shop refuses the sale" does not. Source: [EARS](https://alistairmavin.com/ears/).

**Present tense, active voice, for behaviour.** "The ball bounces", not "the ball would bounce" or "the ball will bounce". Passive only when the actor is unknown or does not matter. A design not yet built is still described in present tense inside its spike; the spike's date marks it as a proposal. Source: [Google developer style guide](https://developers.google.com/style), [tense](https://developers.google.com/style/tense), [voice](https://developers.google.com/style/voice).

**One term per concept, named after a thing the system has, defined before first use.** Pick the word ("pool", "slot", "post-session time") and use it every time; never swap in a synonym for variety. Build the term on something the game already defines and can point to, such as a session (launch to last save), rather than a loose span or a word with another common meaning: "time away" is vague, "offline" reads as network, "closed" names the window rather than the span, and "post-session time: from a session's last save to the next launch" names the span by its edges. Define a term in the sentence that first uses it, or in the TL;DR. A term the doc uses but defines elsewhere (a mechanic, item, character or system) links its definition at its first mention in each major section where it matters to that section, the TL;DR counting as one section. Within a section, later mentions stay plain. A table may repeat a link where it helps, since a table is read on its own. Headings never carry links. Everyday words and terms the reader already knows stay plain. The link goes to the most specific page: the wiki page or spike that defines the term, or the public GitHub issue when no doc exists yet. A spike links wiki pages and other spikes; a wiki page describes the built game, so it links wiki pages and issues and stands without spikes. Once a wiki page exists for a term a spike links to an issue or another spike for, that link moves to the wiki page, the one edit a spike takes after it lands (A spike is a point-in-time record). Before: "The feeder and the dog complete the loop." After: "The [feeder and the dog](2026-12-06-automation-loop.md) complete the loop." Sources: [Microsoft Writing Style Guide](https://learn.microsoft.com/en-us/style-guide/welcome/), [simple words, concise sentences](https://learn.microsoft.com/en-us/style-guide/word-choice/use-simple-words-concise-sentences) for one term per concept; [Wikipedia Manual of Style](https://en.wikipedia.org/wiki/Wikipedia:Manual_of_Style), [Linking](https://en.wikipedia.org/wiki/Wikipedia:Manual_of_Style/Linking) for the links, from its sections "Duplicate and repeat links" (MOS:DUPLINK: "Link a term at most once per major section, at first occurrence."), "What generally should not be linked" (MOS:OVERLINK), "Link specificity" (MOS:SPECIFICLINK) and, for headings, "General points on linking style". Corrects: a term built on a loose span or a word with another common meaning, and a term defined elsewhere left unlinked at its first mention.

**A specific verb and a named object.** Replace verbs that hide the effect ("handles", "manages", "deals with", "processes", "takes care of") with the effect itself: "the shelf manages purchases" becomes "the shelf removes the bought ball and charges its price". Replace vague quantifiers ("some", "several", "various", "a few", "things") with the count or the named set. Source: [Microsoft Writing Style Guide](https://learn.microsoft.com/en-us/style-guide/welcome/), [simple words, concise sentences](https://learn.microsoft.com/en-us/style-guide/word-choice/use-simple-words-concise-sentences).

**A count clause names the noun and the number.** A clause about quantity names what is counted and gives the count or where the count comes from, with an active verb for each source. "And the automation owned sets how many run" hides both behind a reduced relative clause (a past participle as postmodifier: "the automation owned"); "Sam runs one under autoplay, the feeder adds one per loaded ball, and the dog returns missed balls so rallies continue" names each source and its count. Corrects: a reduced relative clause postmodifying the subject, and a quantity clause with no counted noun.

**Every quantity has a number, a unit and a bound.** "The ball is fast" becomes "the ball starts at 400 px/s and caps at 800 px/s". When the number is unsettled, give the starting value and mark it as tuning; do not drop the number.

**Short sentences, one independent clause each.** Keep a descriptive sentence to 25 words and an instruction to 20, after ASD-STE100. Within that limit, the stress-position length test in How information flows and sounds decides: a sentence with more points to stress than stress positions splits. Give each independent clause its own sentence rather than joining two with a coordinating conjunction (", so", ", and") or hanging a participial phrase on the end (an absolute phrase: "..., each reaching ..."). The one exception is that section's semicolon allowance: a semicolon may join two tightly bound independent clauses, once per paragraph at most. Where the order of the sentences does not already show the link, a conjunctive adverb (therefore, then) at the start of the next sentence carries it (see the next rule). Outside a list, a sentence takes at most one comma. "Closing the game should not cost progress, so the player's automation plays rallies between sessions, each reaching a share of the player's personal best" becomes "Closing the game should not cost progress. Between sessions, the player's automation runs rallies that each reach a share of their personal best." Source: [ASD-STE100 Simplified Technical English](https://www.asd-ste100.org/), the aerospace controlled-language standard; the rules here are taken from secondary sources, since the official text needs registration, such as its [Wikipedia summary](https://en.wikipedia.org/wiki/Simplified_Technical_English). Corrects: two independent clauses joined by the coordinating conjunction "so", with a trailing participial phrase (a comma splice in effect).

**Link each sentence to the one before.** Short sentences need links, or a paragraph reads as a list of separate facts. Where the order of the sentences already makes the link plain, use no conjunctive adverb: reuse the previous sentence's subject, or let a verb that carries continuity ("keeps", "still") link it. Where the link needs stating, open the sentence with a demonstrative (that, this), a conjunctive adverb (then, therefore) or a phrase that points back (without it). A conjunctive adverb opens the sentence or is not used. A sentence that opens on an introductory adverbial phrase ("Between sessions, ...") carries none. The "then" of an If ... then rule is the condition keyword, not a conjunctive adverb, and stays. A demonstrative determiner before a defined term ("that rate", a cohesive device) is the term used as that term, which the word-family rule below allows. Before: "Closing the game should not cost progress. Between sessions, soul therefore accumulates at a rate predicted from Sam's misses under autoplay." After: "Closing the game should not cost progress. Between sessions, soul keeps accumulating at a rate predicted from Sam's misses under autoplay." Before: "The player's personal best caps how long a rally can run. The feeder and the dog extend how long the rate lasts." After: "That rate never assumes a rally longer than the player's personal best. With autoplay alone, that rate holds for one rally. The feeder and the dog complete the loop. Together, they keep Sam rallying between sessions." Where the sentences are independent and a conjunctive adverb or temporal adverbial would assert a false order, link them by given-new chaining (thematic progression, whose theory is the Cohesion and thematic progression rule in How information flows and sounds): open each sentence with given information from the one before, as its theme, through a demonstrative determiner or a personal pronoun, and put the new information at the end. Before: "The soul gathers in a pool with an upgradeable cap. The player collects the pool from Sam at any time. A notification reports the pool when a session starts." After: "The soul gathers in a pool with an upgradeable cap. That pool waits on Sam until the player collects it. The pool's total appears in a notification when a session starts." The given theme is concrete. A possessive determiner on an abstract head noun ("its contents", "its value", "their effect") as the subject leaves the sentence opening on nothing the reader can picture, so name the noun ("the pool's total"). Where a true relation exists between independent sentences (simultaneity, contrast), a conjunctive adverb that states it ("Meanwhile", "Instead") at the sentence start links them without false order. Before: "That pool waits on Sam until the player collects it. Its contents appear in a notification when a session starts." After: "That pool waits on Sam until the player collects it. Meanwhile, each new session opens with a notification of the pool's total." Corrects: adjacent independent clauses with no cohesive device linking them, a conjunctive adverb placed after an introductory adverbial phrase and the subject, consecutive sentences that each open on new information, and a possessive determiner with an abstract head noun as the subject.

**Each word family once across neighbouring sentences.** A word family (the same lemma or a derived form: player, plays, play) appears once in a sentence and the one after it, except a defined term used as that term. In place of that lexical repetition, the second mention takes a different exact verb or a pronoun. "The player's automation plays rallies ... With the dog, play continues" becomes "the player's automation runs rallies that each reach a share of their personal best ... With the dog, rallies continue." Corrects: lexical repetition within one word family (player, plays, play) across adjacent clauses.

**Noun clusters of three words at most.** "The shop shelf slot refill timer" becomes "the timer that refills a shelf slot". Source: [ASD-STE100](https://www.asd-ste100.org/).

**One topic per paragraph, six sentences at most.** When a paragraph turns to a second topic, start a new one.

**Plain verbs over phrasal verbs.** A phrasal verb often has several meanings; a single verb has one. "The dog takes over the fetch" becomes "the dog fetches"; "sets up the court" becomes "places the court". Source: [ASD-STE100](https://www.asd-ste100.org/), one meaning per word.

**Rules and reasons apart.** The Answer section states the rules, neutrally. The reasons go in Why. "The slot empties in place, which feels better" splits into a rule ("the slot empties in place") and a reason ("the layout does not shift under the player's hand"). Source: [Diátaxis](https://diataxis.fr/), [reference](https://diataxis.fr/reference/) and [explanation](https://diataxis.fr/explanation/).

**Name the result, not the act of writing.** "This spike works out how selling works" and "this section explores" report the writing. Say what was found: "Selling returns half the ball's price." A TL;DR is a short paragraph of short sentences that opens with why the spike exists, then give its main conclusions, with no question-and-answer pattern and no meta framing. Corrects: a sentence reporting the act of writing instead of its result, and a TL;DR shaped as questions and answers.

**The why names the problem, not the feeling.** A TL;DR or Problem states what goes wrong for the player without the change, not how the result feels. "Coming back to the game should bring good news" describes a mood; "Closing the game should not cost progress" names what the player loses today. Corrects: a purpose clause describing the outcome's affect instead of the problem solved.

Before marking a technical doc done, read each behaviour sentence and check its slots: trigger, actor, effect, amount, limit. Fill the empty ones or mark them as open.

Each source cited in this section was retrieved 2026-12-07.

## How information flows and sounds

The grammar rules above make each sentence correct. These rules, from linguistics, make sentences read in order and read aloud well. The voice-personal and voice-copy skills apply them too; in-game copy weighs the sound rules most.

### Information structure

**Old information in the topic position, new information in the stress position.** A sentence opens on what the reader already has and ends on what is new and worth weight. Gopen and Swan: "in the topic position the reader needs and expects perspective and context", and "readers naturally emphasize the material that arrives at the end of a sentence." Before: "A notification of the pool's total opens each new session." After: "Each new session opens with a notification of the pool's total." Source: [Gopen and Swan, "The Science of Scientific Writing", American Scientist, 1990](https://www.americanscientist.org/article/the-science-of-scientific-writing), read in full. Corrects: new information in the topic position, or an unstressed word in the stress position.

**The subject sits next to its verb.** Gopen and Swan: "Readers expect a grammatical subject to be followed immediately by the verb." Before: "The expected rally, built for each tier it climbs through from the current ball's miss rates, ends at a miss." After: "The expected rally ends at a miss. The current ball's miss rates set the tier where it ends." Source: Gopen and Swan, as above. Corrects: subject-verb separation.

**A sentence is too long when it has more points to stress than places to stress them.** Gopen and Swan: "A sentence is too long when it has more viable candidates for stress positions than there are stress positions available." One independent clause per sentence stays the default, as the easiest check. A semicolon may join two tightly bound independent clauses, since it creates a second stress position; use at most one per paragraph and prefer a full stop, because frequent semicolons mark machine-written prose. Source: Gopen and Swan, as above. Corrects: more stress-worthy points than stress positions; a semicolon used as a default joiner.

**Characters as subjects, actions as verbs.** Name the character who acts as the subject and put the action in the verb, not in a nominalisation. Before: "The activation of autoplay by the player hands the rally to Sam." After: "When the player turns on autoplay, Sam plays the rally alone." Source: Joseph M. Williams and Joseph Bizup, Style: Lessons in Clarity and Grace, lessons 3 and 4 (read through teaching summaries, not the book). Corrects: an action buried in a nominalisation, or a subject that is not a character.

**Cohesion and thematic progression.** Sentences hold together through reference (that, it), conjunction (meanwhile, instead) and lexical cohesion (the same term repeated). A passage either chains each sentence's theme from the previous sentence's new information, or keeps one theme running. The linking and given-new rules above apply this. Source: M.A.K. Halliday and Ruqaiya Hasan, Cohesion in English (Longman, 1976); František Daneš, "Functional Sentence Perspective and the Organization of the Text" (1974). Cited by title, not yet read.

**End-weight.** Long, heavy elements go at the end of the sentence. Source: Quirk, Greenbaum, Leech and Svartvik, A Comprehensive Grammar of the English Language (Longman, 1985), chapter 18. Cited by title, not yet read.

### Sound

**Read it aloud.** Silent readers hear prose too, so a sentence that trips the tongue trips the eye. Read every TL;DR, heading and line of in-game copy aloud before it ships. Source: [Janet Dean Fodor, "Psycholinguistics cannot escape prosody", Speech Prosody 2002](https://www.isca-archive.org/speechprosody_2002/fodor02_speechprosody.pdf) (implicit prosody); Ursula K. Le Guin, Steering the Craft, chapter 1 (read through excerpts).

**No awkward consonant clusters across a word boundary.** Before: "Its contents appear in a notification." (/ts/ into /k/ into /nts/) After: "the pool's total". Source: Le Guin, as above. Corrects: a consonant cluster across a word boundary that is hard to say.

**Break up sibilant runs.** Several s, z or sh sounds close together hiss unless chosen on purpose. Source: Le Guin, as above.

**End on a stressed content word; avoid stress clashes.** A sentence ends on a word that carries stress, not on a pronoun. Before: "Tap to collect it." After: "Tap to collect the pool." Source: the sound side of the stress position, Gopen and Swan, as above. Corrects: an unstressed pronoun in the stress position.

## Structure carries the meaning

- **Lead each document with the problem or the purpose.** Why this exists and what it is for, before how it works. A reader who does not know why should not have to infer it from the mechanics.
- **State the core idea once, plainly, near the top.** If a design turns on one insight (invert the wiring; the controller holds nothing), name it in a sentence a reader can carry, then let the detail follow from it.
- **Order by dependency, not by discovery.** Present a concept before the thing that uses it. The reader should never meet a term they have not been given.
- **Collapse repeated mechanics into a table or list.** Nine parallel "how X resolves" paragraphs are a table with two columns. A table a reader scans beats prose they must parse.
- **One topic, one section.** When two sections cover the same subject (tunables under two headings, blank lines split by language), merge them into one, with the narrower case inside it.
- **A heading names its content, not its rhetoric.** "Bounds become Area2D zones" tells the reader what is inside; "A better approach" does not.

## The opening answers what and why

A spec or design doc opens with a short paragraph that answers two questions for a reader who knows the project but not this doc:

- **What does it do?** The change being made, with enough shape per affected surface to be unambiguous.
- **Why does it exist?** The payoff the change delivers that the current state does not. "Because the design says so" is circular; the design was decided for a reason, and that reason is the why.

Write for the cold insider: someone who knows the game and its terms of art (`friendship-bound`, `venue`, `side-miss` need no inline definition; their first mention in each major section links where they are defined, under One term per concept) but has not read this doc. Not the stranger (the README serves them), not a memory-wiped future self (the doc's body serves them). Then strip every sentence that fails that test: explaining the game, paraphrasing the title, naming defaults any project shares, repeating what an insider knows.

The openings that fail: a narrative hook (wrong genre), title-restatement (zero information), describing existing state instead of the change, opaque shorthand, over-explaining from first principles, what-without-why, and why-because-design. Run two checks on a draft opening: could a reader state in one sentence what this changes, and what the reader gains that they did not have before? If either fails, expand that half.

## Precision in the details

- **When a doc must name code (a contributor convention, a tool's interface), name it exactly as the code does.** `ItemDragController`, `&"drop_targets"`, `register_target()`. A near-miss name (`DragController`, `drop_target group`) sends the reader to the wrong symbol.
- **Code, paths, and identifiers go in backticks.** The reader must see at a glance what is a literal token and what is prose.
- **Numbers are exact.** "A 1600x720 rectangle", not "a large rectangle". If the number is a decision, the reader needs it; if it is arbitrary, say so.
- **Diagrams for state and flow.** A state machine, a sequence of events, a node tree: a `mermaid` diagram carries it better than a paragraph. Reach for one when the relationship is structural.
- **Examples are real.** A code sample in a doc must be code that would run or a faithful sketch clearly marked as such. A plausible-looking example that would not compile teaches the reader something false. Game docs (the docs that explain the game: its mechanics, loop, items and fiction, such as the README's game description and design docs) change only when gameplay changes, so a refactor, rename, file move or tooling change leaves them true: a tool is named by what it does, and the codebase's paths, class and method names and tool paths stay in the code. Code docs (`BEST_PRACTICES.md`, `CODE_STYLE.md` and other docs about how the code is written) teach with code examples, real ones from the repo included ([[feedback_design_docs_concise]]).

## What a technical doc is not

- Not an essay. It argues nothing for effect; it states what is and, in a design, what the build makes it, in present tense.
- Not a narrative. Events are ordered by dependency and causation, not told as a story.
- Not persuasive prose. A design doc lays out an idea and its rough shape, and a decision record states a choice and its reasoning; neither sells it. What a design doc holds and leaves out is in `docs/process/design-docs.md`. If a choice needs defending, give the trade-off plainly and let it stand.
- Not padded to look thorough. Length is a cost. A one-paragraph answer that is complete beats a page that circles.
- Not decorated. No metaphor, no rhetorical build, no loaded close, no folksy turn ("the kinder call"): state the instruction plainly. The last sentence states a fact or ends; it does not land a punch.
- Not em dashes. Full stops, colons and commas, with a semicolon once per paragraph at most (see How information flows and sounds).
- Not exclamation marks, except inside `Volley!`. Nothing follows its `!` directly: word the sentence so the name sits inside it ("keep Volley! code easy to change", not "in Volley!: the rules"). A possessive `Volley!'s` and a quoted trademark are fine.

## Positive framing

Describe what the system is and does, not what it lacks. "The controller queries the group on release" carries the reader forward; "the controller no longer holds a list" fences an absence and leaves the actual behaviour unstated. When a doc must reference a retired approach for context, name it once as a tucked "replacing X" and move on. This is the `state_positive_shape` rule applied to docs: lead with the practice, not the thing being removed.

## A spike is a point-in-time record

A spike under `docs/spikes/` records what was known and chosen when it landed, and it keeps that text. When later work moves past it, the change lives in the code, the PR and, if the design moves, a design doc. A doc pass that finds a spike contradicting the build leaves the spike as written and reports it as a no-op.

A spike's links are navigation, so they are the one exception: a spike keeps its text as written, but a link that went to an issue or another spike moves to the wiki page once one exists. When I write a wiki page, I find the spike links to the same subject's issue or spike and retarget each to the new page in the same change. A reviewer reports a spike link that now has a wiki page as a fix, not as staleness. This is step 6 of the loop in `docs/process/design-docs.md`.

Every new spike uses the fixed sections that `docs/process/design-docs.md` sets out under "The sections", in order: TL;DR (a short paragraph of short sentences), Problem, Answer, Why (short paragraphs, one reason each), Alternatives (optional), Open Questions (optional, always last). Read that doc for what each section holds. The spike is prose: a table for things that compare, a list only for items that are truly parallel, reasoning in paragraphs. Spikes written before the format keep their own shape.

`docs/` holds two things: `docs/spikes/` and the root game wiki. Old plans, concept docs and narrative docs are spikes. A spike is named `YYYY-MM-DD-name.md`, and the filename is the only place its date appears. The date is when the spike's content began, traced through splits, moves and rewrites with `git log -S` on its distinctive text as well as `git log --follow`, so a split doc keeps its original date. The spikes index is one table, newest first, with the columns Date, Spike and The question, the question in the past tense. It carries no status label (Open, Standing, Replaced): a point-in-time record turns any status stale, and the wiki states what holds now. See [[feedback_design_docs_concise]].

## Match the review to the doc's state

A draft and a shipping doc want different scrutiny. On a mid-iteration draft, structure is what matters: does it say what it needs to, in the right order, with cross-references that still resolve and load-bearing claims intact through a rewrite. Grammar, filler, and AI-tell vocabulary are a final-pass concern; flagging them on a draft is noise, because none of it breaks anything until the doc ships. When reviewing, read the draft for structure and the shipping doc for polish.

## Check before done

1. Is every factual claim (path, name, signature, number, sequence) something you read and confirmed, not recalled? If any is from memory, verify it now.
2. Is every behaviour in present tense, with what is proposed marked by the spike's date or a verb of change, never by "would" or "will"?
3. Can a reader who knows nothing of this work read the opening and know why the doc exists, stated as what goes wrong for the player without the change rather than how the result feels?
4. Is every term built on a thing the system has, and does it appear before the thing that uses it? Does each term defined elsewhere link its page, spike or issue at its first mention in each major section where it matters, with no links in headings and no links on everyday words?
5. Read each paragraph and cut every word that carries no information. Most first drafts lose a quarter of their length and nothing else.
6. Is there a guess anywhere, a "presumably" or a reasoned-around gap? Replace it with a checked fact or an explicit open question.
7. Does every behaviour sentence fill its slots (trigger, actor, effect, amount, limit), with the condition keyword first and an introductory temporal adverbial only where its event is a precondition of the main clause, and does each count clause name what it counts and the count?
8. Is each action verb's subject the agent that performs it, its predicate the part's function rather than a by-product, and each possessive the true owner, with a locative or mode noun only as an adverbial of place or condition, the game as agent only of software actions, and no agent hidden in an introductory prepositional phrase such as "With both,"?
9. Does each sentence hold one independent clause, with at most one comma outside a list, link to the sentence before through sentence order, a shared subject, a sentence-initial conjunctive adverb or, where the sentences have no logical order, given-new chaining that opens each on given, concrete information, and use each word family once across it and the sentence before, defined terms aside?
10. Does each sentence open on given information in the topic position and end on new, stressed information in the stress position, with its subject next to its verb? Does each paragraph hold at most one semicolon? Read every TL;DR, heading and line of copy aloud: does each one say smoothly, with no clotted consonants or sibilant runs, and end on a stressed content word?
