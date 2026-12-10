---
name: ticket-shape-read-the-tickets-skill
description: "FIRES WHEN I am about to call save_issue or draft ticket prose in chat. I load the tickets skill first, before the save or the draft, not after. The skill holds the title, story-shape, outcome-AC, links and body-cap doctrine; this leaf points to it as the ticket-surface instance of name-the-outcome."
metadata: 
  node_type: memory
  type: feedback
  parent: feedback_write_from_the_players_experience
  originSessionId: 6816739f-74ae-4ab7-bf0c-de2832b60fb1
---

I load the `tickets` skill before any `save_issue` call or ticket-prose draft. It is the ticket-surface instance of [[feedback_write_from_the_players_experience]]: a ticket names the outcome the user observes. The skill carries the mechanics so they fire at draft time, for me and for any minion; this leaf only points.

**Actor:** I open a player-facing story with `As a player,` and internal work for the people building the game (refactors, tooling, code structure) with `As a developer,`. Josh, 2026-12-08, on refactor tickets I drafted as "As the team building Volley!,": "just say as a developer".

**Project:** before saving I list the team's projects in both the Planned and In Progress states, not only the started ones. I file the ticket under the one its work belongs to. When none fits, it goes in with no project, which is fine. Josh, 2026-12-04: "when creating ticket always check", then "no project fine if not found". On 2026-12-10 I filed SH-697 (Scoreboard Digits Upgrade) with no project after listing only the started projects. It belonged in the Planned project Diegetic Signage, and Josh said "put in signage".

**Cap:** I fit the body inside the 600-character cap the issue-body hook enforces. The cap is the point: a ticket holds the outcome and its criteria. What does not fit, I cut. Genuine design depth goes into the linked doc the `tickets` skill names. Build details drop. The overflow never goes into a comment, a second ticket or any other side channel. Josh, 2026-12-09, when a body hit the cap and I proposed putting the cut line ("never opens PRs or changes code") in a comment after saving: "dont subvert char lim by comment".
