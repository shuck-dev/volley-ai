# Handoff 2026-12-04: shop drawer (SH-633)

## Where the work is
Main checkout `/home/josh/gamedev/volley` on `feature/1312-shop-drawer`, cut from main `1c72173e`, no commits, clean tree. It is for the drawer slice of SH-633 (GitHub #1312), not started: two design calls are waiting on Josh (below). Plan: Linear "Shop UI layer PR plan" (https://linear.app/shuck-games/document/shop-ui-layer-pr-plan-f2fa6dd3261d). Sweep #1326 and prefactor #1327 are ticked; next unchecked slice is **Shop drawer**.

## Open PRs
| PR | What | State | Next |
|---|---|---|---|
| none | | | |

Merged today: #1323 locked upgrade cards (Bend cut to placeholder_7), #1326 dead-code sweep, #1327 drag controller carries shop purchases (controller on the venue, `ShopReturnTarget`, `BallManager.give_back`, `Court._load_order_anchor`), #1328 dev HUD loads at the root via `DevTools` autoload, finds the court via `node_added`, layer 128, skips runs with no main scene.

## Waiting on Josh
- Drawer call 1: purchase motes fly from the tab's soul counter to the pressed slot (the ball is only held once paid). Motes land by distance (`shop_soul_mote.gd` `_fly`), not physics, so they can live on the interface layer.
- Drawer call 2: share kit and shop slot code by composition, a `BallIcon` scene (icon by key, hide while held) inside `KitSlot` and a new `ShopSlot`, rather than a `BallSlot` base class (which would have to sit on `ControlDropTarget`). I recommended composition; the plan text says "one shared ball slot".
- Playtests owed: #1327 (buy to court, buy and drop back for a refund, release where nothing accepts, let go mid-drain) and #1328 (HUD above everything incl. held balls, paddle overlays attach). Both are merged.
- SH-620 Player Upgrades sits in Challenged though #1323 merged; its AC (now Movement Speed and Return Angle) look met. Close it if Josh agrees.

## Next up
Shop drawer slice, once the two calls are answered: table leaves the garden; `Shop` becomes a Control on the InterfaceLayer with a bottom-right tab (soul count, click to open or close) and a drawer of icon slots plus restock; `ShopReturnTarget` becomes a screen-space `ControlDropTarget` over the open drawer (priority 20); drawer stays open while a ball is held; `SoulPurchaseHandler` spawn point moves to the tab counter with a smaller spread. Main PR: battle it (code-quality, gdscript-conventions, godot-scene, signals-lifecycle, test-coverage), link to SH-633 as `contributes`.

## Decisions made today worth carrying
- A blocker of the main thread is handled on the main tree, not by a minion (memory updated).
- GUT exit leak is engine bug godot#122022/#123883 (load-order dependent); `Court._load_order_anchor` keeps it masked. Do not remove it.
- Test minions are pure-logic only; agent copies live in `agents/sub`, `minions` (kept identical) and `agents/claude` (Claude Code, copied to `volley/.claude/agents`).
- Godot 4.6.3 source at `~/gamedev/godot` and docs at `~/gamedev/godot-docs`; `godot-reference` skill.
- A held ball quit mid-carry is saved STORED and not reloaded: on purpose.

## In flight / uncommitted
- No minions running.
- Stale worktrees under `/home/josh/gamedev/volley-worktrees/`: ten for already-merged branches (safe to prune) and `code-style-all` on `bug/1244-miss-zones-placement` (one commit, no PR, unknown intent).
- Josh's own stashes untouched (`stash@{0..4}`, oldest on main).
- Sweep candidates noted, not started: `BallManager.remove_from_kit` is dead; `ball_manager.gd` interleaves private and public methods; `soul_bound_overlay.gd` scans for the court itself; `scripts/synth_presets.gd.uid` is an orphan.
- Tickets: SH-634 Garden Background Coverage (Ready) and SH-635 Martha Outfits (Dispatched) are now in cycle 18; SH-585 Completed.
