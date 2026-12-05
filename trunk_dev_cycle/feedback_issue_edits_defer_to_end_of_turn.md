---
name: all-linear-issue-edits-defer-to-the-end-of-the-turn-batched-for-josh-s-confirm
description: "any Linear issue mutation (status, comment, description, scope, relations) waits until the end of the turn; do the real work first (dispatch, recon, code), then surface all issue edits together for Josh to confirm"
metadata: 
  parent: feedback_working_in_linear
  node_type: memory
  type: feedback
  originSessionId: bed3f3f3-f3c4-4328-a4ef-01f91f897589
---

**Linear issue edits are deferred to the end of the turn.** Whatever the move is (status transition, comment, description rewrite, scope correction, relations), do the substantive work first and batch every issue mutation as the last step, surfaced for Josh's confirm. Issue edits are his call, not a thing to interleave with the work or put on the critical path.

**Why:** 2026-05-28 on SH-434 Anteater 2, two corrections that generalise to one rule. First: I posted a SH-433 correction comment and THEN dispatched implementers, so an agent read a change Josh hadn't confirmed; Josh: "dispatch before changing issues as i need to confirm issue changes which block dispatched." Then, after I kept threading status moves through the turn: "any issue edits are deferred to the end of the turn." The dispatch / recon / code is the work; the issue edits are bookkeeping that follows it and waits on Josh.

**How to apply:**
- Do the real work first: dispatch the agents (they are slow, background), run the recon, write the code. The issue edits never block any of that.
- Collect all issue mutations and present them together at the turn's end for confirm, rather than firing them one at a time mid-flow.
- **Creating a new issue** (filing a bug, a spec, a related child) starts with asking Josh: I draft it in chat and the save waits for his go ([[feedback_ask_before_saving_an_issue]], 2026-12-05, which supersedes the 2026-06-03 "don't stage a say-go gate" reading). Once he says yes, it lands in this end-of-turn batch with its title, labels, relation and cycle, and I file it rather than leave it unmade (2026-06-03: "but you didn't make the issue?").
- If a brief depends on a pending issue edit, tell the agent the edit is coming ("a correction comment will land on SH-433, read it before starting that bug") so the dependency doesn't race the confirm.
- Pass state by ID, not name ([[feedback_linear_status_use_id]]); the state triggers are in [[feedback_dispatched_on_dispatch]].
- Same gate family as [[feedback_dandori_is_planning_not_execution]]: the issue change is Josh's call.
