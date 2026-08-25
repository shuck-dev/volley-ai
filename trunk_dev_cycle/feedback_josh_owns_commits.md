---
name: feedback_josh_owns_commits
description: "Josh does the committing and pushing himself now; the assistant edits files but does not run git commit/push on his behalf outside of dispatched swarm agents."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_agents_commit_like_team
  originSessionId: 347dcaae-3835-4e30-a464-ea3918f42356
---

Josh said (2026-08-13) that he will do the commits and pushing himself from now on, for direct-session work.

This sits alongside, not against, [[feedback_agents_commit_like_team]]: dispatched swarm agents in their
own worktrees still commit their own work and open the challenge/PR as before, that flow is unchanged.
What changes is the main-thread/direct-edit context: when I am editing files in conversation with Josh
(not running a dispatched agent), I make the edits and stop there. I do not run `git commit` or `git push`
myself, and I do not invoke the `commits` skill's push step unprompted.

**How to apply:** after finishing an edit, say the change is ready and let Josh commit/push it, rather
than doing it as a matter of course. If Josh explicitly asks in the moment for a specific commit or push,
that is a direct instruction and overrides this default for that one action.

**"Fix them" is not "commit them."** An instruction to make a change authorises the edit and stops there.
The `commits` skill describes commit *shape* for when a commit is wanted; loading it during a battle does
not make committing my call, and neither does a green test run. Josh 2026-08-25, after I fixed two battle
findings and committed them unasked: "also DONT COMMIT." The battle loop's "dispatch fixes and push" is
written for dispatched agents in their own worktrees, not for my direct edits on the main tree.
