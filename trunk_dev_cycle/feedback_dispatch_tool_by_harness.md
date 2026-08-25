---
name: feedback_dispatch_tool_by_harness
description: "Which fan-out tool exists depends on the harness: Claude Code sessions have the Agent tool only (no swarm_dispatch/swarm_collect); OpenCode sessions have the swarm tools described in feedback_swarm_dispatch_tools. Check which harness I'm in before assuming a tool exists."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_swarm_dispatch_tools
  originSessionId: 1892346d-9b8b-423f-a2b5-bf064288dc89
---

[[feedback_swarm_dispatch_tools]] describes `swarm_dispatch` / `swarm_collect` with
automatic codename assignment at spawn. That tooling is OpenCode-specific. A Claude
Code session has no such tools, only the plain `Agent` tool, which fans out one
call at a time (or several in one message for parallel independent calls) and does
not assign a codename automatically.

**Why:** hit 2026-07-27 investigating SH-551. I dispatched a root-cause-analyst via
`Agent` and described it by role/task ("Investigate ball drop to rack bug"), not by
codename, because no swarm tool was present to assign one and I hadn't separately
applied [[feedback_codename_in_dispatch]] by hand. Josh: "put in your memory Agent
tool for claude and Swarm for Opencode", the fix is knowing which tool regime I'm
in, not assuming the swarm tools exist everywhere.

**How to apply:**
- Before dispatching, check which tools are actually available this session. If
  `swarm_dispatch`/`swarm_collect` are not present, I'm in Claude Code: use `Agent`.
- On Claude Code, `Agent` has no automatic codename. Apply
  [[feedback_codename_in_dispatch]] manually: pick an unused codename from the pool
  and lead the `description` field with it, e.g. "Trillian investigates SH-551 ball
  drop", not "Investigate ball drop to rack bug".
- On OpenCode, use `swarm_dispatch`/`swarm_collect` as documented in
  [[feedback_swarm_dispatch_tools]]; codenames are automatic there.
- If unsure which harness, the tool listing itself is the tell, don't guess from
  memory of a previous session.
