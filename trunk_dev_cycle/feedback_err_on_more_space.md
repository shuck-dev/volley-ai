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

**Shelved, 2026-12-04: splitting a run where the statement kind changes.** A branch
(`feature/spacing-statement-kinds`, `b0e6b0e2`) made the checker insert a blank line at every
change of statement kind. It measured 367 insertion points across the codebase, and the Mel floor
(split only when both runs are at least two lines) was never implemented, so the rule as built
would churn far more than it clarifies. The current rule stands: a blank before control flow,
`return` and `await`, not a split at every kind change. The branch is kept unpushed; its worktree
is gone. Reopen only with the floor implemented and re-measured.
