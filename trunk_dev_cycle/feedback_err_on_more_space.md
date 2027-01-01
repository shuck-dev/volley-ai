---
name: feedback_err_on_more_space
description: "When spacing code, err on more blank lines, not fewer: AI-written code bunches statements together. Volley's spacing rules (blank before if/for/while/match/return/await, after a nested block, around emit groups) live in CODE_STYLE.md. Consecutive one-line awaits that make up one step sit together. A call spread over several lines gets a blank line above and below. FIRES when writing or reviewing any .gd body."
metadata:
  parent: feedback_writing_code
  node_type: memory
  type: feedback
---

Err on more space. My default is to bunch lines; the correction is a blank line whenever a statement starts a new step. The written rules are in `CODE_STYLE.md` in the volley repo (blank line before `if`, `for`, `while`, `match`, `return`, `await`; after a nested block ends; emits as their own group; consecutive `var`s together; consecutive one-line `await`s together when they make up one step).

**Why:** 2026-11-29, reviewing `UpgradeManager.buy`, Josh asked for spacing rules ("emit ... should have a space"), and after a survey showed the codebase only half-followed even the blank-before-`if` rule: "we should always err on more space as ai tends to bunch too much."

**How to apply:** when unsure whether a blank line belongs, add it. Group by role (compute, mutate, announce, return) rather than packing a function into one block.

**The hook is the spacing rule, and I answer in its terms.** The `blank-lines` lefthook pre-commit command (`.ci/gdscript/check_gd_spacing.py`, also run in CI lint) decides spacing. When spacing comes up, I lead with what the hook does today; code that passes it is correct as written. A preference becomes a rule by changing the hook, after measuring its hit count and giving it a floor so it does not churn. Josh, 2026-12-06, after I answered an assert-spacing question with "the checker" and CODE_STYLE: "why did you not mention the hooks?"; earlier, on `BallKit._add_slot`: "like we have hooks".

**Hook-enforced step rules beyond control flow:**
- **Build, then use:** a run of `var` lines plus the lines acting on them is one step; when it is two or more lines and two or more lines follow in the block, a blank line separates them (`chore/build-then-use-spacing`, 8 hits; it replaced a 367-hit kind-change split).
- **A declaration opens a step:** a `var` after another statement in its block gets a blank line above; consecutive one-line vars stay together, a declaration whose value runs past one line gets a blank line above and below (`CODE_STYLE.md`, Blank lines), and a comment or annotation above a var travels with it (Josh's `test_dragging.gd` var landing mid-run, 25 hits).
- **Tree entry is its own step:** a blank line above and below `add_child`, `add_sibling` and `reparent`, consecutive calls grouped, because `_ready` runs inside that call: before it configures a node out of the tree, after it runs on a node in the tree (Josh: "add child should be spaced on both sides", 54 hits).
- **Assert blocks are their own step:** consecutive `assert(` and GUT `assert_*` lines group, with a blank line above (#1329) and below, none below when the block is last (#1376, 7 hits).

**One-line awaits that make up one step sit together.** I leave no blank line between them. Awaits that are separate steps keep the blank line, and an `await` after any other statement still gets one above it. Josh, 2027-01-01, on PR #1903, pasting three one-line `await _click(...)` calls from `test_buy_pluck_and_take_ball_out_of_rally` with blank lines between them: "we could group these". The three clicks open the upgrade board, buy Pluck and close the board. My reading, not Josh's words: being one step is what makes the group. PR #1903 changes the `blank-lines` check to allow the grouping without requiring it, so I group them myself.

**A call spread over several lines stands apart, as a multi-line declaration does.** I leave a blank line above it and one below, with none at the start or end of its block. A run of the same call gets a blank line between its calls too. Josh, 2026-12-31, on PR #1870, pasting two five-line `_add_paddle_toggle(...)` calls with no blank line between them: "space rule here". My reading, not Josh's words: the blank lines above and below hold for every multi-line call, single-line neighbours included. I space these calls myself wherever the check does not cover them. On 2026-12-31 it covered declarations only, so the bunched calls in `scripts/dev/panels/dev_overlays_panel.gd` passed.
