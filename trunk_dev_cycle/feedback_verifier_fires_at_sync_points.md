---
name: feedback_verifier_fires_at_sync_points
description: "The dispatcher fires the verifier agent after every push (CI gate) and before every APPROVE verdict (AC gate). The verifier reads CI output, issue ACs, and the diff, then reports to the dispatcher. The dispatcher only fires APPROVE when the verifier reports ci_green and ac_satisfied."
metadata:
  node_type: memory
  parent: feedback_verifying_work
  type: feedback
  originSessionId: 750fc386-96f7-4511-a3d3-efe767fb41ba
---

The `verifier` agent fires at two sync points:

1. **Post-push CI gate.** After every push to a PR branch, the dispatcher fires the verifier
   to read CI output. If `ci_failing`, the dispatcher dispatches an implementer to fix. If
   `ci_green`, the verifier report passes and the dispatcher proceeds.

2. **Pre-verdict AC gate.** Before firing `APPROVE` via `bot-review.yml`, the dispatcher fires the
   verifier to confirm the issue's acceptance criteria are met against the diff and CI evidence.
   If `ac_not_met`, the dispatcher dispatches an implementer. If `ac_satisfied`, the dispatcher
   proceeds to fire the verdict. A criterion that only playing the game can show does not hold the
   approval. The dispatcher names it to Josh (the `battle` skill, step 4).

The verifier pins its scope to CI output and ACs. Code quality, style, and runtime behaviour are
separate lanes.

Its leaf:

- [[feedback_verifier_runs_background]]: the verifier and every single-shot gate agent go out in the background, without exception.
