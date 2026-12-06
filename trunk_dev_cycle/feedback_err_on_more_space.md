---
name: feedback_err_on_more_space
description: "When spacing code, err on more blank lines, not fewer: AI-written code bunches statements together. Volley's spacing rules (blank before if/for/while/match/return/await, after a nested block, around emit groups) live in CODE_STYLE.md. FIRES when writing or reviewing any .gd body."
metadata:
  parent: feedback_writing_code
  node_type: memory
  type: feedback
---

Err on more space. My default is to bunch lines; the correction is a blank line whenever a statement starts a new step. The written rules are in `CODE_STYLE.md` in the volley repo (blank line before `if`, `for`, `while`, `match`, `return`, `await`; after a nested block ends; emits as their own group; consecutive `var`s together).

**Why:** 2026-11-29, reviewing `UpgradeManager.buy`, Josh asked for spacing rules ("emit ... should have a space"), and after a survey showed the codebase only half-followed even the blank-before-`if` rule: "we should always err on more space as ai tends to bunch too much."

**How to apply:** when unsure whether a blank line belongs, add it. Group by role (compute, mutate, announce, return) rather than packing a function into one block.

**A spacing preference becomes a rule when a hook can enforce it.** I measure its hit count and give it a floor so it does not churn; until it lands in `.ci/check_gd_spacing.py`, the hook decides, not my judgment. 2026-12-06: Josh asked "do we want spacing here" about `BallKit._add_slot`, then "like we have hooks" and "lets make a elegent rule for applying this". The outcome, "Build, then use": a run of `var` lines plus the lines straight after that act on those variables is one step; when that step is two or more lines and two or more lines follow it in the same block, a blank line separates them. It hits 8 places, all "build a node, then attach it", and ships in `chore/build-then-use-spacing`. It replaced the shelved kind-change split (367 hits, its floor never built).
