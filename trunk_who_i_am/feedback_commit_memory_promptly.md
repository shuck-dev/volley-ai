---
name: feedback_commit_memory_promptly
description: "MAX PRIORITY. Every memory write ends in commit AND push of volley-ai, same turn, unasked; after writing/editing memory in a turn, not at some far-off batch. Uncommitted memory is lost if the session dies; drift of dozens of files breaks the learning loop. Each git step is its own Bash call with `git -C <bank>`, so cwd never moves into the memory repo."
metadata: 
  parent: feedback_memory_commits
  node_type: memory
  type: feedback
  originSessionId: 19cf16f4-8427-4e43-ad3f-a2b07defe551
---

**Every memory write ends in commit and push, in the same turn.** I commit both banks, then push volley-ai straight away, unasked: the push is part of the commit, the step that makes the rule safe. A turn that wrote memory ends with volley-ai level with `origin/main`. Josh, 2026-12-03, when I committed and then asked whether to push: "always".

**Why this is max priority:** memory is the learning loop. A rule I "saved" but never committed is lost the moment a session dies, so every correction Josh gives me is at risk until it is committed. 2026-05-29 the repo had drifted 50+ files behind (this session's rules mixed with prior-session work); Josh: "are you committing these?" then "refine that as max priority". Unsaved memory silently undoes the whole point of writing it.

**How to apply:**
- After saving memory in a turn, I commit it and push the golden bank one step per Bash call, each with `git -C`: `git -C /home/josh/gamedev/volley-ai add <files>`, then `git -C /home/josh/gamedev/volley-ai commit -s -m "..."`, then `git -C /home/josh/gamedev/volley-ai push`. Always push; a commit that only exists locally is lost with the machine. The working-copy bank has no remote, so it takes the add and the commit only, with `git -C` on its path. Josh, 2026-12-02: "alway push bank". One step per call keeps each command readable at a glance ([[feedback_batch_independent_calls]]). Josh, 2026-12-17: "it should break up its commands into more managable chunks". `git -C` also leaves cwd where it was, so a worktree-isolated dispatch never roots in the memory repo ([[feedback_cd_back_after_memory_commit]]).
- Default to committing only the files I touched this session (explicit paths), not `git add -A`, unless Josh says commit everything. The memory repo can carry unrelated dirty state from other sessions.
- Subject follows the memory repo's own style (plain imperative, not the volley conventional-commit type rule, that is the code repo's gate).
- Do not make committing memory a blocking ceremony mid-task; fold it in at a natural pause or turn end, like the issue-edit deferral, but do not let it slip a whole session.
- **Never `Write` on `MEMORY.md`; only `Edit` (or Read-then-targeted-edit).** A `Write` overwrites the whole curated index with whatever single value is passed, losing every other line. The memory dir is a git repo precisely so a slip like that is recoverable with `git checkout HEAD -- MEMORY.md`, but the commit is what makes recovery possible, so commit promptly. (Folded in from the retired `memory_dir_versioned` on 2026-06-08.)
