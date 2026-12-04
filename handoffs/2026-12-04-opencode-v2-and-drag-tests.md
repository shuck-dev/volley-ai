# Handoff 2026-12-04: OpenCode v2 plugins, drag-test input, style hook

## Where the work is

Two stacked drafts on `shuck-dev/volley`, plus three commits on `volley-ai` main.

- **#1329** (`feature/assert-spacing` → `main`): the blank-line-before-asserts sweep. Extended `.ci/check_gd_spacing.py` to insert a blank before an assert block, documented the arrange / act / assert split in `tests/TESTING.md`, and swept the suite.
- **#1330** (`feature/1177-simulate-real-input-for-drag-tests` → `feature/assert-spacing`): SH-577. The drag and grab integration tests now press, move and release through the viewport via `tests/helpers/drag_test_helpers.gd` instead of calling `ItemDragController.grab` and `attempt_release` directly. GUT 105/105 on the branch.

`volley-ai` main: `1a055bb` migrated the eight guard plugins to the v2 API, `ba9b7f6` repointed the 42 agent model refs to `deepseek-flash`, `b78656f` ports the last three guard hooks.

## Open PRs

| PR | Base | State | Next |
|---|---|---|---|
| #1329 | main | draft | merge first |
| #1330 | feature/assert-spacing | draft | retarget to main once #1329 merges, battle, then merge |

## Waiting on Josh

- Merge #1329, then retarget #1330 to `main` and merge.
- The grouping phase below starts only after #1330 merges.
- The three new guard plugins load only after `opencode service restart` (the service caches plugin modules).

## Next up

Grouping phase, after #1330 merges: move the integration tests into proper per-domain flow files, each justified as a full player flow. The existence audit from the session says to cut `test_regrab_replaces_the_instance` (internal instance id), the three synthetic goop signal tests (tier advance, merge, grace), and the save write-gate plus in-place-reference tests. Keep the real journeys: drag to court, drag to and from the kit, full kit falls through, buy and place, buy and return, drag the goop split off-court, save, load, clear.

## Decisions made today

- OpenCode v2.2.7 broke the v1 plugin entrypoint; the fix is `Plugin.define({ id, setup })` from `@opencode/plugin`, with hooks and tools on `ctx.*`. `@opencode/plugin@2.2.7` is installed into `~/.config/opencode/node_modules` (the `plugins/node_modules` bridge symlink points there).
- `deepseek-v4-flash` is a stale model id; the live one is `deepseek-flash`. Renamed in the OpenCode config and in all 42 subagent and minion definitions. Primary agents stay on `deepseek-v4-pro`.
- Linear and context7 MCP were Claude-only; both are now in `~/.config/opencode/opencode.json` under `mcp.servers`.
- The three guard hooks that had no OpenCode plugin (`pr-skill-gate`, `memory-scan-gate`, `battle-check`) are ported. `battle-check` is a best-effort port (observes create and dispatch on the tool hooks rather than the transcript) and needs a live-session check before trusting it.
- The em-dash plugin had drifted from `em-dash.sh`: it dropped the bash spaced-hyphen check and the code-file and code-span skips. Realigned, and the shell test suite ported to `plugins/tests/em-dash.test.js` (22 cases, green). The other ported gates (`git-guards`, `pr-skill-gate`, `battle-check`) still have no plugin test, though the shell side has `hooks/tests/` for each.

## In flight / uncommitted

- Nothing. All work is committed and pushed.
- The `volley` branch `feature/1312-shop-drawer` is untouched from the earlier handoff; this session used fresh branches off the same `main` (`1c72173e`).
