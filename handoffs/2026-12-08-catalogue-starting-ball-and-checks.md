# Handoff 2026-12-08: catalogue, starting ball, and CI checks

## Where the work is
Josh's main tree sits on `feature/1434-starting-old-ball` at `bee9516b`, a branch already merged and deleted on origin (`[gone]`). It has one uncommitted change: the editor dropped `grow_horizontal = 1` from `scenes/venue.tscn` (a default, harmless). Switch it to `main` and discard that line before any work there.

Merged today, all squash: #1451 catalogue (SH-661), #1452 starting old ball (SH-671), #1453 typed drop contract (SH-659), #1455 lefthook re-import on branch switch. All three tickets read Completed. Main is at `90df6a41`. #1451's squash title still says "catalog", but its content carries the full catalogue rename (`shop/catalogue/`, `CatalogueState`, `catalogue` save key).

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| #1460 | CI: fail PRs changing more than 1000 lines (additions plus deletions, no exclusions, matches GitHub's +/−) | draft, mergeable, total-count rewrite approved by ci-and-workflows | verifier was running at handoff; then bot APPROVE |
| #1462 | CI: shellcheck, ruff, blank-line rules for .sh and .py, full-words check across .gd/.py/.sh | draft, opened by me from Pyrite's branch | ci-and-workflows review was running at handoff; then verifier, bot APPROVE. 21 legacy GDScript names sit in an allowlist for a later rename sweep |
| #1461 | British spelling for our own identifiers | draft, CI green, verified, bot APPROVE fired | Josh merges |

## Waiting on Josh
- Merge #1461; #1460 once re-verified. After #1455 landed: run `lefthook install`.
- Rename `DropSite` to `DropReceiver`? #1453 already merged, so this is now a small follow-up PR.
- Rename `SaveManager.is_new_save` to `began_new_save`? #1452 merged, so also a follow-up PR.
- Save the drafted ticket "Ball State Owns Its Rules" (refactor, cycle 20, Low): five-step plan from the refactor planner, steps launch velocity to rules, BallState intent methods, private fields, ball registry, prune. Draft is in the 2026-12-08 conversation; link `docs/spikes/2026-05-19-ball-state-ownership.md`.
- Playtest of the catalogue and starting ball on main. Josh is doing playtests himself from now on; I don't open game windows.
- Older, unanswered: Goblin spike questions (SH-660); the two stale memory rules from the 12-06 handoff (`feedback_coupled_prs_are_drafts` vs no-stacking, the stale-spike wording).

## Next up
Cycle 19's next High is SH-662 Feeder, now unblocked by the catalogue. It is visual work, so Josh's eyes are needed. The save-slice audit (Malachite) found five slices are public-field bags with rules in managers; BallState first, then PartnersState, then the small ones.

## In flight / uncommitted
- Verifier on #1460; ci-and-workflows on #1462. No minion worktrees left.
- Stashes: three, all predating today, untouched.

## Rules landed today (both banks)
Open Source Release tickets go in with no cycle. A verified PR's worktree comes down then. Godot UIDs use a–y and 0–8. The open editor saves stale files over a switched branch: check `git status` before trusting a playtest. Test names are literal; integration tests follow player flows; normal, edge and exceptional is a ceiling, not a quota.
