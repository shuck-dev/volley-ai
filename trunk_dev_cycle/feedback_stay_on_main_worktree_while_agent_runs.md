---
name: Stay on the main worktree branch while an agent runs in it
description: "While a read-only minion (reviewer, analyst) runs on the main tree, I keep its branch fixed until the minion completes; a branch switch swaps the files it reads. Minions that write have their own worktree under volley-worktrees/ (feedback_sending). Triggers any time I am about to `git checkout <branch>` in the main worktree."
metadata: 
  parent: feedback_inflight
  node_type: memory
  type: feedback
  originSessionId: 9066ef19-7b82-42a7-aaa1-b62fb15b6ebb
---

Agents dispatched without worktree isolation run inside the main worktree's checked-out branch. They read, write, and validate against that working tree. When the parent thread does `git checkout <other-branch>` mid-dispatch, git autostashes the agent's modifications and silently swaps the file contents underneath them. The agent's next read sees the wrong code; their next write commits to the wrong branch (or fails on conflicts); their validation runs against the wrong codebase.

SH-405 incident on 2026-05-16: I dispatched Leela (gdscript-implementer) to the main worktree for the paddle-resize fix on `feature/sh-405-equip-flow-kit-cap`. Mid-dispatch I cut a separate fix branch off main (`fix/commit-shape-bare-conventional`) to fix the commit-shape skill doc, ran two commits there, and switched back. Leela's seven in-flight file edits ended up in `stash@{0}` titled "leela wip", her dispatch was effectively broken, and her final report had to escalate without committing.

## How to apply

When a minion is in flight on the main tree:

- Keep the main worktree on its current branch until the agent's completion notification fires.
- Unrelated work that comes up during the dispatch is off-main: it goes to a minion in its own worktree under `/home/josh/gamedev/volley-worktrees/` ([[feedback_main_stream_work_on_the_main_tree]]).
- If the agent dispatch is short (a small fix), batch the unrelated branch work either before dispatch or after the agent's notification.
- The check before any `git checkout`: "is there a background agent task running that touches this worktree?" Yes -> wait, or send the other work to a minion. No -> switch is safe.

Today every minion that writes gets its own worktree under `/home/josh/gamedev/volley-worktrees/` ([[feedback_sending]]), so the Leela case above is the history behind that; the minions on the main tree are read-only, and the 2026-05-24 case below is the one this still guards.

Reinforced 2026-05-16: lost a Leela dispatch on SH-405 to a mid-dispatch branch switch for an unrelated skill-doc fix.

Reinforced 2026-05-24 on PR #715 battle: Slartibartfast and Eddie were running in the main worktree (background, no isolation, reviewer-pool not code-writing). I switched the main worktree from feature/sh-423-outline-rework to main to docs/dandori-is-impl-plan to do unrelated doc work, and `git add -A` picked up the SH-423 files that hadn't cleaned out of the worktree on the switch. The commit landed with 17 files instead of 3 and had to be force-deleted and redone in a separate worktree. The trigger extends past code-writing agents: any background agent that read or relies on the worktree state counts.
