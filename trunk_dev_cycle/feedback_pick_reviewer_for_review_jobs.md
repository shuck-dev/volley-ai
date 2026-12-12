---
name: feedback_pick_reviewer_for_review_jobs
description: "for a review job dispatch a read-only reviewer, never an Edit/Write author; a reviewer carries no Edit or Write in its tools: line; a tool-permission refusal on a dispatch is a stop sign, switch agent type, do not add worktree isolation to force the wrong agent through; each reviewer gets only its own lane, so in-game copy goes to the copy-reviewer and docs and other .md prose to docs-and-writing"
metadata: 
  parent: feedback_what_to_delegate
  node_type: memory
  type: feedback
  originSessionId: 7390513b-744d-4dd5-a1b9-ae6a7ccce387
---

When the job is to review (judge a diff, check accuracy, audit style), dispatch a read-only reviewer, never an author. A reviewer carries no `Edit` or `Write` in its `tools:` line, by contract and by tool grant, so I read that line to tell the roles apart at selection time.

**Why:** 2026-05-30, during the #794 battle I sent an accuracy *review* to `docs-tender`, an editor. The dispatch refused it for having write tools on a review job; instead of switching to a read-only reviewer I bolted `isolation: worktree` onto the editor to force it through. That treated the guardrail as an obstacle. Josh: "you tried an edit agent for a review job," then "it's structural, are they not in subfolders?" They were flat; the fix was PR #796 (author/reviewer/analyst folders + strip `Edit` from the four reviewers that still carried it).

**How to apply:**
- Review job: pick an agent whose `tools:` line has no `Edit` or `Write`. Author job (write code/docs/tests/tickets): an agent that carries them.
- A dispatch refused for "edits files / must isolate / wrong agent type" is a STOP sign. Switch to the right agent type. Never add `isolation: worktree` to push an editor into a review slot.
- Each reviewer gets only its own lane. My brief keeps a reviewer inside the lane its agent definition names. The copy-reviewer reviews in-game copy alone (`voice-copy`). Docs and other `.md` prose go to docs-and-writing (`voice-technical`). On PR #1509 (2026-12-12) I briefed the copy-reviewer on the player-facing upgrade descriptions and also on the PR's `.md` doc edits. Josh: "copy review should just be for game copy not docs as that is a different skill set". The `battle` skill carries this at the fan step.
- Claude Code addresses agents by `name` frontmatter; `subagent_type` is the bare name. Keep `name` unique across the whole tree (a duplicate silently wins). Relates to [[feedback_reviewer_no_checkout_in_main_worktree]] and [[feedback_main_stream_work_on_the_main_tree]].
