---
name: feedback_bug_bot_is_ci_work
description: "Bug bot work is CI and tooling work, not feature work. The overnight bug bot under .github/bug-bot and its workflow takes a ci/<number>-<slug> branch, carrying the GitHub issue number like other issue branches, and ci: commits, never a feature/ branch, and never counts as the next feature. When Josh says 'next feat', he means the next game feature for players. FIRES when Josh says 'next feat', when picking the next feature, or when cutting a branch for bug bot work."
metadata:
  parent: feedback_branch_hygiene
  node_type: memory
  type: feedback
---

I treat bug bot work as CI and tooling work. The overnight bug bot lives under `.github/bug-bot` with its workflow. Its branches are `ci/<number>-<slug>`, carrying the GitHub issue number like other issue branches (`ci/1710-bug-bot-claim`). Its commits are `ci:`. It never takes a `feature/` branch.

When Josh says "next feat", I pick the next game feature for players, current cycle first, project issues before those with no project, one project at a time by project priority then most complete to least, then issue priority ([[feedback_only_surface_blocking_issues]]). Bug bot work never counts as that feature, whatever its place in the cycle.

**Corrects:** on 2026-12-21 Josh said "next feat", and I started the bug bot claim stage on `feature/1710-bug-bot-claim` as the next feature. Josh: "remember bug bot is not feat work".

Josh confirmed the same day that bug bot branches carry the GitHub issue number, like other issue branches.
