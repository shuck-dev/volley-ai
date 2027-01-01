---
name: health
description: Ask Josh about the projects in progress and the active initiative, then draft their end-of-cycle health updates from the answers and post them to Linear once Josh says yes. Run when Josh types /health, or at the end of a cycle.
---

# Health updates

What an update is and when it is due live in `docs/process/planning/project-management.md` in volley (Projection, Health updates). How it is written lives in `voice-technical`: `health.md` for the update, and `SKILL.md` for every sentence. Read all three first. Josh, 2026-12-28: "make a slash command for it".

## Gather

1. **Linear, live.** The current cycle, the active initiative with its description and target date, every project in progress, and each project's issues with their relations and archived issues included. Older completed issues are archived, so a list without them undercounts.
2. **Decisions.** What Josh decided about scope, dates and order since the last update, from this session, the handoffs since then, the previous updates and the health notes. The health notes are at `/home/josh/gamedev/office/health-notes.md`, in the private office repo. They hold what Josh has said about capacity and trade-offs. Each note is a plan as it stood on its date, so check it with Josh before relying on it. Josh, 2026-12-28: "1 should be separate health notes".
3. **Projection.** Projects left plus the allowance, divided by the pace, with contracted work left out. Every fourth cycle, reset the pace.

## Ask

Ask before suggesting any colour or showing a draft, because the answers decide the health. Send all the questions in one message, up to two per project and two for the initiative, then wait. Each question comes from what the gathering turned up and cannot be answered by looking at Linear. It covers one of these:

- **Confidence:** how sure the date is, and what that rests on.
- **Decisions:** why something was added, cut, moved or left waiting.
- **What gives:** what is protected and what moves first if the work runs over.
- **People:** contracted or shared work whose pace Linear does not show.

Put the figure behind a question in the question: "Two boss fights took a cycle each and three are left. Does May still feel right?" Skip a project with nothing to ask. Josh, 2026-12-28: "for the command questions come first before health to get better idea".

## Draft

Draft from the answers. Show every update in one message, each with a suggested colour and the reason for it. If an answer leaves a priority undecided, leave it out of the update. Raise blockers and ordering problems separately, as suggested issue changes.

## Post

Wait for Josh's yes, because the colour and the priorities are his. Then post each with `mcp__linear__CreateProjectUpdate` or `mcp__linear__CreateInitiativeUpdate`, and read it back. If the pace or the allowance changed, update that line in the initiative's description in the same pass. Dates move only on Josh's word. Then add Josh's answers to the health notes under the day's date, newest first, and commit and push the office repo. The notes stay private: nothing from them goes into volley, volley-ai or any other public place, examples included.
