---
name: feedback_verifier_runs_background
description: "Dispatch the verifier (and other single-shot gate agents) in the background by default; don't pass run_in_background: false out of habit."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_verifier_fires_at_sync_points
  originSessionId: 1892346d-9b8b-423f-a2b5-bf064288dc89
  modified: 2026-07-27T10:24:35.694Z
---

Run the verifier (and similar single-shot gate agents) with the default
background dispatch, not `run_in_background: false`. Josh corrected this
2026-07-27 mid-battle on PR #1147: I passed `run_in_background: false` for the
verifier dispatch out of habit, without a real reason the dispatcher needed to
block on it in that turn.

**Why:** [[feedback_background_subagents]] and
[[feedback_stay_in_the_dispatcher_seat]] already establish that dispatched work
defaults to background so the dispatcher stays reachable and fills latency
with other small work. Forcing foreground on a verifier gate re-introduces the
blocking posture those rules exist to avoid, with no offsetting benefit since
the verifier's report is exactly the kind of thing a completion notification
delivers fine.

**How to apply:** at the Agent-dispatch call site, don't set
`run_in_background: false` unless the immediate next step in this same turn
truly depends on that specific agent's result (the foreground exception in
[[feedback_background_subagents]]). A verifier gate after a push does
not qualify by default, wait for its notification like any other background
dispatch.
