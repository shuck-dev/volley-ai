---
name: feedback_verifier_runs_background
description: "Dispatch the verifier (and other single-shot gate agents) in the background, without exception. In OpenCode the `subagent` tool defaults to foreground, so pass `background: true`; never leave a gate dispatch interactive to wait on it."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_verifier_fires_at_sync_points
  originSessionId: 1892346d-9b8b-423f-a2b5-bf064288dc89
  modified: 2026-12-04T23:22:25.000Z
---

Run the verifier (and similar single-shot gate agents) in the background. Josh
corrected this 2026-07-27 mid-battle on PR #1147: I passed
`run_in_background: false` for the verifier dispatch out of habit, without a real
reason the dispatcher needed to block on it in that turn.

**Why:** [[feedback_background_subagents]] and
[[feedback_stay_in_the_dispatcher_seat]] already establish that dispatched work
runs in the background so the dispatcher stays reachable and fills latency with
other small work. Forcing foreground on a verifier gate re-introduces the
blocking posture those rules exist to avoid, with no offsetting benefit, since
the verifier's report is exactly the kind of thing a completion notification
delivers fine.

**How to apply:** in OpenCode, pass `background: true` on the `subagent` call
(the tool defaults to foreground), or use `swarm_dispatch`. In Claude Code, do
not pass `run_in_background: false`. Wait for the completion notification like
any other background dispatch; a verifier gate after a push does not need the
dispatcher to block.
