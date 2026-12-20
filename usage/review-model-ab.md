# Review model A/B: Sonnet and Haiku

In every battle from 2026-12-20, each checklist reviewer that fires (`gdscript-conventions`, `godot-scene`, `asset-pipeline`, `copy-reviewer`, `save-format-warden`) and the `verifier` run twice in isolation: once on Sonnet, once with the per-call `model: "haiku"`. The rule lives in the `battle` skill, step 2. Gru updates the running summary after every battle in the trial and appends one row per pair to the ledger below. After about ten battles' worth of pairs, Josh decides per reviewer whether it switches to Haiku.

## Running summary

Battles so far: 0. Pairs so far: 0.

| Reviewer | Sonnet real caught | Sonnet missed | Sonnet false | Haiku real caught | Haiku missed | Haiku false | Current read |
|---|---|---|---|---|---|---|---|
| gdscript-conventions | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| godot-scene | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| asset-pipeline | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| copy-reviewer | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| save-format-warden | 0 | 0 | 0 | 0 | 0 | 0 | not yet |
| verifier | 0 | 0 | 0 | 0 | 0 | 0 | not yet |

Current read is one of: looks safe on Haiku, not yet, not safe.

### Notable misses

None yet. Each entry: PR, reviewer, model, one line.

## Ledger

| Date | PR | Reviewer | Sonnet findings | Haiku findings | Real | Haiku missed (Sonnet caught) | Sonnet missed (Haiku caught) | Sonnet false | Haiku false |
|---|---|---|---|---|---|---|---|---|---|
