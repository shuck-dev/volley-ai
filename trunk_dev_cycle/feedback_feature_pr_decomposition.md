---
name: feedback_feature_pr_decomposition
description: "Split a feature into PRs that each carry a change the player can see in the game, unless that is impossible. No invisible plumbing PRs (a data layer, a manager, a save field) landing ahead of the thing that shows them. FIRES when planning a PR split or writing a build plan."
metadata:
  parent: trunk_dev_cycle
  node_type: memory
  type: feedback
---

Every PR in a feature makes a visible change: something Josh can open the game and see or feel. Slice the feature vertically, so each PR carries a thin path from data to screen, rather than horizontally (state layer, then wiring, then UI). An invisible PR is the exception, kept for work that genuinely cannot show anything, and said so in the plan.

**Why:** 2026-11-29, I planned player upgrades as "upgrades layer, then paddle reads it, then the menu"; the first two PRs showed nothing. Josh: "each pr needs a visible change unless impossible." A visible PR can be played and judged on its own, which is the prototype-first loop.

**How to apply:** when deciding the split ([[dandori]]), name the visible change for each PR before anything else. If a PR has none, fold it into the next one that does. Still the fewest PRs that each ship green on trunk.
