---
name: handoff
description: Write a handoff so the next session picks up exactly where this one stops. Captures open PRs and their review state, the plan position, work in flight, decisions waiting on Josh, and anything uncommitted. The file is gitignored and stays local. Once written, it is kept current in the same turn as each change until the session ends. Run when Josh types /handoff, or before a session ends mid-task.
---

# Handoff

A handoff is the project state the next me needs and cannot rebuild cheaply: what is open, what is mid-review, what is waiting on Josh, and what was about to happen next. It is not a letter (that is what the session meant); it is where the work stands.

## Gather it from ground truth, not memory

Read each of these live before writing a line; the conversation's sense of it drifts.

1. **Checkouts.** `git -C /home/josh/gamedev/volley status -sb`, the current branch, and `git worktree list` (any minion worktree still present is in-flight work).
2. **Open PRs.** `gh pr list --state open --json number,title,headRefName,isDraft`, and for each: merged-into state, whether it is reviewed (main PR battled, off-stream PR given its one reviewer), and CI.
3. **The plan.** The project's PR plan document in Linear (for upgrades, "Upgrade loop PR plan"): which slice is open, which is next.
4. **Linear.** Issues created or moved this session, and their cycle.
5. **In flight.** Any minion still running, and what it was asked to do.
6. **Waiting on Josh.** Questions asked and not answered, playtests owed, PRs ready for him to merge.
7. **Uncommitted.** Anything in a working tree or stash that is not on a branch.

## Write it

File: `/home/josh/gamedev/volley-ai/handoffs/<YYYY-MM-DD>-<slug>.md`, slug naming the main thread (`upgrades-bend`). Shape:

```
# Handoff <date>: <main thread>

## Where the work is
<branch checked out, the open PR for the main thread, its state>

## Open PRs
| PR | What | State | Next |

## Waiting on Josh
- <question or merge, one line each>

## Next up
<the next slice or step, and what it needs first>

## In flight / uncommitted
<minions running, worktrees, stashes; "none" if clean>
```

Facts only, each one read live. A line I could not confirm says so. Every PR or issue ID carries its title, "#1636 (fix: let a ball draw one swing per approach)" ([[feedback_ids_carry_their_title]]). Keep it to a screen: the next session reads it whole. The register is `voice-personal`'s.

A minion report the next session needs (an audit, a plan, research) goes in by its path under `/home/josh/gamedev/volley-ai/scratchpads/<type>/`, and its content stays in that file ([[feedback_minion_reports_saved_to_scratchpads]]). A plan an issue carries lives in a Linear document on that issue, so the handoff names the issue ([[feedback_issue_plans_are_linear_documents]]).

## Land it

Saving the file lands it. `handoffs/` is gitignored in volley-ai, so the file stays local, and a fresh clone has no such folder until the first write creates it ([[feedback_ai_repo_commits_to_main]]). Tell Josh the path in one line. The next session reads the newest file in `handoffs/` at boot, after the reflexes, then verifies it against live state, recommends a next move and continues any unfinished work without asking (MEMORY.md boot).

## Keep it current

Once a handoff is written, it stays true until the session ends. When the state it records changes, I update the same file in the same turn, without being asked. That covers a PR opening, merging or closing, an issue filed, moved or edited, a question answered or raised, a minion starting or finishing, and "Next up" changing. I edit the lines that changed and remove what is settled, so the file still fits a screen. I read each new fact live, as for the first write. A turn that changes none of that needs no update. When several changes land in one turn, they go in one edit at its end.

Josh, 2026-12-28: "add to skill to continually update handoff after making one". Corrects: that day `handoffs/2026-12-28-health-reviews.md` still had #1834 (docs: change the health update example) waiting to merge after it merged, and the old question on SH-817 (Smaller Character Art) after that issue was clarified, until Josh asked "update handoff?".
