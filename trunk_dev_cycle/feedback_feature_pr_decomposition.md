---
name: feedback_feature_pr_decomposition
description: "Split a feature into PRs that each carry a change the player can see in the game, unless that is impossible. No invisible plumbing PRs (a data layer, a manager, a save field) landing ahead of the thing that shows them. One PR open per feature branch at a time; follow-on work joins the plan, not a stacked PR. FIRES when planning a PR split, writing a build plan, or reaching to start the next slice."
metadata:
  parent: feedback_branches_and_prs
  node_type: memory
  type: feedback
---

Every PR in a feature makes a visible change: something Josh can open the game and see or feel. Slice the feature vertically, so each PR carries a thin path from data to screen, rather than horizontally (state layer, then wiring, then UI). An invisible PR is the exception, kept for work that genuinely cannot show anything, and said so in the plan.

**Why:** 2026-11-29, I planned player upgrades as "upgrades layer, then paddle reads it, then the menu"; the first two PRs showed nothing. Josh: "each pr needs a visible change unless impossible." A visible PR can be played and judged on its own, which is the prototype-first loop.

**How to apply:** when deciding the split ([[dandori]]), name the visible change for each PR before anything else. If a PR has none, fold it into the next one that does. Still the fewest PRs that each ship green on trunk.

**One PR at a time per feature.** While a feature's PR is open, the next slice does not start as a stacked branch or get folded into the open PR: it goes into the plan (a checklist in the project's "PR plan" Linear document, linked from the issue; for upgrades, "Upgrade loop PR plan") and starts once the open one merges. Keep each PR small; growing the open PR is not the fallback. Josh, 2026-11-30, when I folded unaffordable-upgrade feedback into #1283 and then cut a stacked branch for it: "no small prs remember?" then "one pr at a time for same branch, for next add to plan." This is for feature slices; a refactor or sweep whose PRs build on each other I stack, as the `pr` skill sets out (Stacking PRs).

**Mechanics before polish.** Order the slices so every effect is built before the work that presents it: descriptions, art, feedback and tuning come after the mechanics they describe, so they are written once against the real thing. Josh, 2026-11-30, when the upgrade plan had card descriptions ahead of Return Angle and Bend: "should we not do the other upgrades first, think about impl then polish." **Tests come after the logic settles.** A slice of logic tests sits after the slices that still change that logic, so the tests are written once against rules that have stopped moving. Josh, 2026-11-30, when the plan had logic tests ahead of the card slices: "tests go after logic."
