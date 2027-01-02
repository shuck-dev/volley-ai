# Whole documents

These rules add to [SKILL.md](SKILL.md) for design docs, spikes, research docs, wiki pages, READMEs and process docs. A research doc takes every rule in both files except those listed in 28. [history.md](history.md) holds their sources.

## The opening

1. **Say what it does and why it exists,** in a short paragraph. Then state the one idea the rest turns on.
2. **The why names the problem today and what the change gives.** "Because the design says so" is no reason. Describe the change, not today's state in its place.
3. **Write for someone who knows the game but not this doc.** Leave out what they know.
4. **A TL;DR opens with why, then gives the main results,** in short sentences with no questions. It states each main quantity once in real units before it uses a label such as "the rate".

## Order and sections

5. **Least detail to most.** A spike runs TL;DR, Problem, Answer, Why, Alternatives, Open Questions, then Terms. The Answer runs from overview to rules to edge cases.
6. **Order by need.** A concept comes before the thing that uses it.
7. **One topic, one section, each rule once.** Cut a second statement. Only the TL;DR and the Terms table may repeat.
8. **Rules in the Answer, reasons in Why,** under the same few group headings in the same order. A behaviour's cause stays with the behaviour.
9. **A heading names its content.** One grammatical form across the doc, no links.
10. **Repeated mechanics become a table.** Its header asks the question every cell answers.
11. **A diagram for states, sequences and node trees.** Use `mermaid`.
12. **Link a term at its first mention in each major section where it matters,** to the most specific page that defines it. With no page yet, link the public GitHub issue. Everyday words stay plain.
13. **A Terms table holds the formal definitions.** The casual one still comes just before the first use.

## What a doc holds

A game doc explains the game: its mechanics, loop, items and fiction. Wiki pages, design docs and the README's game description are game docs. A spike is a design doc that may also carry starting values (15). Issues, code docs and Linear build-detail docs are not game docs.

14. **What a thing does and why.** Paths, class, method and variable names and call order stay in the code, so a small code change leaves the doc true. Name a tool by what it does. Two places are exceptions: a wiki page's build section (20), and docs about the code, such as `BEST_PRACTICES.md`, a refactor plan or a build-detail doc, which name real code.
15. **No tuning values in a game doc.** State the relation: "the top tier's ceiling is the ball's max speed". A spike or an issue's build-detail doc gives the starting value, marked as tuning.
16. **A wiki page or process doc about the game says only what the game does now, in positive statements.** Plans live in spikes and issues. No list of what the game leaves out.
17. **Work divides by feature and asset, never by team.** Everyone owns a feature. An asset belongs to the person who made it. Name that person, with no hand-off between groups.
18. **It states. It does not argue, sell or tell a story.** Give a choice's trade-off plainly and let it stand. Short and complete beats long.
19. **Old plans, concept docs and narrative docs are spikes,** and live in `docs/spikes/`. The game wiki says what is true now. `docs/process/design-docs.md` sets out what a design doc contains.

## Wiki pages

20. **What it is, how it plays, then how it is built.** The build section is short. It gives the few facts the code does not show at a glance: the states everything depends on, which class owns what, a surprise, how to add one. Member lists, signal names, call order and full diagrams go stale, so they stay in the code.
21. **A rule about one class goes in that thing's build section.** A rule for the whole codebase goes in a code doc.
22. **A wiki page links wiki pages and issues, never spikes.**

## Spikes

23. **A spike is a record of its date and keeps its text.** When the build moves past it, leave it, and report that as no change needed. It links wiki pages and other spikes, or an issue where neither exists. Its links are the exception to keeping the text: when a wiki page appears, retarget spike links for that subject to it in the same change.
24. **Use the sections in `docs/process/design-docs.md`.** Prose by default, a table to compare, a list only for parallel items. Older spikes keep their shape.
25. **Name it `YYYY-MM-DD-name.md`,** the only place its date appears. The date is when the content began, traced with `git log -S` and `git log --follow`. A split spike keeps its original date. The index is one table, newest first: Date, Spike, The question, in the past tense, with no status.

## Research docs

26. **A new research doc in `docs/research/` is about prior art.** It covers what other games and people have done, and leaves Volley out, the ending included.
27. **It is a full essay, not a short summary of findings.** The essay voice, by Gru's reading, is curious and plain, and tells the history through people, dates and scenes. Josh's "I" stays out because he said the essay "does not need me in it". No first person at all is Gru's reading of that.
28. **By Gru's reading, it takes every rule in [SKILL.md](SKILL.md) and this file except these:**
    - Present tense (SKILL.md 3 and 22), because history is told in the past.
    - The problem as the why (SKILL.md 7), because an essay has no problem to solve.
    - Saying only what is there (SKILL.md 17), but only where the history has to say what stopped or what was missing.
    - The opening and its order (1, 2, 4, 5 and 8), because an essay opens on a scene and has no TL;DR, Answer or Why.
    - The reader who knows the game (3), because an essay's reader may not know the games (30).
    - The Terms table (13) and the definition just before a term's first use (13 and SKILL.md 11), because the scene explains a term (30). Two checks go with them: "Is each new term defined or linked before it is used?" in Check the document, and only the "known, linked or defined before use" half of "Each term" in SKILL.md. One name per thing still holds.
    - The ban on telling a story (18). The rest of 18 holds, so it does not argue or sell.
    - "Not an essay", "Not a narrative" and the present tense in [history.md](history.md) (What a technical doc is not).
    - The first two questions in Check the document, about what the player loses and whether the TL;DR, Answer, Why and Terms agree.
29. **Every existing research doc stays as it is,** such as `the-case-for-open-development.md`, which argues a case, and `visual-positioning.md`, which has a section on Volley. [history.md](history.md) (Research docs) holds Josh's words and which parts are Gru's reading.
30. **By Gru's reading, the reader learns who or what something is from what it does in the scene.** A scene is a claim too, so each thing that happens in it comes from a source (SKILL.md 2). The reader has played none of the games. A few plain words of context, such as the kind of game, are welcome, but no block of explanation stops the story to define a thing. The scene shows a thing, and what is ordinary about it, before it tells the reader to use it or says what is odd. An idea comes out of a comparison between two games already shown. A later section's detail waits until the reader can place it. Fix a comma finding (SKILL.md 30) when it is found, even on a draft. The fix keeps the links between sentences (31).
31. **By Gru's reading, an essay follows one thread.** Before drafting, write down in one sentence what the essay says to its reader. Each paragraph has one job on that thread and answers a question raised by the paragraph before it. Put the links into words such as "but", "so", "yet" and "because". A fact appears only where the thread needs it. A sentence that could move elsewhere without loss is a fact with no job. SKILL.md 38 and 39 hold the rules inside a paragraph.

## Check the document

- Could a reader say in one sentence what this changes, and what the player, or the doc's reader, loses without it?
- Do the TL;DR, Answer, Why and Terms agree?
- Is each rule stated once, in the section that owns it?
- Is each new term defined or linked before it is used?
- In a game doc, would a refactor or a retune make any sentence false?
- In a wiki page or process doc about the game, does every sentence describe the game as it is now?
- After a rewrite, do the links still resolve and do the main claims survive?
