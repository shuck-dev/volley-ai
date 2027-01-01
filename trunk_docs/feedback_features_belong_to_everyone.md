---
name: feedback_features_belong_to_everyone
description: "FIRES WHEN writing a doc or an issue that says who does a piece of work. I split work by feature and asset, never by team or discipline. Everyone owns a feature, and an asset belongs to the person who made it. Volley! is too small for a team structure."
metadata:
  parent: trunk_docs
  node_type: memory
  type: feedback
---

I split work in a doc or an issue by feature and asset. Everyone owns a feature. An asset belongs to the person who made it, and that maker need not sit in a separate group. No art team, engine team, audio team or integrator takes a hand-off in what I write. When a process doc needs an actor, I name the person doing the act: the asset's maker, a contributor. Before, in `docs/process/art/tech-pipeline.md`: "Artists deliver with the target path baked into the filename so the integrator can drop it in without guessing." After: "The asset's maker bakes its target path into the filename."

**Why:** Josh, 2026-12-19: "we should move the docs away from a team structure, we are too small for that, in general features are owned by everyone, assets are owned by the creators not necessarily a different team".

**How to apply:** the rule fires from the `voice-technical` skill (`docs.md`, Work divides by feature and asset, never by team) for docs, and from the `issues` skill (Body) for issues. An issue is filed unassigned, per the same skill, and the save that starts it assigns it to Josh, unless someone else holds it ([[feedback_starting_an_issue_moves_it_in]]).
