# Handoff 2026-12-06 (late): sweeps, folders and the automation loop

## Where the work is
Josh's main tree is on `main` at `591fba19`, clean, 2 commits behind origin (#1415, #1416). Pull it, then delete `.godot/global_script_class_cache.cfg` and `.godot/uid_cache.bin` and re-import: the folder moves leave the class cache stale (editor closed first).

Merged this session: #1403 (SH-638 tweens), #1404 (SH-639 physics interpolation, Venue is a Node2D), #1405 to #1407 and #1409 to #1410 (SH-640 sweep, warnings at level 2 gating `scripts/`, closed SH-640), #1411 (editor re-save), #1415 (SH-84 PR 1, dev scripts split), #1416 (automation loop spike doc). #1406 merged earlier. #1408 closed (I misread the root-docs rule; code docs keep real code examples). #1425 merged into #1424's branch, not main.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1424 | SH-84: core, items, progression and root-scene folder split (carries #1425) | ready, mergeable, CI green except DCO; bot APPROVE on the core/items part, #1425's part reviewed and approved separately | Josh merges. DCO fails only on GitHub's squash of #1425 (authored "Josh Hartley", signed "Josh"); the check is not required and this PR's squash replaces it. Linked `closes` SH-84 |

## Waiting on Josh
- Merge #1424, which completes SH-84. Relinking set SH-84 to Completed by itself; I put it back to Challenged by hand.
- SH-657 (Automation Spike) sits in Challenged with its feature tickets filed: move it on.
- Playtests from #1403/#1404 (effects look and timing; smoothness at 60/144 Hz; the hover card's frame wait): merged without my seeing a playtest result. Unconfirmed.
- Goblin spike (SH-660) questions: when it comes and how you see it, how catching feels, what the cave is for.
- Reword the older stale-spike rule positively ("I note a stale-spike flag and leave the spike as written")? Asked, unanswered.
- `feedback_coupled_prs_are_drafts` still says a PR can depend "on another PR landing first", against the new no-stacking rule. Conform it?
- Carried from the morning handoff, still unanswered: the 21 old remote branches; lefthook post-checkout `--import`.

## Next up
Cycle 18 (ends 8 Dec) has SH-84 (merge #1424) and SH-657 (move on) open. Cycle 19 holds the Create Automation Loop project: SH-661 Catalog first (items pop in when bought, shipments later), then SH-662 Feeder and SH-663 Fetcher Dog, then SH-664/665 upgrades, plus SH-658 Autoplay Upgrade and SH-666 Offline Play Spike. Also SH-659 Typed Drop Contract (removes the drag controller's `todo: #1414` ignores), SH-660 Goblin Spike (project Create Goblin Loop, P-SH-62), SH-626 Carnival. None of the cycle 19 tickets has a priority set: ask Josh before recommending from them.

## In flight / uncommitted
- No minion running. Rules landed today (both banks): starting a ticket moves it to Dispatched and the current cycle; game docs carry no code references (code docs do); spike tickets keep only questions; minions push and I open PRs (the pr-skill hook blocks subagents); every PR branches from main, no stacking.
- Worktrees from this session under `volley/.claude/worktrees/`: agent-a4d2…, a577…, a5a6…, a794… (#1424), a883… (#1425), abd3…, ac68…, ad3e…, af7f…, af62… (older, #1402), chore-resave, docs-1343-abstract, docs-1343-top-docs, docs-1412-automation. All but a794… are merged or closed and removable; remove a794… and a883… after #1424 merges. About 23 older ones under `volley-worktrees/` predate today.
- `gh stack` extension installed, unused. Stashes predate today, untouched.
