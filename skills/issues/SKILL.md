---
name: issues
description: How to shape a Linear issue, the three story shapes, title, outcome acceptance criteria, links over restatement, and a Linear project's summary and description. Read BEFORE drafting any issue or project prose, including a chat proposal to Josh, any issue save (CreateIssue, UpdateIssue, BulkUpdateIssue or save_issue) and any project text save (CreateProject or UpdateProject). Load it before showing the draft, not before the save.
---

# Writing an issue

An issue is its so-that: a reason to do work, written from the user's experience. Name the outcome the user gets. The user is usually the player, but can be any human user, such as a designer, or a developer for tooling. Write from whoever's experience the work serves. A refactor names the system's outcome instead.

Load `voice-technical` before drafting, since its rules govern an issue's prose. [history.md](history.md) holds where each rule came from. I open it to change a rule or settle a doubtful case.

## The three shapes

| Shape | For | Form |
|---|---|---|
| **User story** | Features (the default), discoveries and spikes | `As a player,` / `I want X.` / `So that Y.` Developer tooling and features open `As a developer,` |
| **System story** | Every refactor or change to code structure, and work that is genuinely about the system, with no human user to name | A bare verb (`ADD`, `MOVE`, `EXTRACT`, `SPLIT`, `REWRITE`, no brackets) and the statement, then `So that`. Never `As a developer,` |
| **Bug report** | Bugs | Summary, Steps to Reproduce, Expected, Actual, Environment |

Each ends with its acceptance criteria under an `**Acceptance criteria**` line, which the criteria hook (`hooks/caps.py`) needs to count them. Punctuate each shape as full sentences.

System story example: "SPLIT the feeder's dial, wear and hover into parts of their own. So that each can change and be tested without touching how the feeder serves."

## Title

Name what the work is about in a phrase of about 30 characters at most (ceiling 50). Pick the noun that already implies the activity. The label carries the kind and the project carries the context, so the title spends its space on the subject alone.

- **It reads alone.** It makes sense on the project list to someone who has not read the issue. A title that names only a trigger or a part fails.
- **On a player-facing issue, it names what the player gets or meets,** not the place, screen or widget that shows it. Before: "Court on Return". After: "Rewards on Return".
- **A refactor's title names the piece of the system it changes.**
- **Related issues share their words,** so they read as one set: "Post-Session Rewards" and "Rewards on Return".

## Body

**Keep it under twelve lines and 600 characters.** It holds the so-that (for a bug, the five report sections) and the acceptance criteria. A hook refuses a full description over 600 characters. It can measure a `patch` only after the call, so when the saved body is over, I cut it back at once, with no new ask, by a full-description save. When a draft overflows, I cut it to fit: design depth moves to a linked doc and build details drop. What I cut never goes into a comment, a second issue or any other way round the cap.

**A refactor's so-that gives the architectural reason:** each concern has one owner and can change and be tested alone, a new case needs no change elsewhere, or ownership is clear. A file near a line cap is a symptom of that cause, not the goal ([[feedback_a_tripped_limit_names_its_cause]]). Before: "So that the feeder file stops filling to the line limit and each piece changes alone." After: "So that each can change and be tested without touching how the feeder serves."

**An issue frames its work as a feature or an asset, never as a team's or a discipline's share.** Everyone owns a feature, so the story names no team to build it. An asset belongs to the person who made it, so its issue names the asset and the outcome, with no hand-off to another group ([[feedback_features_belong_to_everyone]]).

**An art issue states how the art should look.** The method and the numbers are the artist's.

### Acceptance criteria

- **A checklist,** one `- [ ] ` item each. When I edit an issue whose criteria are plain bullets, I turn them into one.
- **At most 4,** which a hook enforces. Over that, I first merge the criteria that describe one behaviour, and split the issue only when the work is really separate. Several PRs can serve one criterion ([[feedback_issue_shape]]).
- **Each is a checkable outcome.** For a user story, what the player observes: "The character refuses with an animation." For a system story, the system's observable behaviour or property. The class, method, field or save shape lives in the linked spike or design doc.
- **A refactor's criteria are technical outcomes:** what owns what, what is gone, what a caller no longer needs. "Only the dial node writes the knob's and gauge's state." Never "play and feel stay as they are now".
- **Each is a rule as `voice-technical` means it:**
  - A condition keyword comes first (When, While, If, Where), only where there is a condition.
  - The subject is the agent: the player, Sam or a named piece. A place, a mode or the software is never the agent of an in-world act.
  - The predicate states the function.
  - It holds one fact, with its cause if it has one, or two short facts about one behaviour joined with "and".
  - A count names the counted noun.

  Before: "The player sees how many balls the feeder keeps in play, and an upgrade raises that number." After, as two: "When the player hovers over the feeder, it shows how many balls it keeps in play." and "Each level of the balls-in-play upgrade adds one ball to that number."
- **No two criteria share a lead-in.** Each is phrased fresh, as the result. A shared subject or lead-in is said once, and this wins over the keyword-first rule. Before: "When the player buys…", "When the player owns…", "When the player opens…". After: "When the feeder or dog is bought, it stands in the court at once." and "The shop shelf has no catalogue button."
- **They name only new behaviour.** What an existing pattern already gives takes no criterion. The upgrade pattern already keeps an upgrade across a reload, shows it as owned on the board and places it in its board grouping.
- **A design or in-flight issue's criteria are the open questions the work must answer.** Label it `spec` or `narrative`. Feature is for settled work.

### Keep the body to the story

The body holds only its story, its criteria and the link to its Linear document. Everything else lives elsewhere: design detail in a linked doc, sibling and parent links in their fields, the kind in the label. Trust the reader to follow a link.

- **Combined issues:** the new one describes the work it delivers, and `duplicateOf` links the old.
- **A split's children:** each describes one slice, linked by `parentId`.
- **A refactor:** describes the codebase end state it reaches.
- **A sweep or a prefactor gets no issue** ([[feedback_when_work_earns_an_issue]]). A prefactor is an acceptance criterion on the issue it enables, and leaves the list when that issue is next edited after it is finished ([[feedback_prefactors_ride_in_the_enabled_issue]]).

## Concept and spike issues stay open

An exploration frames a question and leaves the answer to the doer. Title it as the subject in plain words ("Play Animation Exploration"). Its criteria set a direction and a fidelity bar ("some rough clips exploring different concepts, kept loose for iteration") and leave the deliverables open.

**A spike's criteria are its questions and its fidelity bar, and nothing else.** The `spike` label and `docs/process/planning/flow-shapes.md` carry the process: the spike files feature issues as its deliverable, and I settle the open calls with Josh in conversation. A criterion such as "Feature tickets filed for the first playable automation" restates that.

**A spike in a project that will build the feature asks for no playable version,** because building it is the project's job. That means projects named "Create ..." (my reading, not Josh's words). A throwaway prototype for evidence is still allowed, and is never a criterion.

**The feature issues a spike files are vertical slices.** Each delivers something the player sees end to end, layered on the slice before, with a blocked-by link for every dependency, whether a slice or an existing issue ([[feedback_feature_pr_decomposition]]). Build rules (formulas, edge cases, intervals, tuning) go in a Linear document attached to the slice that implements them.

## A project's summary and description

**The description says why we are building the project, so that it can be prioritised against the others.** It never lists the project's work, which lives in its issues. If I do not know why a project exists, I ask Josh before I draft. It holds, in this order:

1. **A user story,** with no acceptance criteria: "As a player, I want balls hit too high to go over the wall. So that keeping a ball in play takes more care before I have a partner."
2. **Context:** what is true today that bears on it.
3. **Priority:** who or what needs it, what happens if we skip it, and anything that affects its timing. Linear's priority field still holds the level, which is Josh's ([[feedback_priority_is_joshs]]).

The summary says what the project changes or adds: "Balls left out are at risk", "Earn while the game is closed". It stays under ten words (my reading, not Josh's words).

## Links over restatement

Attach design docs, PRs and commits as `links`. Relate siblings with `relatedTo`, parents with `parentId` and blockers with `blockedBy`. A fact that matters only to the reader at filing time belongs in a link.

**A plan, research or technical notes for an issue go in a Linear document attached to it,** and the body links there. That covers a refactor plan, an implementation plan and a design survey's recommendation. Neither the body nor a comment carries them. The volley-ai scratchpads keep only minion reports with no issue to attach to ([[feedback_issue_plans_are_linear_documents]]).

## Self-check before save

**Josh sees the text before the save.** A project's summary and description follow item 3 too.

1. Before I propose an issue, the work has to earn it: an issue holds work that waits ([[feedback_when_work_earns_an_issue]]). Josh's say-so files one even for work done now. When his ask is vague, I ask a few plain questions in chat before any draft ([[feedback_confirm_referent_before_building]]).
2. A minion drafts it under this skill from the subject and the context I give it, and I review the draft against this skill.
3. I show the draft as text in chat and wait for his yes in his next message before any `CreateIssue`, `UpdateIssue`, `BulkUpdateIssue` or `save_issue`, or a `CreateProject` or `UpdateProject` that sets a summary or description. When he asked for it himself, I still show the text first, then save without waiting. If I had to guess any of its intent, I wait for his yes (my reading, not his words). His yes to a draft needs no second ask. Moving an issue in as I start it, a graduation and cutting an over-cap `patch` back follow their own rules ([[feedback_starting_an_issue_moves_it_in]], [[feedback_graduation_refills_upcoming_cycles]]). The permission prompt is a backstop, not the ask, since a connector rename silently drops it. Linear documents I save without asking ([[feedback_ask_before_saving_an_issue]]).
4. A bug Josh reports that the current branch did not cause takes the same ask, with any tracing left to a minion ([[feedback_file_reported_bugs_first]]).

**The draft is finished when** it is one story shape within the caps, its title reads alone and names the subject, its actor is a human user (or the system, in a system story), each of its criteria names an outcome someone can observe, and every supporting fact is a link.

**Fields at the save:**

| Field | Value |
|---|---|
| Project | The one the work belongs to. List the team's projects in both the Planned and In Progress states first. When none fits, leave it empty and still file |
| Cycle | Read [[feedback_new_issues_skip_the_current_cycle]] before setting it. In short: the next cycle, or the first existing one after it with room. When every upcoming cycle is full, it swaps with an issue from a lower-priority project or no project, or else goes to the Vault. A spike looks one cycle further. A breaking bug goes in the current cycle |
| Assignee | None at filing. The save that starts the issue assigns it to Josh, unless someone else holds it ([[feedback_starting_an_issue_moves_it_in]]) |
| Estimate | None |
| Priority | None, unless Josh names one ([[feedback_priority_is_joshs]]) |
