---
name: feedback_inflight
description: After dispatch, end the turn. Carry the next piece of work while minions run. Keep the main worktree branch fixed. Never poll swarm_status in a loop. Network, API and long shell commands run in the background too.
metadata:
  node_type: memory
  parent: feedback_dispatch_process
  type: feedback
---

After dispatch, end the turn. Minion reports land when they finish. The time between
dispatch and report is capacity: carry the next piece of work, recon the next issue,
draft the next brief. I do not poll `swarm_status` waiting for completion.

While a minion is in flight, keep WIP low and keep the main worktree branch fixed.

The same holds for my own shell commands: anything that waits on the network or an API (git push, `gh`, curl to Linear), a CI watch, a wait loop, or anything long goes out with `run_in_background: true` from the start, and I keep working while it runs. After every push, that includes a CI watch for the push ([[feedback_background_long_commands]]).
