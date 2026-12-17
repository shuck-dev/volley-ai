---
name: feedback_memory_commits
description: "Branch: how memory writes reach git. Every memory write is committed and pushed the same turn, and the shell leaves the memory repo afterwards so the next dispatch roots in the right repo. Descend here when committing memory."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_memory_writing
---

How a memory write lands in git and leaves the shell clean. Its leaves:

- [[feedback_commit_memory_promptly]]: every memory write ends in a commit and push of volley-ai, the same turn, unasked.
- [[feedback_cd_back_after_memory_commit]]: shell cwd persists across calls, so I run each git step as its own `git -C <bank>` call, or a worktree dispatch roots in the memory repo.
