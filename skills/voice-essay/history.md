# Where the voice-essay rules came from

`SKILL.md` holds the rules in use. This file holds Josh's words behind them, the fault each one named and where the rule now lives. The wording of every rule is Gru's, distilled from the two old files below and these quotes.

## The guidance it brings back

- The original voice skill: `git show 4b11249^:skills/voice/SKILL.md` in volley-ai, its last version before it was rewritten for technical documents in 4b11249 on 2026-07-25.
- `ai/STYLE.md`: `git show 2ee37a93^:ai/STYLE.md` in volley. It was removed in #1135 on 2026-07-25.

Josh, 2027-01-02, on a line in the game cursor essay (volley PR #1918): "ai tic kept the words and lost the typing is that one in the rules?", then "was it in the og skill?". Gru found that the two old files covered most of his essay corrections that day, and asked whether to bring the old guidance back, for essays only. Josh: "the voice skill is important and so are those rules but I don't want it bloated either". The skill therefore stays short.

Josh, 2027-01-02, on a draft of 425 words: "is that too short?" Gru judged it slightly short because it had no examples, and added the examples, how a paragraph ends, and saying what a person made before quoting them. Later that day "made" became "built, wrote or founded" in rule 4, from Naming in the old `ai/STYLE.md`.

Josh, 2027-01-02: "ok do another blind review with this news skill". Two readers each judged a draft of the game cursor essay and the guide. The changes that followed are Gru's.

- The first found the essay "dull", and nothing in the guide that asks for interest. Rule 3 now asks that the reader wants to know something, the examples in rules 3 and 6 no longer break rules 2 and 8, rule 7 covers headings, and a reader who has not seen the thread says what it is (now step 5 of `workflow.md`).
- The second read a later draft, would read on "mildly to strongly", and was about 60% sure of the thread. One heading gave away what its section was about to show, which rule 7 now covers.

## The workflow

Josh, 2027-01-02: "we should also write down this workflow for essay writing as the blind testing works different from a battle". On the first finished draft, the same day: "this length is unsatisfying as it does not work that well as research we want to understand all the different ways of cursor controls and how that developed over time, the human element works well". Gru then planned to grow it to about 5,000 words, and Josh answered, the same day: "does not need to be grand we are still focused on how prior art can help volley".

The steps in `workflow.md`, and the reasons here, are Gru's reading of what worked and what did not on that essay:

- **Scope first, from what Volley needs to learn (1):** the essay was first too thin and then planned too grand, because its scope was never agreed. Starting from Volley's decisions, and telling Josh what the essay means for Volley apart from it, is Gru's reading of "how prior art can help volley".
- **People in the research and the plan (2, 3):** Josh said the human element works well.
- **A new blind reader each time (5, 9):** a reader who has seen a draft is not blind.
- **A separate fact check (6):** Gru had invented an event to open on a scene, and Josh caught it ("but is this true?", below).
- **The same fault elsewhere (8):** Josh quotes one line, and the fault can sit in others.
- **The two originals, before drafting and before Josh sees a draft (4):** Josh, 2027-01-02, after his notes on the manual and Alan Kay: "did you take another look at the old skill ?" Gru had not, and found that both originals covered his corrections.
- **Every line he has rejected (8):** Josh rejected "An arrow points with its tip" on 2027-01-02. Gru kept it in two later drafts, and Josh asked for it to be cut the same day.
- **The docs review last (10):** a pass on wording is wasted on parts that will still change.

## Josh's corrections on the game cursor essay

2027-01-01:

- "look at the other research docs it needs more than that"
  - Fault: the brief asked for a short summary of findings.
  - Now: What carries over, "a full essay".
- "make sure in personal/essay voice"
  - Now: the whole skill.
- "i lt does not need me in it this is not persuasive"
  - Fault: Gru had proposed Josh's "I" and an argument to win.
  - Now: What carries over. No first person at all is Gru's reading.
- "no volley research is focused on prior art"
  - Fault: Gru had proposed ending on Volley's glove, and read this as "no, Volley research is focused on prior art".
  - Now: What carries over. It holds for new research docs, and every existing one stays as it is (also `voice-technical`'s docs.md 26). Both are Gru's reading.

2027-01-02:

- "in the essay i think you are overusing commas and some sentences don't have enough context earlier to be understandable"
  - Fault: heavy commas, and people and games the reader could not place.
  - Now: rules 4 and 6.
- "should be more integrated, i don't want to know I'm reading expo"
  - Fault: blocks of explanation that stopped the story.
  - Now: rule 4.
- "King Graham will not take a step until you have lined up his feet. Choose ?"
  - Fault: he quoted the opening back to where it lost him, an instruction to use a thing not yet shown.
  - Now: rule 4.
- "but is this true? King Graham will not take a step until you have lined up his fee"
  - Fault: Gru had invented the event to open on a scene.
  - Now: rule 2.
- "i don't understand what aim with feet means"
  - Fault: the point came before the picture it rests on.
  - Now: rule 4.
- "you should prob mention this is classic point and click not some weird controls"
  - Fault: the odd pointer came with no word that the game around it is ordinary.
  - Now: rule 4.
- "have another look at the rules and what other essays do stuff like An arrow points with its tip does not work there needs to be flow what areas you trying to say and convey to the reader"
  - Fault: short flat statements, none leading to the next.
  - Now: rules 1, 5 and 6. Gru also drew on Marcin Wichary, ["The curse of the cursor"](https://unsung.aresluna.org/the-curse-of-the-cursor/), and Jimmy Maher, ["Sam and Max Hit the Road"](https://www.filfre.net/2019/06/sam-and-max-hit-the-road/).
- "it's too self explanatory"
  - Fault: Gru wrote the thread into the essay.
  - Now: rules 1 and 7.
- "ai tic kept the words and lost the typing is that one in the rules?"
  - Fault: a neat opposed pair set for its sound.
  - Now: rule 8, and `voice-technical` 18 for all prose.
- "do well need past tense? these games still exist"
  - Fault: "*Dogz* and *Catz* were pets that lived on your computer" put games that still exist in the past.
  - Now: rule 4. Present tense for what a game does, and past for what people did, is Gru's reading.
- "what does this add Dogz* and *Catz* had no Graham in them"
  - Fault: the line was there only to hook onto the section before, and it said what the games lack before the reader knew what they are.
  - Now: rule 5. Gru first wrote it as "A new section answers that question through its subject, with no line that only links back", and then broke it again. The next note added the example.
- "you keep linking a negative but it does not work 1997) there is no order for marching"
  - Fault: a repeat of the note above. "In *Dungeon Keeper* (1997) there is no order for marching" opened a section on what the game lacks next to the last one. It became "In *Dungeon Keeper* (1997) you run a dungeon full of monsters".
  - Now: rule 5, which names the shape he caught twice. The wording is Gru's.
- "says the manual doesn't speak", then "the rule is using active for inanimate"
  - Fault: "says the manual" after a quotation. Gru first read it as a rule about manuals, and Josh corrected that.
  - Now: What carries over, `voice-technical` 15, widened to match "Inanimate things doing human work" in the old `ai/STYLE.md`.
- "no year? mid-1980s"
  - Fault: "went home one Christmas in the mid-1980s". The year, 1985, was one search away.
  - Now: rule 3. Looking for the year before writing a vague date is Gru's reading.
- "cut That is most likely the arrow on your screen now." and "arrow points with its tip, whichever way it leans cut"
  - Fault: both lines only commented on what came before.
  - Now: rule 7, which already covered them.
- "picture of what?"
  - Fault: "when you choose what he should do next, the pointer becomes a picture of it". No noun stood behind "it".
  - Now: What carries over, `voice-technical` 33. Taking that rule is Gru's reading.
- "called alan switch around"
  - Fault: "a computer scientist called Alan Kay". It became "Alan Kay, a computer scientist,".
  - Now: no rule. By Gru's reading, the note was about that one sentence. Josh's published essay has "a Finnish computer-science student named Linus Torvalds", so either order can be right.
- "stood straight up little clunky"
  - Fault: a clumsy phrase in a plain statement about an arrow. It became "the arrow pointed up".
  - Now: no new rule. Exact verbs (`voice-technical` 12) already carried over.
- "this acts as a question and answer but doesn't answer", then "don't think the quote works"
  - Fault: a split quotation from Tim Schafer. The team "asked themselves why the verbs couldn't "just appear right where your cursor is"", and "Because that's where your eye is" came after it as if in reply. A second try still split the quotation. It became "So the team moved the verbs to the pointer, where you were already looking".
  - Now: rule 2, with the next note.
- "why quote the deploy cursor will not appe" (he stopped typing there)
  - Fault: a split quotation from the *Command & Conquer* manual, "the deploy cursor will not appear", where the exact words did not matter. It became "the pointer for unpacking it never appears".
  - Now: rule 2. This was his second note that day on a quotation, after "don't think the quote works", so it earned a rule. The wording is Gru's.
- "later game what game?"
  - Fault: "In a later game from the same company" left the game unnamed. It became "In *The Curse of Monkey Island* (1997)".
  - Now: no new rule.
- "second half looses the thread a little and just describes cursors, we also don't have a conclusion of what makes a good game cursor"
  - Fault: later sections added examples without moving the question on, and the essay stopped with no conclusion. Gru had left one out because of "no case to argue" and "no moral".
  - Now: What carries over, rules 1 and 7, and step 3 of `workflow.md`. Keeping the conclusion to the last section, and resting it on cases already met, is Gru's reading.
- "first para of the conclusion blases through without thought" (sic), then, of a redraft, "in conclusion last sentences sounds the same boring"
  - Fault: the conclusion ran through the people again, in sentences built the same way. Josh then asked for the next two paragraphs to get the same treatment and for the last sentence of the fourth to be reversed, and agreed to the result.
  - Now: rule 6 and What carries over. Varying how sentences are built, giving the reason rather than another event or date, and stopping to say what the cases mean are Gru's reading.
- "because there was typing is clunky try reverse", then "reverse last", then "could reverse be added to rules and consider og skill?" On which skill he meant: "like history"
  - Fault: two sentences in the conclusion were in the wrong order. "Gilbert could see the thing he wanted and couldn't get at it, because there was typing in the way" became "the typing stood between Gilbert and the thing he wanted. He could see it right there, and he couldn't get at it." "A good cursor gives you something back when you touch a thing, whether or not you needed to touch it" became "Whether or not you needed to touch a thing, a good cursor gives you something back when you do".
  - Now: rules 5 and 6, and `voice-technical` 35 for the reverse. The two originals (above) already held the rest: Cadence, Paragraph closes and Integrate the sentences in the voice skill, and Rhythm and end-stress and Paragraphs end on the loaded sentence in `ai/STYLE.md`. Neither has the reverse, which is Josh's. Gru later proposed cutting "when you do" from the second example, because the original voice skill calls that kind of ending weak, and Josh agreed the same day ("y"). The sentence now ends "a good cursor gives you something back." Where the originals allow a neat opposed pair, rule 8 wins, by Gru's reading.
