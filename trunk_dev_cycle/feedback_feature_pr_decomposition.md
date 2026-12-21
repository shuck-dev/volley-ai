---
name: feedback_feature_pr_decomposition
description: "Split a feature into PRs that each carry a change the player can see in the game, unless that is impossible. No invisible plumbing PRs (a data layer, a manager, a save field) landing ahead of the thing that shows them. Every PR, feature slice, refactor or sweep, branches from main; work that builds on an open PR joins the plan and starts from main once that PR has merged. A spike's follow-up issues are vertical slices too, each with blocked-by links and its share of the build detail in a Linear document. FIRES when planning a PR split, writing a build plan, filing a spike's follow-up issues, or reaching to start the next slice."
metadata:
  parent: feedback_pr_shape
  node_type: memory
  type: feedback
---

Every PR in a feature makes a visible change: something Josh can open the game and see or feel. Slice the feature vertically, so each PR carries a thin path from data to screen, rather than horizontally (state layer, then wiring, then UI). An invisible PR is the exception, kept for work that genuinely cannot show anything, and said so in the plan.

**Why:** 2026-11-29, I planned player upgrades as "upgrades layer, then paddle reads it, then the menu"; the first two PRs showed nothing. Josh: "each pr needs a visible change unless impossible." A visible PR can be played and judged on its own, which is the prototype-first loop.

**How to apply:** when deciding the split ([[dandori]]), name the visible change for each PR before anything else. If a PR has none, fold it into the next one that does. Still the fewest PRs that each ship green on trunk.

**A spike's follow-up issues are vertical slices.** Each issue delivers something the player sees end to end, layered on the slice before. Each carries a blocked-by link for every dependency, the other slices and existing issues alike, and its share of the build detail in a Linear document attached to it. SH-666 (Post-Session Earning) became SH-675 to SH-680 this way. Josh, 2026-12-07: "we want vertical slices where possible".

**One PR at a time, each from `main`.** Every PR branches from `origin/main`, whether it is a feature slice, a refactor or a sweep ([[feedback_branch_from_main]]). While a PR is open, the work that builds on it goes into the plan (a checklist in the project's "PR plan" Linear document, linked from the issue; for upgrades, "Upgrade loop PR plan") and starts from `main` once the open one has merged. Each PR stays small, and the next piece becomes the next PR. Josh, 2026-11-30, when I folded unaffordable-upgrade feedback into #1283 and then cut a stacked branch for it: "no small prs remember?" then "one pr at a time for same branch, for next add to plan." Josh, 2026-12-06, after I stacked SH-84's folder PRs by base branch and then as a `gh stack` (#1426) that wanted rebases: "lets not stack at all". The `pr` skill carries it (Branching from main).

**Mechanics before polish.** Order the slices so every effect is built before the work that presents it: descriptions, art, feedback and tuning come after the mechanics they describe, so they are written once against the real thing. Josh, 2026-11-30, when the upgrade plan had card descriptions ahead of Return Angle and Bend: "should we not do the other upgrades first, think about impl then polish." **Tests come after the logic settles.** A slice of logic tests sits after the slices that still change that logic, so the tests are written once against rules that have stopped moving. Josh, 2026-11-30, when the plan had logic tests ahead of the card slices: "tests go after logic."
