# Handoff 2026-12-19: rally sounds

## Where the work is

The main tree is on `sfx/1675-rally-sounds` at 5bbdba5f, the branch of #1689 (feat: play racket hits that follow the ball's speed), a draft for SH-786 (Rally Sounds), linked `contributes`. CI is green on that head and it merges clean. Its bot approval was dismissed, and Josh said not to approve until all of SH-786 is met. The PR's title and body still describe only the racket, so they want rewriting to cover the floor before it goes for approval.

#1689 holds:
- The racket hits, retuned after Josh's listen. Gentle runs to hard between 300 and 800 px/s, volume rises with speed, and the old ball sounds hard.
- `RacketHitSound` renamed to `ImpactSound` (`play_impact`). A sound with no gentle takes plays its hard takes at every speed.
- The floor bounce: `CourtSurface` (`scripts/court/court_surface.gd`) sits on the venue ground, `venue.tscn` `VenueFloor/FloorCollision`, not the court floor. The two lie level, and a ball reported one contact, so the venue ground took every landing until 5bbdba5f moved the sound there and raised `max_contacts_reported` to 4. The takes are drivr3joe's main bounces, softened and drier, `assets/sfx/court_bounce_1..4.wav`, credited in `assets/third_party.json`.

Josh has not heard the fixed floor bounce yet. His last playtest was before 5bbdba5f.

## Open PRs

| PR | What | State | Next |
|---|---|---|---|
| #1689 (feat: play racket hits that follow the ball's speed) | Racket, floor bounce, impact sound | Draft, CI green, every review resolved | Wall bounce and miss sound, then retitle, re-battle the range and approve |

Merged this session: #1688 (licence and third-party list), #1690 (sound mixing guide), #1691, #1692, #1694 and #1695 (the sound preview editor plugin: Space plays, arrows select in tree and list view, the Inspector follows).

## Waiting on Josh

- Wall bounce recording: the CC0 shortlist is in chat. He downloads to `~/Downloads` and pastes the attribution blocks, then I cut them into a picks folder.
- Miss sound: proposed to play when the ball passes Sam into the miss zone. He needs to agree and find a recording.
- Playtest logging: he asked for a file per session. Recording already opens a new file each time it is switched on. Offered: auto-record each launch. No answer yet.
- Per-sound folders (`assets/sfx/<sound>/`, `resources/sounds/<sound>/`, `scenes/effects/sounds/`): proposed, not confirmed. `scripts/court/` is at the 10-file limit.
- Panning: bounces come from one player on the venue ground, so they do not pan. Moving the player onto each ball would make them pan.
- Recipe scripts so a take can be re-cut: offered, unanswered. He said storing the raws is unneeded while every source is CC0.
- Editor shortcuts: his global settings have `ui_select` on Pause, and he removed Space from `ui_accept`. The plugin makes both unneeded. Restore the defaults when Godot is closed, if he agrees.
- #1690 (docs: add a sound mixing guide) merged before its review ran, because the reviewer hit the usage limit. Offered a review of what landed.

## Next up

The wall bounce. `CourtSurface` with `facing = Vector2.LEFT` on `RightWall` (`scenes/entities/wall.tscn`, in `court.tscn`), with its own takes, once Josh picks a recording.

## In flight / uncommitted

- No minions running.
- `assets/sfx/floor_picks/`: 57 untracked floor candidates in the main tree. Delete once Josh settles the floor sound. Never commit them.
- volley-ai `usage/usage.jsonl` is modified and not mine.
- Research saved: `/home/josh/gamedev/volley-ai/scratchpads/research/2026-12-19-sfx-mastering-mixing.md`.

Linear this session:
- New: SH-795 (Volume Settings), cycle 20. SH-796 (Out-of-Play Balls Land Dead), in the Vault with no priority.
- Moved: SH-675 (Automation Plays On) to cycle 20, and SH-690 (Scoreboard Personal Best Star) to cycle 21.
- Added: SH-792 (Court Ambience) carries the soundscape design as its build-detail document.
