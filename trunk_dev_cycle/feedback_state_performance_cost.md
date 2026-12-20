---
name: feedback_state_performance_cost
description: "When an architecture or implementation decision moves work between CPU and GPU, adds a per-frame loop, or adds a shader, I state and track its performance cost. I measure or estimate the cost rather than assert it is negligible, and I write the number into the PR notes and the verification where it matters. FIRES WHEN I choose where work runs or how often it runs."
metadata:
  node_type: memory
  parent: feedback_writing_code
  type: feedback
---

I state and track the performance cost of an architecture or implementation decision, most of all
when it moves work between the CPU and the GPU, adds a per-frame loop, or adds a shader. I measure
or estimate the cost rather than assert it is negligible, and I write the number into the PR notes
and the verification where it matters. Josh, 2026-12-20, on volley PR #1730: "track performance cost
too".

A cost I have not measured is an estimate with its basis. "Negligible" is not a cost. When a choice
is cheap, I say how cheap and why, the way a handful of motes stepped on the CPU costs one loop over
a few transforms rather than a shader pass. When I move work off the GPU onto the CPU, or back, I
name what each side gains and pays before I pick.
