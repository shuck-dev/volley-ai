---
name: handoff
description: Write a handoff so the next session picks up exactly where this one stops. Captures open PRs and their review state, the plan position, work in flight, decisions waiting on Josh, and anything uncommitted, then commits it to volley-ai. Run when Josh types /handoff, or before a session ends mid-task.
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

While the Gru trial runs (to 2027-01-20), I fill this session's row in the Gru-trial section of `/home/josh/gamedev/volley-ai/usage/review-model-ab.md` before writing the handoff, with Josh's end-of-session Settings > Usage reading. Its Waiting on Josh carries the start-of-session reading ask for the next me ([[feedback_what_to_delegate]]).

## Land it

Commit it to volley-ai on main (`handoff: <slug>`) and push. Tell Josh the path in one line. The next session reads the newest file in `handoffs/` at boot, after the reflexes, then verifies it against live state, recommends a next move and continues any unfinished work without asking (MEMORY.md boot).
