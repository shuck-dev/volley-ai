# Handoff 2026-12-20: six visual bug fixes in review

## Where the work is

The main tree is on `bug/1713-motes-glide-with-sam` at 69cf2336, the branch of #1730 (fix: keep drifting soul motes in the world until they home on Sam). Six draft PRs are open, one per visual bug, each linked to its Linear issue as `closes`. Every PR is MERGEABLE with all checks passing on its current head. Each has had its reviewers, its findings resolved and its verifier pair (Sonnet gates, Haiku twin logged). Nobody has run any of them in the game, so every verdict rests on reading the diff.

## Open PRs

| PR | Issue | State | Next |
|---|---|---|---|
| #1730 (fix: keep drifting soul motes in the world until they home on Sam) | SH-802 (Motes Glide With Sam) | verifier green, needs artifact | artifact, then approval |
| #1731 (fix: draw the upgrade screen above the shop's price tags and glass) | SH-801 (Shop Shows Over Upgrades) | verifier green, no fixes needed | artifact, then approval |
| #1732 (fix: snap the upgrade hover card to whole screen pixels) | SH-715 (Blurry Upgrade Cards) | verifier green, fixes pushed | artifact, then approval |
| #1733 (fix: step the volley counter caption with its digits) | SH-763 (Volley Counter Scales Unevenly) | verifier green, Josh accepts the one-font-pixel rounding | artifact, then approval |
| #1734 (fix: draw refund motes above the shop like purchase motes) | SH-803 (Refund Motes Under Shop) | verifier green, must merge after #1731 | artifact, then approval |
| #1735 (fix: make shop items as wide as their price tags) | SH-759 (Shop Labels Overlap) | verifier green, fixes pushed | artifact, then approval |

No bot approval is fired on any of them: Josh said art first. SH-736 (Ball Slot Shows) has branch `bug/1592-ball-slot-shows` pushed with no PR, held; see below.

## Waiting on Josh

- End-of-session Settings > Usage reading, and which of his three accounts this session ran on. Needed to finish the Gru-trial row in `usage/review-model-ab.md` (committed 3db1ae5, end reading pending). The next session starts with the start reading ask.
- SH-736: is the brown under the shop balls the glass-case plinth from `glass_case.svg`, shown under unaffordable balls? Check by opening the shop on desktop with zero souls. Sorrel found no web-only cause. His branch holds a harmless cleanup commit and a revert of the kit `Well` removal. Do not open a PR until this is answered.
- Should the settings cog stay reachable above the upgrade screen? It draws under it, as it did before.
- Can a ball be dragged while the upgrade menu is open? The held-item layer sits above the interface layer, so it would show over the upgrade screen whatever the z. Two reviewers raised it; nobody checked.
- Playtest of all six: nothing has run in the game.
- Still open from before: the volume sliders' perceptual curve, rotating the Linear key exposed in `~/.config/opencode/opencode.json`, and setting `LINEAR_API_KEY` in OpenCode's environment.

## Next up

1. Artifacts. The capture tool runs here (Xvfb, godot and ImageMagick present). #1733 is covered: `full_bar` shows the VOLLEYS caption; captures sit in `/home/josh/gamedev/volley-worktrees/hazel-1622/build/layout-capture/bug-1622-fullbar` (before, after, compare at 960x540 and 1920x1080). The `fresh` scenario does not show the counter. The other five need new scenarios: Ivy is building them (below).
2. When Ivy reports: open her chore PR as a draft, copy her runner over each PR's worktree to capture before and after, attach images and GIFs (`attach-image`, then `gh pr-artifact publish` under one stable name per PR), then fire the bot approvals. #1734 merges after #1731.
3. SH-805 (Overnight Bug Bot Go-Live), still the next planned work; the bug-bot worktree is untouched at 4052e82b.
4. The cycle-capacity hook says cycle 21 has room for one issue; a Vault issue could graduate into it. A priority call, so Josh's.

## In flight / uncommitted

- Ivy (gdscript-implementer) is adding capture scenarios on `chore/capture-scenarios-for-visual-fixes`, worktree `/home/josh/gamedev/volley-worktrees/ivy-capture`: upgrade_over_shop, upgrade_hover_card, shop_long_price, refund_motes, burst_with_sam_moving. She will push and report a drafted PR; I open it, unlinked. Her report is not in yet.
- Worktrees for the six PRs and SH-736 sit under `/home/josh/gamedev/volley-worktrees/`: birch-1552, hazel-1622, larch-1712, moss-1714, pine-1618, sorrel-1592. They come down once each PR's verified report lands and after merge. A stray capture worktree at `/tmp/tmp.3YNLha3ESW/ref` is the capture tool's own `--compare` copy.
- Review fixes are done on #1730, #1732, #1733 and #1735. Declined findings and why are in this session's battle reports, not in the PRs.
- volley-ai: `usage/usage.jsonl` is modified and not mine. The A/B ledger holds seven pairs and a model-check row; #1730's pair is not logged yet.
- No stash. Nothing uncommitted in the volley main tree.
