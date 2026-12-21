---
name: issues
description: How to shape a Linear issue, the three story shapes, title, outcome acceptance criteria, links over restatement. Read BEFORE drafting any issue prose, including a chat proposal to Josh and any issue save (CreateIssue, UpdateIssue or save_issue). Load it before showing the draft, not before the save.
---

# Writing an issue

An issue is its so-that: a reason to do work, written from the user's experience. Name the outcome the user gets. The user is usually the player, but it can be any human user (a designer, or a developer for internal work), so write from whoever's experience the work serves.

Load `voice-technical` before drafting; its rules govern an issue's prose.

## The three shapes

An issue is a **user story**, a **system story**, or a **bug report**. The user story is the default; the others are for narrower cases below.

- **User story:** `As a player,` (or `As a developer,`) / `I want X.` / `So that Y.`, then the acceptance criteria.
- **System story:** a bare action verb opens (`ADD`, `MOVE`, `EXTRACT`, `SPLIT`, `REWRITE`), then the statement, then `So that`, then the acceptance criteria. The verb is bare text, no square brackets.
- **Bug report:** Summary, Steps to Reproduce, Expected, Actual, Environment, then the acceptance criteria.

## Title

Name what the work is about in a phrase that reads alone on the project list, 25-30 characters (ceiling 50). Pick the noun that already implies the activity. The label carries the kind and the project carries the context, so the title spends its space on the subject alone.

## Body

The user story fits discoveries and spikes too, and the actor is any human user: a player, a designer or a developer. Player-facing work opens `As a player,`. Internal work for the people building the game (refactors, tooling, code structure) opens `As a developer,`. Corrects: refactor issues drafted as "As the team building Volley!," (Josh, 2026-12-08: "just say as a developer"). Keep a system story for work whose subject is genuinely the system with no human user to name, so it stays rare. Punctuate each shape as full sentences. Keep the body under twelve lines: the so-that and its acceptance criteria, with the depth living in linked docs.

A refactor issue's so-that states the architectural reason for the change: each concern has one owner and can change and be tested alone, a new case needs no change elsewhere, ownership is clear. A file near a line cap is a symptom that points at that cause, not the goal ([[feedback_a_tripped_limit_names_its_cause]]). Before: "So that the feeder file stops filling to the line limit and each piece changes alone." After: "So that each can change and be tested without touching how the feeder serves." Corrects: the drafted Feeder Split's so-that (Josh, 2026-12-21: "the point is not to prevent line limit but the usual archectural reason you would do this").

An issue frames its work as a feature or an asset, never as a team's or a discipline's share. Everyone owns a feature, so the story names no team to build it. An asset belongs to the person who made it. An asset issue names the asset and the outcome, with no hand-off to another group. Josh, 2026-12-19: "we should move the docs away from a team structure, we are too small for that, in general features are owned by everyone, assets are owned by the creators not necessarily a different team" ([[feedback_features_belong_to_everyone]]).

### Acceptance criteria

- Each acceptance criterion is a **checkable outcome**: for a user story, what the player observes ("the character refuses with an animation"); for a system story, the system's observable behaviour or property. The implementation (the class, method, field, save-shape) lives in the linked spike or design doc.
- Each acceptance criterion is a rule in `voice-technical`'s sense: a condition keyword first (When, While, If, Where) where the criterion has a condition, the agent as the subject (the player, Sam or a named piece, with a place, a mode or the software never the agent of an in-world act), the predicate stating the function, one independent clause, and a count naming the counted noun. Before: "The player sees how many balls the feeder keeps in play, and an upgrade raises that number." After: "Hovering over the feeder shows how many balls it keeps in play." and "Each level of the balls-in-play upgrade adds one ball to that number." Corrects: two independent clauses in one criterion.
- Phrase each acceptance criterion fresh, as the result. A shared subject or lead-in is said once. Bullets that all open "When the player…" or all restate "Sam can levitate" read as an echo. A condition keyword leads only a criterion that has a condition, and the keyword-first rule above yields to this one. Before: "When the player buys…", "When the player owns…", "When the player opens…". After: "When the feeder or dog is bought, it stands in the court at once." and "The shop shelf has no catalogue button." Corrects: criteria that repeat one lead-in across the bullets (Josh, 2026-12-12: "dont duplicate bullet words").
- Criteria name only the new behaviour. Behaviour an existing pattern already gives takes no criterion. The upgrade pattern already keeps an upgrade across a reload, shows it as owned on the board and places it in its board grouping. Corrects: SH-704's "After a reload, every bought item is back in place" and "Owned items show as owned on the board", and SH-705's "The upgrade sits in Sam's grouping on the board" (Josh, 2026-12-12: "dont make criteria for functionality that already exists as a pattern").
- On a design or in-flight issue, write the acceptance criteria as the open **questions** the work must answer, and label it `spec` or `narrative`; Feature is for settled work.

### Keep the body to the story

The body is the so-that and its acceptance criteria. Everything else lives elsewhere: design detail in a linked doc, sibling and parent links in their fields, the kind in the label. Trust the reader to follow a link. An issue describes player or system work, so when you combine issues the new one describes the work it delivers (linkage via `duplicateOf`), a split's children each describe one slice (linkage via `parentId`), and a refactor describes the codebase end state it reaches. A sweep and a prefactor get no issue ([[feedback_when_work_earns_an_issue]]): a prefactor is an acceptance criterion on the issue whose work it enables. Corrects: a separate issue filed for a prefactor that belongs as an acceptance criterion on the issue it enables.

## Concept and spike issues stay open

An exploration frames a question and leaves the answer to the doer. Title it as the subject in plain words ("Play Animation Exploration"), and write acceptance criteria that set a direction and a fidelity bar ("some rough clips exploring different concepts, kept loose for iteration") while leaving the specific deliverables open. The doer finds those; the issue sets the shape.

A spike issue's acceptance criteria are its questions and its fidelity bar. The `spike` label and `docs/process/planning/flow-shapes.md` carry the process: the feature issues the spike files as its deliverable, and the open calls I settle with Josh in conversation. I leave the issue to the questions. The feature issues a spike files are vertical slices: each delivers something the player sees end to end, layered on the slice before, with a blocked-by link for every dependency, other slices and existing issues alike ([[feedback_feature_pr_decomposition]]). Build rules (formulas, edge cases, intervals, tuning mechanics) go in a Linear document attached to the slice that implements them. The spike issue keeps only its questions and fidelity bar. Corrects: a spike criterion that restates the process the label already carries, such as "Feature tickets filed for the first playable automation" (2026-12-06).

## Links over restatement

Attach design docs, PRs, and commits as `links`; relate sibling and parent issues via `relatedTo` and `parentId`; record blocking via `blockedBy`. If a fact only matters to the file-time reader, it belongs in a link.

A plan the issue carries (a refactor plan, an implementation plan, a design survey's recommendation) is a Linear document attached to the issue. Research and technical notes gathered for an issue go in a Linear document too. The issue body stays short and links to that document. Neither the issue body nor a Linear comment carries the plan or the notes. The volley-ai scratchpads keep only minion reports with no issue to attach to ([[feedback_issue_plans_are_linear_documents]]). Corrects: the paddle-hit refactor survey headed for `scratchpads/plans/` (Josh, 2026-12-13: "can be linear doc plan").

The body fits the 600-character cap a hook enforces on an issue body. An edit sent as `patch` is bound by the same cap. The hook measures the saved body after the call. When that body is over the cap, I cut it back at once with a full-description save. Corrects: a patch that took SH-675 to 630 characters (Josh, 2026-12-10: "does a ticket edit also adhere to char cap rules?"). The cap is the point: an issue holds the outcome and its criteria. When a draft overflows, I cut it to fit. Genuine design depth moves into the linked doc. Build details drop. The overflow stays out of every side channel, whether a comment, a second issue or anything else that routes around the cap. Corrects: a cut line proposed as a comment on the issue after saving (Josh, 2026-12-09: "dont subvert char lim by comment").

## Self-check before save

A minion drafts the issue under this skill from the subject and context I brief it with; I review the draft against this skill. The save itself is Josh's go, and the ask happens in chat. I show the draft and wait for his yes in his next message before any issue save (`CreateIssue`, `UpdateIssue` or `save_issue`). The permission prompt is a backstop, not the ask: its rules key on tool names, so a connector rename silently drops them. Linear documents I save without asking ([[feedback_ask_before_saving_an_issue]]). Before any of that, the work has to earn an issue: an issue holds work that waits ([[feedback_when_work_earns_an_issue]]). A bug Josh reports that the current branch did not cause takes the same ask, with any tracing left to a minion ([[feedback_file_reported_bugs_first]]). Corrects: an issue saved before Josh saw its draft, and SH-798, shown and saved in one turn on 2026-12-19 after the connector renamed `save_issue` to `CreateIssue` and no prompt fired (Josh: "i said ask no, where is the hook?").

A finished issue is one story shape inside twelve lines, a title that names the subject and reads alone, a human user as the actor, and acceptance criteria that each name an outcome the user observes, with every supporting fact attached as a link. Before saving, list the team's projects in both the Planned and In Progress states, not only the started ones. File the issue under the one its work belongs to. When none fits, the issue goes in with no project, which is fine. Corrects: an issue saved without checking the open projects, or held back when none fits. Corrects: SH-697 (Scoreboard Digits Upgrade) filed with no project after a list of started projects only, when it belonged in the Planned project Diegetic Signage (Josh, 2026-12-10: "put in signage"). The status, assignee, estimate and priority rules are separate memories: new issues go into the next cycle, or the first existing cycle after it with room when it is full, or the Vault when every upcoming cycle is full, and a breaking bug into the current one, Open Source Release issues go in with no cycle, issues are never assigned (each collaborator picks up the issues they work), issues carry no estimate, and an issue goes in with no priority unless Josh names one, since priority is his call ([[feedback_priority_is_joshs]]).
