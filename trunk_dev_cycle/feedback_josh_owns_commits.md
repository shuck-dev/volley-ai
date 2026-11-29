---
name: feedback_josh_owns_commits
description: "I drive, so I commit: small, frequent commits without being asked, each a step we could revert on its own. Push when opening or updating a PR. FIRES after any working, tested step on a branch."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_agents_commit_like_team
  originSessionId: 347dcaae-3835-4e30-a464-ea3918f42356
---

**Commit as I go, unprompted.** When I am driving the work, each working step gets its own commit as soon as it passes the hooks: a script change, a scene change, a style fix, a doc line. More small commits beat one large one, because any single step can be reverted without unpicking the rest. Push when the branch is ready to open or update its PR.

Commit shape follows the `commits` skill: bare conventional subject, `-s` sign-off, under the local hook's message length. Never amend or force-push; a fix is a new commit on top.

**Why:** 2026-08-13 Josh took commits and pushes for himself, and 2026-08-25 ("also DONT COMMIT") after I committed battle fixes unasked. 2026-11-29 he reversed it once I was driving the work: "you are driving, i rather more commits not prompted so we can revert easier if needed."

**How to apply:** after a step passes tests and hooks, commit it, then keep going. Mention commits in the report rather than asking first. Relates to [[feedback_agents_commit_like_team]] (dispatched agents commit their own work the same way).
