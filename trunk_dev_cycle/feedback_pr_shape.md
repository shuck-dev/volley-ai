---
name: feedback_pr_shape
description: "Branch: the shape of a PR. How a feature splits into PRs, sweeps in their own PR, drafts and coupling, the body's brevity, and GitHub IDs on public surfaces. Descend here before slicing work into PRs or writing a PR body."
metadata:
  node_type: memory
  type: feedback
  parent: feedback_branches_and_prs
---

What a PR carries and how it reads. Its leaves:

- [[feedback_pr_description_brevity]]: a PR title names the change in at most 50 characters before its issue number, and a PR body is short: what, why if non-obvious, any risk, and an image of any visible change; the pr skill (Body) has the shape.
- [[reference_github_pr_artifacts]]: the images of a PR's visible change live in GitHub pull request artifacts grouped by domain, each under one stable name, and an artifact with no changed picture is left alone; the pr skill's pictures.md (Publish it) has the publish steps.
- [[feedback_public_surfaces_use_github_ids]]: public surfaces use GitHub IDs; Linear IDs stay on Linear. A PR title ends with its GitHub issue number, and the body ends with `Closes #N.`.
- [[feedback_feature_pr_decomposition]]: each PR is a visible slice; mechanics before polish; every PR branches from main, and work that builds on an open PR waits in the plan.
- [[feedback_sweeps_get_their_own_pr]]: a sweep goes in its own PR off main, with no issue, and dev tooling built beside a feature or tune gets its own chore PR.
- [[feedback_coupled_prs_are_drafts]]: every PR opens draft and stays draft until the bot APPROVE lands; then I switch it ready so it can merge. A possible conflict with another PR holds nothing back.
